use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::Duration;
use tokio::time::sleep;
use futures_util::{SinkExt, StreamExt};
use tokio_tungstenite::connect_async;
use tokio_tungstenite::tungstenite::protocol::Message;
use serde_json::Value;
use log::{info, warn, error};

use crate::network::client::ApiClient;
use crate::core::screenshot::capture_screen;
use crate::core::audio_capture::spawn_audio_worker;

/// Starts the outbound live streaming background client.
/// Connects to ws[s]://<backend>/ws/live/agent/<device_id>?token=<agent_token>.
/// Listens for START_STREAM and STOP_STREAM commands from the server.
/// When streaming is active, captures screens at requested FPS (default 3 FPS) and sends binary frames.
pub async fn start_live_stream_worker(
    device_id: String,
    api_client: ApiClient,
) {
    let streaming_active = Arc::new(AtomicBool::new(false));
    let audio_active = Arc::new(AtomicBool::new(false));
    let current_fps = Arc::new(std::sync::atomic::AtomicU64::new(30));
    let current_quality = Arc::new(std::sync::atomic::AtomicU8::new(55));

    loop {
        // Wait until agent has authenticated and obtained a JWT
        let token = match api_client.get_token() {
            Some(t) => t,
            None => {
                sleep(Duration::from_secs(3)).await;
                continue;
            }
        };

        let backend_url = api_client.get_backend_url();
        // Convert http:// to ws:// and https:// to wss://
        let ws_base = if backend_url.starts_with("https://") {
            backend_url.replacen("https://", "wss://", 1)
        } else if backend_url.starts_with("http://") {
            backend_url.replacen("http://", "ws://", 1)
        } else {
            format!("ws://{}", backend_url)
        };

        let ws_url = format!("{}/ws/live/agent/{}?token={}", ws_base, device_id, token);
        info!("Connecting outbound live stream channel to: {}/ws/live/agent/{}?token=***", ws_base, device_id);

        match connect_async(&ws_url).await {
            Ok((ws_stream, _)) => {
                info!("Live stream WebSocket connected successfully to server.");
                let (mut write_half, mut read_half) = ws_stream.split();

                // Shared channels for passing frames/audio/text to write_half
                let (frame_tx, mut frame_rx) = tokio::sync::mpsc::channel::<Vec<u8>>(8);
                let (audio_tx, mut audio_rx) = tokio::sync::mpsc::channel::<Vec<u8>>(32);
                let (text_tx, mut text_rx) = tokio::sync::mpsc::channel::<String>(8);

                // Spawn task to capture screen frames whenever streaming_active is true
                let streaming_flag_clone = streaming_active.clone();
                let fps_clone = current_fps.clone();
                let quality_clone = current_quality.clone();
                let frame_tx_clone = frame_tx.clone();

                let capture_handle = tokio::spawn(async move {
                    while streaming_flag_clone.load(Ordering::Relaxed) {
                        let fps = fps_clone.load(Ordering::Relaxed).max(1).min(30);
                        let quality = quality_clone.load(Ordering::Relaxed).max(30).min(90);
                        let target_frame_duration = Duration::from_millis(1000 / fps);
                        let frame_start = std::time::Instant::now();

                        // Capture screen in blocking thread
                        let frame_res = tokio::task::spawn_blocking(move || {
                            capture_screen(quality)
                        }).await;

                        match frame_res {
                            Ok(Ok(jpeg_bytes)) => {
                                // Non-blocking try_send: drops older frames if network buffer is busy to prevent latency buildup
                                let _ = frame_tx_clone.try_send(jpeg_bytes);
                            }
                            Ok(Err(e)) => {
                                warn!("Live frame capture error: {}", e);
                            }
                            Err(_) => break,
                        }

                        let elapsed = frame_start.elapsed();
                        if elapsed < target_frame_duration {
                            sleep(target_frame_duration - elapsed).await;
                        } else {
                            tokio::task::yield_now().await;
                        }
                    }
                });

                // Task to send outgoing frames, status events, and pings
                let mut send_task = tokio::spawn(async move {
                    let mut ping_interval = tokio::time::interval(Duration::from_secs(30));
                    loop {
                        tokio::select! {
                            Some(aud) = audio_rx.recv() => {
                                if write_half.send(Message::Binary(aud)).await.is_err() {
                                    break;
                                }
                            }
                            Some(frame) = frame_rx.recv() => {
                                if write_half.send(Message::Binary(frame)).await.is_err() {
                                    break;
                                }
                            }
                            Some(txt) = text_rx.recv() => {
                                if write_half.send(Message::Text(txt)).await.is_err() {
                                    break;
                                }
                            }
                            _ = ping_interval.tick() => {
                                if write_half.send(Message::Ping(vec![])).await.is_err() {
                                    break;
                                }
                            }
                        }
                    }
                });

                // Receive commands loop
                let streaming_flag_for_recv = streaming_active.clone();
                let audio_flag_for_recv = audio_active.clone();
                let fps_for_recv = current_fps.clone();
                let quality_for_recv = current_quality.clone();
                let frame_tx_for_restart = frame_tx.clone();
                let audio_tx_for_audio = audio_tx.clone();
                let text_tx_for_audio = text_tx.clone();

                while let Some(msg_result) = read_half.next().await {
                    match msg_result {
                        Ok(Message::Text(text)) => {
                            if let Ok(v) = serde_json::from_str::<Value>(&text) {
                                let command = v.get("command").and_then(|c| c.as_str()).unwrap_or("");
                                match command {
                                    "START_STREAM" => {
                                        info!("Received START_STREAM command from server.");
                                        let fps = v.get("fps").and_then(|f| f.as_u64()).unwrap_or(30);
                                        let quality = v.get("quality").and_then(|q| q.as_u64()).unwrap_or(55) as u8;

                                        fps_for_recv.store(fps, Ordering::Relaxed);
                                        quality_for_recv.store(quality, Ordering::Relaxed);

                                        let was_streaming = streaming_flag_for_recv.swap(true, Ordering::Relaxed);
                                        if !was_streaming {
                                            // Spawn mixed audio level + PCM worker (sends PCM only when unmuted)
                                            let a_stream_flag = streaming_flag_for_recv.clone();
                                            let a_audio_flag = audio_flag_for_recv.clone();
                                            let a_audio_tx = audio_tx_for_audio.clone();
                                            let a_text_tx = text_tx_for_audio.clone();
                                            spawn_audio_worker(a_stream_flag, a_audio_flag, a_audio_tx, a_text_tx);

                                            // Spawn new frame capture worker
                                            let s_flag = streaming_flag_for_recv.clone();
                                            let s_fps = fps_for_recv.clone();
                                            let s_q = quality_for_recv.clone();
                                            let s_tx = frame_tx_for_restart.clone();

                                            tokio::spawn(async move {
                                                while s_flag.load(Ordering::Relaxed) {
                                                    let cur_fps = s_fps.load(Ordering::Relaxed).max(1).min(30);
                                                    let cur_q = s_q.load(Ordering::Relaxed).max(30).min(90);
                                                    let target_frame_duration = Duration::from_millis(1000 / cur_fps);
                                                    let frame_start = std::time::Instant::now();

                                                    let res = tokio::task::spawn_blocking(move || {
                                                        capture_screen(cur_q)
                                                    }).await;

                                                    if let Ok(Ok(bytes)) = res {
                                                        let _ = s_tx.try_send(bytes);
                                                    }

                                                    let elapsed = frame_start.elapsed();
                                                    if elapsed < target_frame_duration {
                                                        sleep(target_frame_duration - elapsed).await;
                                                    } else {
                                                        tokio::task::yield_now().await;
                                                    }
                                                }
                                            });
                                        }
                                    }
                                    "UPDATE_AGENT" => {
                                        if let Some(download_url) = v.get("download_url").and_then(|u| u.as_str()) {
                                            info!("Received UPDATE_AGENT command. Downloading from: {}", download_url);
                                            let client_upd = api_client.clone();
                                            let url_owned = download_url.to_string();
                                            let status_tx = text_tx.clone();
                                            tokio::spawn(async move {
                                                let _ = status_tx.send(serde_json::json!({
                                                    "event": "update_status",
                                                    "status": "downloading",
                                                    "message": "Downloading new agent binary..."
                                                }).to_string()).await;

                                                let dl_res = client_upd.download_binary(&url_owned).await.map_err(|e| e.to_string());
                                                match dl_res {
                                                    Ok(bytes) if bytes.len() > 100_000 && bytes.starts_with(b"MZ") => {
                                                        let tmp_dir = std::env::temp_dir();
                                                        let tmp_exe = tmp_dir.join("emp-agent-update.exe");
                                                        if let Err(e) = std::fs::write(&tmp_exe, &bytes) {
                                                            let msg = format!("Failed to write update binary: {}", e);
                                                            error!("{}", msg);
                                                            let _ = status_tx.send(serde_json::json!({
                                                                "event": "update_status",
                                                                "status": "failed",
                                                                "message": msg
                                                            }).to_string()).await;
                                                            return;
                                                        }

                                                        let raw_exe = match std::env::current_exe() {
                                                            Ok(p) => p,
                                                            Err(e) => {
                                                                let msg = format!("Failed to resolve current_exe: {}", e);
                                                                error!("{}", msg);
                                                                let _ = status_tx.send(serde_json::json!({
                                                                    "event": "update_status",
                                                                    "status": "failed",
                                                                    "message": msg
                                                                }).to_string()).await;
                                                                return;
                                                            }
                                                        };
                                                        let target_exe_str = raw_exe.to_string_lossy();
                                                        let clean_target = target_exe_str.strip_prefix(r"\\?\").unwrap_or(&target_exe_str).to_string();
                                                        let tmp_exe_str = tmp_exe.to_string_lossy();
                                                        let clean_tmp = tmp_exe_str.strip_prefix(r"\\?\").unwrap_or(&tmp_exe_str).to_string();

                                                        #[cfg(target_os = "windows")]
                                                        {
                                                            use std::os::windows::process::CommandExt;
                                                            const CREATE_NO_WINDOW: u32 = 0x08000000;
                                                            let bat_path = tmp_dir.join("emp-agent-updater.bat");
                                                            let bat_content = format!(
                                                                "@echo off\r\n\
                                                                for /L %%i in (1,1,15) do (\r\n\
                                                                  move /Y \"{}\" \"{}\" >nul 2>&1\r\n\
                                                                  if not errorlevel 1 goto start_new\r\n\
                                                                  timeout /t 1 /nobreak >nul\r\n\
                                                                )\r\n\
                                                                goto cleanup\r\n\
                                                                :start_new\r\n\
                                                                start \"\" \"{}\"\r\n\
                                                                :cleanup\r\n\
                                                                del \"%~f0\"\r\n",
                                                                clean_tmp,
                                                                clean_target,
                                                                clean_target
                                                            );
                                                            if let Err(e) = std::fs::write(&bat_path, bat_content) {
                                                                let msg = format!("Failed to write updater batch script: {}", e);
                                                                error!("{}", msg);
                                                                let _ = status_tx.send(serde_json::json!({
                                                                    "event": "update_status",
                                                                    "status": "failed",
                                                                    "message": msg
                                                                }).to_string()).await;
                                                                return;
                                                            }

                                                            let _ = status_tx.send(serde_json::json!({
                                                                "event": "update_status",
                                                                "status": "installing",
                                                                "message": "Replacing binary and restarting agent..."
                                                            }).to_string()).await;
                                                            sleep(Duration::from_millis(300)).await;

                                                            if let Err(e) = std::process::Command::new("cmd")
                                                                .args(["/C", &bat_path.to_string_lossy()])
                                                                .creation_flags(CREATE_NO_WINDOW)
                                                                .spawn()
                                                            {
                                                                let msg = format!("Failed to spawn updater helper: {}", e);
                                                                error!("{}", msg);
                                                                let _ = status_tx.send(serde_json::json!({
                                                                    "event": "update_status",
                                                                    "status": "failed",
                                                                    "message": msg
                                                                }).to_string()).await;
                                                                return;
                                                            }
                                                            info!("Updater batch spawned. Exiting current agent for replacement...");
                                                            std::process::exit(0);
                                                        }
                                                    }
                                                    Ok(bytes) => {
                                                        let msg = format!("Downloaded update binary invalid (size={})", bytes.len());
                                                        error!("{}", msg);
                                                        let _ = status_tx.send(serde_json::json!({
                                                            "event": "update_status",
                                                            "status": "failed",
                                                            "message": msg
                                                        }).to_string()).await;
                                                    }
                                                    Err(e) => {
                                                        let msg = format!("Failed to download agent update: {}", e);
                                                        drop(e);
                                                        error!("{}", msg);
                                                        let _ = status_tx.send(serde_json::json!({
                                                            "event": "update_status",
                                                            "status": "failed",
                                                            "message": msg
                                                        }).to_string()).await;
                                                    }
                                                }
                                            });
                                        }
                                    }
                                    "SET_FPS" | "CONFIG" => {
                                        if let Some(fps) = v.get("fps").and_then(|f| f.as_u64()) {
                                            info!("Updated live stream target FPS to: {}", fps);
                                            fps_for_recv.store(fps, Ordering::Relaxed);
                                        }
                                        if let Some(quality) = v.get("quality").and_then(|q| q.as_u64()) {
                                            quality_for_recv.store(quality as u8, Ordering::Relaxed);
                                        }
                                    }
                                    "START_AUDIO" => {
                                        info!("Received START_AUDIO command from server.");
                                        audio_flag_for_recv.store(true, Ordering::Relaxed);
                                    }
                                    "STOP_AUDIO" => {
                                        info!("Received STOP_AUDIO command from server.");
                                        audio_flag_for_recv.store(false, Ordering::Relaxed);
                                    }
                                    "STOP_STREAM" => {
                                        info!("Received STOP_STREAM command from server.");
                                        streaming_flag_for_recv.store(false, Ordering::Relaxed);
                                        audio_flag_for_recv.store(false, Ordering::Relaxed);
                                    }
                                    _ => {}
                                }
                            }
                        }
                        Ok(Message::Ping(_)) => {
                            // Automatically handled by tungstenite pong
                        }
                        Ok(Message::Close(_)) => {
                            warn!("Server requested live stream close.");
                            break;
                        }
                        Err(e) => {
                            warn!("Live stream websocket read error: {}", e);
                            break;
                        }
                        _ => {}
                    }
                }

                // Clean up when disconnected
                streaming_active.store(false, Ordering::Relaxed);
                audio_active.store(false, Ordering::Relaxed);
                capture_handle.abort();
                send_task.abort();
            }
            Err(e) => {
                warn!("Live stream websocket connection failed: {}. Retrying in 10s...", e);
            }
        }

        // Wait before reconnecting to prevent thrashing
        sleep(Duration::from_secs(10)).await;
    }
}
