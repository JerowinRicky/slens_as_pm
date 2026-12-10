use crate::cache::sqlite_cache::SqliteCache;
use chrono::Utc;
use log::{info, warn};
use serde_json::json;
use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

#[derive(Clone)]
struct ClipboardFileEntry {
    source_path: String,
    is_cut: bool,
    captured_at: Instant,
}

fn is_noisy_path(path_str: &str) -> bool {
    let low = path_str.to_lowercase();
    if low.contains("\\appdata\\")
        || low.contains("\\windows\\")
        || low.contains("\\programdata\\")
        || low.contains("\\program files")
        || low.contains("\\$recycle.bin")
        || low.contains("\\system volume information")
        || low.contains("\\node_modules\\")
        || low.contains("\\.git\\")
    {
        return true;
    }
    if let Some(name) = Path::new(path_str).file_name().and_then(|n| n.to_str()) {
        let nl = name.to_lowercase();
        if nl.starts_with("~$")
            || nl.ends_with(".tmp")
            || nl.ends_with(".crdownload")
            || nl.ends_with(".part")
            || nl.ends_with(".partial")
            || nl == "desktop.ini"
            || nl == "thumbs.db"
        {
            return true;
        }
    }
    false
}

fn extract_extension(path: &Path, is_dir: bool) -> Option<String> {
    if is_dir {
        return None;
    }
    path.extension()
        .and_then(|e| e.to_str())
        .map(|s| format!(".{}", s.to_lowercase()))
}

fn get_active_user() -> String {
    if cfg!(target_os = "windows") {
        std::env::var("USERNAME").unwrap_or_else(|_| "UnknownUser".to_string())
    } else {
        std::env::var("USER").unwrap_or_else(|_| "UnknownUser".to_string())
    }
}

fn save_file_event(
    cache: &SqliteCache,
    action: &str,
    file_name: &str,
    ext: Option<String>,
    source_path: &str,
    dest_path: Option<&str>,
    size_bytes: Option<u64>,
    is_dir: bool,
) {
    let payload = json!({
        "user_identity": get_active_user(),
        "action": action,
        "file_name": file_name,
        "file_extension": ext,
        "source_path": source_path,
        "destination_path": dest_path,
        "file_size_bytes": size_bytes,
        "is_directory": is_dir,
        "occurred_at": Utc::now().to_rfc3339(),
    });
    let _ = cache.save_log("file", &payload.to_string());
}

#[cfg(target_os = "windows")]
pub fn start_file_monitor(cache: SqliteCache) {
    let clipboard_map: Arc<Mutex<HashMap<String, ClipboardFileEntry>>> =
        Arc::new(Mutex::new(HashMap::new()));

    // 1. Clipboard watcher thread (tracks CF_HDROP + Preferred DropEffect for COPY vs CUT)
    let clip_map_clone = clipboard_map.clone();
    std::thread::spawn(move || {
        use std::ffi::OsString;
        use std::os::windows::ffi::OsStringExt;
        use windows::core::PCWSTR;
        use windows::Win32::Foundation::HGLOBAL;
        use windows::Win32::System::DataExchange::{
            CloseClipboard, GetClipboardData, GetClipboardSequenceNumber, OpenClipboard,
            RegisterClipboardFormatW,
        };
        use windows::Win32::System::Memory::{GlobalLock, GlobalUnlock};
        use windows::Win32::UI::Shell::{DragQueryFileW, HDROP};

        const CF_HDROP_FMT: u32 = 15;
        const DROPEFFECT_MOVE: u32 = 2;

        let pref_name: Vec<u16> = "Preferred DropEffect\0".encode_utf16().collect();
        let pref_fmt = unsafe { RegisterClipboardFormatW(PCWSTR(pref_name.as_ptr())) };
        let mut last_seq: u32 = 0;

        loop {
            std::thread::sleep(Duration::from_millis(450));
            let seq = unsafe { GetClipboardSequenceNumber() };
            if seq == 0 || seq == last_seq {
                continue;
            }
            last_seq = seq;

            unsafe {
                if OpenClipboard(None).is_err() {
                    continue;
                }

                let mut is_cut = false;
                if pref_fmt != 0 {
                    if let Ok(h_eff) = GetClipboardData(pref_fmt) {
                        if h_eff.0 != 0 {
                            let hg = HGLOBAL(h_eff.0 as _);
                            let ptr = GlobalLock(hg) as *const u32;
                            if !ptr.is_null() {
                                let effect = *ptr;
                                if (effect & DROPEFFECT_MOVE) != 0 {
                                    is_cut = true;
                                }
                                let _ = GlobalUnlock(hg);
                            }
                        }
                    }
                }

                if let Ok(h_drop) = GetClipboardData(CF_HDROP_FMT) {
                    let hdrop = HDROP(h_drop.0 as _);
                    let count = DragQueryFileW(hdrop, 0xFFFF_FFFF, None);
                    if count > 0 {
                        let mut guard = clip_map_clone.lock().unwrap();
                        // Prune entries older than 10 minutes
                        guard.retain(|_, v| v.captured_at.elapsed() < Duration::from_secs(600));
                        for idx in 0..count.min(50) {
                            let needed = DragQueryFileW(hdrop, idx, None);
                            if needed > 0 {
                                let mut buf = vec![0u16; (needed + 1) as usize];
                                let written = DragQueryFileW(hdrop, idx, Some(&mut buf));
                                if written > 0 {
                                    let p_str = OsString::from_wide(&buf[..written as usize])
                                        .to_string_lossy()
                                        .to_string();
                                    if !is_noisy_path(&p_str) {
                                        if let Some(fname) = Path::new(&p_str).file_name().and_then(|n| n.to_str()) {
                                            guard.insert(
                                                fname.to_lowercase(),
                                                ClipboardFileEntry {
                                                    source_path: p_str,
                                                    is_cut,
                                                    captured_at: Instant::now(),
                                                },
                                            );
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                let _ = CloseClipboard();
            }
        }
    });

    // 2. Determine directories to watch (Desktop, Documents, Downloads + non-C drives)
    let mut watch_dirs: Vec<PathBuf> = Vec::new();
    if let Ok(profile) = std::env::var("USERPROFILE") {
        let base = PathBuf::from(profile);
        for sub in ["Desktop", "Documents", "Downloads"] {
            let p = base.join(sub);
            if p.is_dir() {
                watch_dirs.push(p);
            }
        }
    }
    for letter in b'D'..=b'Z' {
        let drive = PathBuf::from(format!("{}:\\", letter as char));
        if drive.is_dir() {
            watch_dirs.push(drive);
        }
    }

    info!("File activity monitor watching {} location(s)", watch_dirs.len());

    for dir in watch_dirs {
        let cache_c = cache.clone();
        let clip_c = clipboard_map.clone();
        std::thread::spawn(move || {
            watch_directory_loop(dir, cache_c, clip_c);
        });
    }
}

#[cfg(target_os = "windows")]
fn watch_directory_loop(
    dir: PathBuf,
    cache: SqliteCache,
    clipboard_map: Arc<Mutex<HashMap<String, ClipboardFileEntry>>>,
) {
    use std::ffi::OsString;
    use std::os::windows::ffi::{OsStrExt, OsStringExt};
    use windows::core::PCWSTR;
    use windows::Win32::Foundation::{CloseHandle, INVALID_HANDLE_VALUE};
    use windows::Win32::Storage::FileSystem::{
        CreateFileW, ReadDirectoryChangesW, FILE_ACTION_ADDED, FILE_ACTION_MODIFIED,
        FILE_ACTION_REMOVED, FILE_ACTION_RENAMED_NEW_NAME, FILE_ACTION_RENAMED_OLD_NAME,
        FILE_FLAG_BACKUP_SEMANTICS, FILE_LIST_DIRECTORY, FILE_NOTIFY_CHANGE_DIR_NAME,
        FILE_NOTIFY_CHANGE_FILE_NAME, FILE_NOTIFY_CHANGE_LAST_WRITE, FILE_NOTIFY_CHANGE_SIZE,
        FILE_NOTIFY_INFORMATION, FILE_SHARE_DELETE, FILE_SHARE_READ, FILE_SHARE_WRITE,
        OPEN_EXISTING,
    };

    let wide_dir: Vec<u16> = dir
        .as_os_str()
        .encode_wide()
        .chain(std::iter::once(0))
        .collect();

    let handle = unsafe {
        CreateFileW(
            PCWSTR(wide_dir.as_ptr()),
            FILE_LIST_DIRECTORY.0,
            FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
            None,
            OPEN_EXISTING,
            FILE_FLAG_BACKUP_SEMANTICS,
            None,
        )
    };

    let handle = match handle {
        Ok(h) if h != INVALID_HANDLE_VALUE => h,
        _ => {
            warn!("Cannot watch directory: {}", dir.display());
            return;
        }
    };

    let mut buffer = vec![0u8; 64 * 1024];
    let mut pending_rename_old: Option<PathBuf> = None;
    let mut recent_events: HashMap<String, Instant> = HashMap::new();
    let mut known_dirs: HashSet<String> = HashSet::new();

    loop {
        let mut bytes_returned: u32 = 0;
        let ok = unsafe {
            ReadDirectoryChangesW(
                handle,
                buffer.as_mut_ptr() as *mut _,
                buffer.len() as u32,
                true,
                FILE_NOTIFY_CHANGE_FILE_NAME
                    | FILE_NOTIFY_CHANGE_DIR_NAME
                    | FILE_NOTIFY_CHANGE_LAST_WRITE
                    | FILE_NOTIFY_CHANGE_SIZE,
                Some(&mut bytes_returned),
                None,
                None,
            )
        };

        if ok.is_err() || bytes_returned == 0 {
            std::thread::sleep(Duration::from_secs(2));
            continue;
        }

        let mut offset = 0usize;
        loop {
            if offset + std::mem::size_of::<FILE_NOTIFY_INFORMATION>() > bytes_returned as usize {
                break;
            }
            let info_ptr = unsafe { &*(buffer.as_ptr().add(offset) as *const FILE_NOTIFY_INFORMATION) };
            let name_len_u16 = (info_ptr.FileNameLength as usize) / 2;
            let name_slice = unsafe {
                std::slice::from_raw_parts(info_ptr.FileName.as_ptr(), name_len_u16)
            };
            let rel_name = OsString::from_wide(name_slice).to_string_lossy().to_string();
            let full_path = dir.join(&rel_name);
            let full_str = full_path.to_string_lossy().to_string();

            if !is_noisy_path(&full_str) {
                let fname = full_path
                    .file_name()
                    .and_then(|n| n.to_str())
                    .unwrap_or(&rel_name)
                    .to_string();

                let full_low = full_str.to_lowercase();
                if recent_events.len() > 2000 {
                    recent_events.retain(|_, t| t.elapsed() < Duration::from_secs(15));
                }

                match info_ptr.Action {
                    FILE_ACTION_ADDED => {
                        recent_events.insert(full_low.clone(), Instant::now());
                        let meta = std::fs::metadata(&full_path).ok();
                        let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
                        if is_dir {
                            known_dirs.insert(full_low.clone());
                        }
                        let size_bytes = meta.as_ref().and_then(|m| if m.is_dir() { None } else { Some(m.len()) });
                        let ext = extract_extension(&full_path, is_dir);

                        let clip_match = {
                            let guard = clipboard_map.lock().unwrap();
                            guard.get(&fname.to_lowercase()).cloned()
                        };

                        if let Some(clip) = clip_match {
                            if clip.captured_at.elapsed() < Duration::from_secs(600)
                                && !clip.source_path.eq_ignore_ascii_case(&full_str)
                            {
                                let act = if clip.is_cut { "CUT" } else { "COPY" };
                                save_file_event(
                                    &cache,
                                    act,
                                    &fname,
                                    ext,
                                    &clip.source_path,
                                    Some(&full_str),
                                    size_bytes,
                                    is_dir,
                                );
                            } else {
                                save_file_event(&cache, "CREATE", &fname, ext, &full_str, None, size_bytes, is_dir);
                            }
                        } else {
                            save_file_event(&cache, "CREATE", &fname, ext, &full_str, None, size_bytes, is_dir);
                        }
                    }
                    FILE_ACTION_MODIFIED => {
                        let meta = std::fs::metadata(&full_path).ok();
                        let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
                        // Windows fires MODIFIED on parent folders whenever child files change;
                        // skip directories and debounce rapid save bursts (3s window).
                        if !is_dir {
                            let should_log = match recent_events.get(&full_low) {
                                Some(prev) if prev.elapsed() < Duration::from_secs(3) => false,
                                _ => true,
                            };
                            if should_log {
                                recent_events.insert(full_low.clone(), Instant::now());
                                let size_bytes = meta.as_ref().map(|m| m.len());
                                let ext = extract_extension(&full_path, false);
                                save_file_event(&cache, "MODIFY", &fname, ext, &full_str, None, size_bytes, false);
                            }
                        } else {
                            known_dirs.insert(full_low.clone());
                        }
                    }
                    FILE_ACTION_REMOVED => {
                        let was_dir = known_dirs.remove(&full_low);
                        // Skip logging DELETE if it was just moved via a recent CUT clipboard operation
                        let recently_cut = {
                            let guard = clipboard_map.lock().unwrap();
                            guard.get(&fname.to_lowercase()).map_or(false, |c| {
                                c.is_cut && c.source_path.eq_ignore_ascii_case(&full_str) && c.captured_at.elapsed() < Duration::from_secs(30)
                            })
                        };
                        if !recently_cut {
                            let ext = extract_extension(&full_path, was_dir);
                            save_file_event(&cache, "DELETE", &fname, ext, &full_str, None, None, was_dir);
                        }
                    }
                    FILE_ACTION_RENAMED_OLD_NAME => {
                        known_dirs.remove(&full_low);
                        pending_rename_old = Some(full_path);
                    }
                    FILE_ACTION_RENAMED_NEW_NAME => {
                        if let Some(old_path) = pending_rename_old.take() {
                            recent_events.insert(full_low.clone(), Instant::now());
                            let meta = std::fs::metadata(&full_path).ok();
                            let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
                            if is_dir {
                                known_dirs.insert(full_low.clone());
                            }
                            let size_bytes = meta.as_ref().and_then(|m| if m.is_dir() { None } else { Some(m.len()) });
                            let ext = extract_extension(&full_path, is_dir);
                            save_file_event(
                                &cache,
                                "RENAME",
                                &fname,
                                ext,
                                &old_path.to_string_lossy(),
                                Some(&full_str),
                                size_bytes,
                                is_dir,
                            );
                        }
                    }
                    _ => {}
                }
            }

            if info_ptr.NextEntryOffset == 0 {
                break;
            }
            offset += info_ptr.NextEntryOffset as usize;
        }
    }

    #[allow(unreachable_code)]
    unsafe {
        let _ = CloseHandle(handle);
    }
}

#[cfg(not(target_os = "windows"))]
pub fn start_file_monitor(_cache: SqliteCache) {}
