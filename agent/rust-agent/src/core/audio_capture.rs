use log::{info, warn};
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use tokio::sync::mpsc;

pub const TARGET_SAMPLE_RATE: u32 = 16_000;

/// Starts a Windows WASAPI mixed audio capture worker (system loopback + microphone).
/// - Always monitors RMS audio level while `streaming_active` is true, sending
///   `{"event":"audio_activity","active":bool,"level":u8}` via `text_tx` when sound is detected.
/// - Only emits `AUD0` + 16kHz mono i16 PCM frames via `frame_tx` when `audio_active` is true.
#[cfg(target_os = "windows")]
pub fn spawn_audio_worker(
    streaming_active: Arc<AtomicBool>,
    audio_active: Arc<AtomicBool>,
    frame_tx: mpsc::Sender<Vec<u8>>,
    text_tx: mpsc::Sender<String>,
) -> std::thread::JoinHandle<()> {
    std::thread::spawn(move || {
        use std::ptr;
        use std::slice;
        use std::time::{Duration, Instant};
        use winapi::shared::guiddef::GUID;
        use winapi::shared::minwindef::BYTE;
        use winapi::shared::mmreg::{WAVEFORMATEX, WAVEFORMATEXTENSIBLE, WAVE_FORMAT_EXTENSIBLE, WAVE_FORMAT_PCM};
        use winapi::shared::winerror::{S_FALSE, S_OK};
        use winapi::um::audioclient::{IAudioCaptureClient, IAudioClient};
        use winapi::um::audiosessiontypes::{AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK};
        use winapi::um::combaseapi::{CoCreateInstance, CoInitializeEx, CoTaskMemFree, CoUninitialize, CLSCTX_ALL};
        use winapi::um::mmdeviceapi::{eCapture, eConsole, eMultimedia, eRender, IMMDevice, IMMDeviceEnumerator, MMDeviceEnumerator};
        use winapi::um::objbase::COINIT_MULTITHREADED;
        use winapi::{Class, Interface};

        const WAVE_FORMAT_IEEE_FLOAT: u16 = 0x0003;
        const KSDATAFORMAT_SUBTYPE_IEEE_FLOAT: GUID = GUID {
            Data1: 0x00000003,
            Data2: 0x0000,
            Data3: 0x0010,
            Data4: [0x80, 0x00, 0x00, 0xaa, 0x00, 0x38, 0x9b, 0x71],
        };

        struct WasapiStream {
            client: *mut IAudioClient,
            capture: *mut IAudioCaptureClient,
            sample_rate: u32,
            channels: u16,
            bits_per_sample: u16,
            is_float: bool,
        }

        impl WasapiStream {
            unsafe fn open(data_flow: u32, stream_flags: u32) -> Option<Self> {
                let mut enumerator: *mut IMMDeviceEnumerator = ptr::null_mut();
                let hr = CoCreateInstance(
                    &MMDeviceEnumerator::uuidof(),
                    ptr::null_mut(),
                    CLSCTX_ALL,
                    &IMMDeviceEnumerator::uuidof(),
                    &mut enumerator as *mut *mut IMMDeviceEnumerator as *mut *mut _,
                );
                if hr < 0 || enumerator.is_null() {
                    return None;
                }

                let mut device: *mut IMMDevice = ptr::null_mut();
                let mut hr = (*enumerator).GetDefaultAudioEndpoint(data_flow, eMultimedia, &mut device);
                if hr < 0 || device.is_null() {
                    hr = (*enumerator).GetDefaultAudioEndpoint(data_flow, eConsole, &mut device);
                }
                (*enumerator).Release();
                if hr < 0 || device.is_null() {
                    warn!("WASAPI GetDefaultAudioEndpoint(flow={}) failed: hr=0x{:08x}", data_flow, hr as u32);
                    return None;
                }

                let mut client: *mut IAudioClient = ptr::null_mut();
                let hr = (*device).Activate(
                    &IAudioClient::uuidof(),
                    CLSCTX_ALL,
                    ptr::null_mut(),
                    &mut client as *mut *mut IAudioClient as *mut *mut _,
                );
                (*device).Release();
                if hr < 0 || client.is_null() {
                    return None;
                }

                let mut mix_fmt_ptr: *mut WAVEFORMATEX = ptr::null_mut();
                let hr = (*client).GetMixFormat(&mut mix_fmt_ptr);
                if hr < 0 || mix_fmt_ptr.is_null() {
                    (*client).Release();
                    return None;
                }

                let fmt = *mix_fmt_ptr;
                let sample_rate = fmt.nSamplesPerSec.max(8000);
                let channels = fmt.nChannels.max(1);
                let bits_per_sample = fmt.wBitsPerSample;
                let mut is_float = fmt.wFormatTag == WAVE_FORMAT_IEEE_FLOAT;
                if fmt.wFormatTag == WAVE_FORMAT_EXTENSIBLE && fmt.cbSize >= 22 {
                    let ext = &*(mix_fmt_ptr as *const WAVEFORMATEXTENSIBLE);
                    let sub = ext.SubFormat;
                    if sub.Data1 == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT.Data1
                        && sub.Data2 == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT.Data2
                        && sub.Data3 == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT.Data3
                        && sub.Data4 == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT.Data4
                    {
                        is_float = true;
                    }
                } else if fmt.wFormatTag == WAVE_FORMAT_PCM {
                    is_float = false;
                }

                // 100ms buffer (in 100ns units)
                let hr = (*client).Initialize(
                    AUDCLNT_SHAREMODE_SHARED,
                    stream_flags,
                    1_000_000,
                    0,
                    mix_fmt_ptr,
                    ptr::null(),
                );
                CoTaskMemFree(mix_fmt_ptr as *mut _);
                if hr < 0 {
                    warn!("WASAPI Initialize(flow={}) failed: hr=0x{:08x}", data_flow, hr as u32);
                    (*client).Release();
                    return None;
                }

                let mut capture: *mut IAudioCaptureClient = ptr::null_mut();
                let hr = (*client).GetService(
                    &IAudioCaptureClient::uuidof(),
                    &mut capture as *mut *mut IAudioCaptureClient as *mut *mut _,
                );
                if hr < 0 || capture.is_null() {
                    warn!("WASAPI GetService(flow={}) failed: hr=0x{:08x}", data_flow, hr as u32);
                    (*client).Release();
                    return None;
                }

                let hr = (*client).Start();
                if hr < 0 {
                    warn!("WASAPI Start(flow={}) failed: hr=0x{:08x}", data_flow, hr as u32);
                    (*capture).Release();
                    (*client).Release();
                    return None;
                }

                info!(
                    "WASAPI stream opened (flow={}, rate={}Hz, ch={}, bits={}, float={})",
                    data_flow, sample_rate, channels, bits_per_sample, is_float
                );

                Some(Self {
                    client,
                    capture,
                    sample_rate,
                    channels,
                    bits_per_sample,
                    is_float,
                })
            }

            unsafe fn read_mono_16k(&self) -> Vec<i16> {
                let mut out_native: Vec<f32> = Vec::new();
                loop {
                    let mut packet_len: u32 = 0;
                    if (*self.capture).GetNextPacketSize(&mut packet_len) < 0 || packet_len == 0 {
                        break;
                    }

                    let mut data_ptr: *mut BYTE = ptr::null_mut();
                    let mut num_frames: u32 = 0;
                    let mut flags: u32 = 0;
                    let hr = (*self.capture).GetBuffer(
                        &mut data_ptr,
                        &mut num_frames,
                        &mut flags,
                        ptr::null_mut(),
                        ptr::null_mut(),
                    );
                    if hr != S_OK && hr != S_FALSE {
                        break;
                    }

                    let ch = self.channels as usize;
                    if (flags & 0x2) != 0 || data_ptr.is_null() {
                        // AUDCLNT_BUFFERFLAGS_SILENT
                        out_native.resize(out_native.len() + num_frames as usize, 0.0);
                    } else if self.is_float && self.bits_per_sample == 32 {
                        let samples = slice::from_raw_parts(data_ptr as *const f32, num_frames as usize * ch);
                        for frame in samples.chunks_exact(ch) {
                            let sum: f32 = frame.iter().copied().sum();
                            out_native.push((sum / ch as f32).clamp(-1.0, 1.0));
                        }
                    } else if !self.is_float && self.bits_per_sample == 32 {
                        let samples = slice::from_raw_parts(data_ptr as *const i32, num_frames as usize * ch);
                        for frame in samples.chunks_exact(ch) {
                            let sum: f32 = frame.iter().map(|&s| s as f32 / 2_147_483_648.0).sum();
                            out_native.push((sum / ch as f32).clamp(-1.0, 1.0));
                        }
                    } else if !self.is_float && self.bits_per_sample == 24 {
                        let bytes = slice::from_raw_parts(data_ptr as *const u8, num_frames as usize * ch * 3);
                        for frame in bytes.chunks_exact(ch * 3) {
                            let mut sum: f32 = 0.0;
                            for c in 0..ch {
                                let b = &frame[c * 3..c * 3 + 3];
                                let raw = ((b[2] as i32) << 24 | (b[1] as i32) << 16 | (b[0] as i32) << 8) >> 8;
                                sum += raw as f32 / 8_388_608.0;
                            }
                            out_native.push((sum / ch as f32).clamp(-1.0, 1.0));
                        }
                    } else if self.bits_per_sample == 16 {
                        let samples = slice::from_raw_parts(data_ptr as *const i16, num_frames as usize * ch);
                        for frame in samples.chunks_exact(ch) {
                            let sum: f32 = frame.iter().map(|&s| s as f32 / 32768.0).sum();
                            out_native.push((sum / ch as f32).clamp(-1.0, 1.0));
                        }
                    }

                    let _ = (*self.capture).ReleaseBuffer(num_frames);
                }

                if out_native.is_empty() {
                    return Vec::new();
                }

                // Linear resample to TARGET_SAMPLE_RATE (16kHz) mono i16
                let ratio = self.sample_rate as f64 / TARGET_SAMPLE_RATE as f64;
                let out_len = ((out_native.len() as f64) / ratio).floor() as usize;
                let mut resampled = Vec::with_capacity(out_len);
                for i in 0..out_len {
                    let src_pos = i as f64 * ratio;
                    let idx = src_pos.floor() as usize;
                    let frac = (src_pos - idx as f64) as f32;
                    let s0 = out_native[idx];
                    let s1 = *out_native.get(idx + 1).unwrap_or(&s0);
                    let interp = s0 + (s1 - s0) * frac;
                    resampled.push((interp * 32767.0).clamp(-32768.0, 32767.0) as i16);
                }
                resampled
            }
        }

        impl Drop for WasapiStream {
            fn drop(&mut self) {
                unsafe {
                    if !self.client.is_null() {
                        let _ = (*self.client).Stop();
                    }
                    if !self.capture.is_null() {
                        (*self.capture).Release();
                    }
                    if !self.client.is_null() {
                        (*self.client).Release();
                    }
                }
            }
        }

        unsafe {
            let _ = CoInitializeEx(ptr::null_mut(), COINIT_MULTITHREADED);
            let loopback = WasapiStream::open(eRender, AUDCLNT_STREAMFLAGS_LOOPBACK);
            let mic = WasapiStream::open(eCapture, 0);

            if loopback.is_none() && mic.is_none() {
                CoUninitialize();
                return;
            }

            let mut pcm_accum: Vec<i16> = Vec::with_capacity(3200);
            let mut last_activity_sent = Instant::now() - Duration::from_secs(10);
            let mut last_active_state = false;

            while streaming_active.load(Ordering::Relaxed) {
                std::thread::sleep(Duration::from_millis(50));

                let sys_samples = loopback.as_ref().map(|s| s.read_mono_16k()).unwrap_or_default();
                let mic_samples = mic.as_ref().map(|s| s.read_mono_16k()).unwrap_or_default();

                let max_len = sys_samples.len().max(mic_samples.len());
                if max_len == 0 {
                    continue;
                }

                let mut mixed = Vec::with_capacity(max_len);
                let mut sum_sq: f64 = 0.0;
                for i in 0..max_len {
                    let s = *sys_samples.get(i).unwrap_or(&0);
                    let m = *mic_samples.get(i).unwrap_or(&0);
                    let val = s.saturating_add(m);
                    sum_sq += (val as f64) * (val as f64);
                    mixed.push(val);
                }

                let rms = (sum_sq / max_len as f64).sqrt();
                let level = ((rms / 32768.0) * 400.0).min(100.0) as u8;
                let is_active = rms > 220.0;

                if is_active != last_active_state || (is_active && last_activity_sent.elapsed() >= Duration::from_millis(800)) {
                    last_active_state = is_active;
                    last_activity_sent = Instant::now();
                    let msg = serde_json::json!({
                        "event": "audio_activity",
                        "active": is_active,
                        "level": level
                    }).to_string();
                    let _ = text_tx.try_send(msg);
                }

                if audio_active.load(Ordering::Relaxed) {
                    pcm_accum.extend_from_slice(&mixed);
                    // Send ~100ms chunks (1600 samples = 3200 bytes)
                    while pcm_accum.len() >= 1600 {
                        let chunk: Vec<i16> = pcm_accum.drain(..1600).collect();
                        let mut pkt = Vec::with_capacity(4 + chunk.len() * 2);
                        pkt.extend_from_slice(b"AUD0");
                        for sample in chunk {
                            pkt.extend_from_slice(&sample.to_le_bytes());
                        }
                        let _ = frame_tx.try_send(pkt);
                    }
                } else {
                    pcm_accum.clear();
                }
            }

            drop(loopback);
            drop(mic);
            CoUninitialize();
        }
    })
}

#[cfg(not(target_os = "windows"))]
pub fn spawn_audio_worker(
    _streaming_active: Arc<AtomicBool>,
    _audio_active: Arc<AtomicBool>,
    _frame_tx: mpsc::Sender<Vec<u8>>,
    _text_tx: mpsc::Sender<String>,
) -> std::thread::JoinHandle<()> {
    std::thread::spawn(|| {})
}
