use chrono::Utc;
use std::time::Duration;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use serde_json::json;
use log::{info, error};

use crate::cache::sqlite_cache::SqliteCache;
use crate::network::client::ApiClient;
use crate::core::window::{get_active_window, ActiveWindowInfo};
use crate::core::idle::get_idle_time_seconds;
use crate::core::screenshot::capture_screen;

pub async fn start_event_loop(
    api_client: ApiClient,
    cache: SqliteCache,
    idle_threshold_seconds: Arc<AtomicU64>,
    capture_screenshots: Arc<AtomicBool>,
    screenshot_interval_seconds: Arc<AtomicU64>,
) {
    let mut interval = tokio::time::interval(Duration::from_secs(1));
    
    let mut current_window: Option<ActiveWindowInfo> = None;
    let mut window_start = Utc::now();
    
    // Idle tracking state
    let mut is_idle = false;
    let mut idle_start = Utc::now();
    
    // Screenshot schedule tracker
    let mut last_screenshot = Utc::now();
    
    info!("Main event loop tracking started.");

    loop {
        interval.tick().await;
        
        let now = Utc::now();
        let active_user = if cfg!(target_os = "windows") {
            std::env::var("USERNAME").unwrap_or_else(|_| "UnknownUser".to_string())
        } else {
            std::env::var("USER").unwrap_or_else(|_| "UnknownUser".to_string())
        };

        // 1. Idle Detection
        let current_idle_thresh = idle_threshold_seconds.load(Ordering::Relaxed);
        let idle_sec = get_idle_time_seconds();
        if idle_sec >= current_idle_thresh {
            if !is_idle {
                // User just went idle
                is_idle = true;
                idle_start = now - chrono::Duration::seconds(idle_sec as i64);
                
                // Flush the current active window log segment
                if let Some(ref win) = current_window {
                    let duration = (now - window_start).num_seconds();
                    if duration > 0 {
                        let log = json!({
                            "user_identity": active_user,
                            "app_name": win.process_name,
                            "window_title": win.title,
                            "executable_path": win.exe_path,
                            "start_time": window_start.to_rfc3339(),
                            "end_time": now.to_rfc3339(),
                            "duration_seconds": duration
                        });
                        let _ = cache.save_log("app", &log.to_string());
                    }
                }
                current_window = None;
            }
        } else if is_idle {
            // User just came back from idle state
            is_idle = false;
            let duration = (now - idle_start).num_seconds();
            if duration > 0 {
                let log = json!({
                    "user_identity": active_user,
                    "start_time": idle_start.to_rfc3339(),
                    "end_time": now.to_rfc3339(),
                    "duration_seconds": duration,
                    "reason": "Keyboard/Mouse Inactivity"
                });
                let _ = cache.save_log("idle", &log.to_string());
            }
            window_start = now;
        }

        // 2. Active Window Tracking (only if not idle)
        if !is_idle {
            let polled_window = get_active_window();
            match (&current_window, &polled_window) {
                (None, Some(new_win)) => {
                    current_window = Some(new_win.clone());
                    window_start = now;
                }
                (Some(old_win), Some(new_win)) => {
                    if old_win.title != new_win.title || old_win.process_name != new_win.process_name {
                        // Window changed! Log the old one
                        let duration = (now - window_start).num_seconds();
                        if duration > 0 {
                            let log = json!({
                                "user_identity": active_user,
                                "app_name": old_win.process_name,
                                "window_title": old_win.title,
                                "executable_path": old_win.exe_path,
                                "start_time": window_start.to_rfc3339(),
                                "end_time": now.to_rfc3339(),
                                "duration_seconds": duration
                            });
                            let _ = cache.save_log("app", &log.to_string());
                        }
                        
                        // Set current to new
                        current_window = Some(new_win.clone());
                        window_start = now;
                    }
                }
                (Some(old_win), None) => {
                    // Current window closed/lost
                    let duration = (now - window_start).num_seconds();
                    if duration > 0 {
                        let log = json!({
                            "user_identity": active_user,
                            "app_name": old_win.process_name,
                            "window_title": old_win.title,
                            "executable_path": old_win.exe_path,
                            "start_time": window_start.to_rfc3339(),
                            "end_time": now.to_rfc3339(),
                            "duration_seconds": duration
                        });
                        let _ = cache.save_log("app", &log.to_string());
                    }
                    current_window = None;
                }
                (None, None) => {}
            }
        }

        // 3. Screenshot Capture Scheduler (only if not idle and configured)
        let do_capture = capture_screenshots.load(Ordering::Relaxed);
        let current_interval = screenshot_interval_seconds.load(Ordering::Relaxed);
        if do_capture && !is_idle {
            let elapsed = (now - last_screenshot).num_seconds() as u64;
            if elapsed >= current_interval {
                last_screenshot = now;
                
                // Spawn blocking thread for screen capture
                let api_client_clone = api_client.clone();
                let active_user_clone = active_user.clone();
                tokio::spawn(async move {
                    if let Some(jpeg) = capture_screen(75).ok() {
                        let cap_time = Utc::now().to_rfc3339();
                        if let Err(e) = api_client_clone.upload_screenshot(
                            jpeg,
                            &active_user_clone,
                            "Interval",
                            0,
                            &cap_time
                        ).await {
                            error!("Screenshot upload failed: {}", e);
                        }
                    }
                });
            }
        }
    }
}
