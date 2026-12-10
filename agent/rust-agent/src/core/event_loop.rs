use chrono::Utc;
use std::time::{Duration, Instant};
use std::sync::{Arc, RwLock};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use serde_json::json;
use log::{info, error};

use crate::cache::sqlite_cache::SqliteCache;
use crate::network::client::ApiClient;
use crate::core::window::{get_active_window, ActiveWindowInfo};
use crate::core::idle::get_idle_time_seconds;
use crate::core::screenshot::capture_screen;
use crate::core::input_monitor::{
    get_cursor_pos, start_input_hooks, take_keystrokes, take_mouse_clicks, JigglerDetector,
};
use crate::core::browser_url::{detect_browser_name, get_active_browser_url};

struct BrowserSession {
    browser_name: String,
    url: String,
    domain: String,
    page_title: String,
    started_mono: Instant,
}

fn flush_browser_session(
    cache: &SqliteCache,
    session_opt: &mut Option<BrowserSession>,
    active_user: &str,
    now: chrono::DateTime<Utc>,
    trim_secs: i64,
) {
    if let Some(session) = session_opt.take() {
        let duration = (session.started_mono.elapsed().as_secs() as i64 - trim_secs).max(0);
        if duration > 0 {
            let end_ts = now - chrono::Duration::seconds(trim_secs);
            let start_ts = end_ts - chrono::Duration::seconds(duration);
            let log = json!({
                "user_identity": active_user,
                "browser_name": session.browser_name,
                "url": session.url,
                "domain": session.domain,
                "page_title": session.page_title,
                "start_time": start_ts.to_rfc3339(),
                "end_time": end_ts.to_rfc3339(),
                "duration_seconds": duration
            });
            let _ = cache.save_log("browser", &log.to_string());
        }
    }
}

fn app_matches_filter(process_name: &str, filter_apps: &[String]) -> bool {
    if filter_apps.is_empty() {
        return true;
    }
    let proc_lower = process_name.trim().to_ascii_lowercase();
    let proc_stem = proc_lower.strip_suffix(".exe").unwrap_or(&proc_lower);
    filter_apps.iter().any(|item| {
        let f_lower = item.trim().to_ascii_lowercase();
        if f_lower.is_empty() {
            return false;
        }
        let f_stem = f_lower.strip_suffix(".exe").unwrap_or(&f_lower);
        proc_lower == f_lower || proc_stem == f_stem
    })
}

pub async fn start_event_loop(
    api_client: ApiClient,
    cache: SqliteCache,
    idle_threshold_seconds: Arc<AtomicU64>,
    capture_screenshots: Arc<AtomicBool>,
    screenshot_interval_seconds: Arc<AtomicU64>,
    track_input_activity: Arc<AtomicBool>,
    keyboard_tracked_apps: Arc<RwLock<Vec<String>>>,
    track_mouse_movement: Arc<AtomicBool>,
    detect_mouse_jiggler: Arc<AtomicBool>,
    update_interval_seconds: u64,
) {
    let mut interval = tokio::time::interval(Duration::from_secs(1));
    
    let mut current_window: Option<ActiveWindowInfo> = None;
    let mut window_mono = Instant::now();
    let mut current_browser: Option<BrowserSession> = None;
    let mut last_browser_poll = Instant::now() - Duration::from_secs(10);
    
    // Idle tracking state
    let mut is_idle = false;
    let mut idle_mono = Instant::now();
    let mut idle_offset_secs: i64 = 0;
    
    // Screenshot schedule tracker
    let mut last_screenshot_mono = Instant::now();

    // Non-content keyboard count & mouse activity state
    let input_flush_secs = update_interval_seconds.max(30) as u64;
    let mut input_segment_mono = Instant::now();
    let mut seg_keystrokes: u64 = 0;
    let mut seg_typing_secs: u64 = 0;
    let mut seg_mouse_dist: u64 = 0;
    let mut seg_mouse_active_secs: u64 = 0;
    let mut seg_mouse_clicks: u64 = 0;
    let mut seg_jiggler_suspected = false;
    let mut prev_cursor: Option<(i32, i32)> = None;
    let mut jiggler_detector = JigglerDetector::new();

    if track_input_activity.load(Ordering::Relaxed)
        || track_mouse_movement.load(Ordering::Relaxed)
        || detect_mouse_jiggler.load(Ordering::Relaxed)
    {
        start_input_hooks();
    }
    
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
        // Confirm idle only after `idle_threshold_seconds` (default 5m).
        // If confirmed, count idle starting after the 2-minute (120s) grace period
        // and trim that idle portion from the open active app segment.
        const IDLE_GRACE_SECS: u64 = 120;
        let current_idle_thresh = idle_threshold_seconds.load(Ordering::Relaxed);
        let idle_sec = get_idle_time_seconds();
        if idle_sec >= current_idle_thresh {
            if !is_idle {
                // User confirmed idle (>= threshold): count idle after 2m grace (or full idle_sec if threshold <= 120s)
                let counted_idle = if current_idle_thresh > IDLE_GRACE_SECS {
                    idle_sec.saturating_sub(IDLE_GRACE_SECS)
                } else {
                    idle_sec
                } as i64;

                is_idle = true;
                idle_mono = Instant::now();
                idle_offset_secs = counted_idle;
                
                // Flush the current active window log segment, excluding the counted idle time
                if let Some(ref win) = current_window {
                    let raw_duration = window_mono.elapsed().as_secs() as i64;
                    let duration = (raw_duration - counted_idle).max(0);
                    if duration > 0 {
                        let end_ts = now - chrono::Duration::seconds(counted_idle);
                        let start_ts = end_ts - chrono::Duration::seconds(duration);
                        let log = json!({
                            "user_identity": active_user,
                            "app_name": win.process_name,
                            "window_title": win.title,
                            "executable_path": win.exe_path,
                            "start_time": start_ts.to_rfc3339(),
                            "end_time": end_ts.to_rfc3339(),
                            "duration_seconds": duration
                        });
                        let _ = cache.save_log("app", &log.to_string());
                    }

                    let input_dur = (input_segment_mono.elapsed().as_secs() as i64 - counted_idle).max(0);
                    if input_dur > 0 && (seg_keystrokes > 0 || seg_mouse_dist > 0 || seg_mouse_clicks > 0 || seg_jiggler_suspected) {
                        let input_end_ts = now - chrono::Duration::seconds(counted_idle);
                        let input_start_ts = input_end_ts - chrono::Duration::seconds(input_dur);
                        let input_log = json!({
                            "user_identity": active_user,
                            "app_name": win.process_name,
                            "window_title": win.title,
                            "start_time": input_start_ts.to_rfc3339(),
                            "end_time": input_end_ts.to_rfc3339(),
                            "duration_seconds": input_dur,
                            "keystroke_count": seg_keystrokes,
                            "active_typing_seconds": seg_typing_secs,
                            "mouse_distance_px": seg_mouse_dist,
                            "mouse_active_seconds": seg_mouse_active_secs,
                            "mouse_clicks": seg_mouse_clicks,
                            "jiggler_suspected": seg_jiggler_suspected
                        });
                        let _ = cache.save_log("input", &input_log.to_string());
                    }
                }
                seg_keystrokes = 0;
                seg_typing_secs = 0;
                seg_mouse_dist = 0;
                seg_mouse_active_secs = 0;
                seg_mouse_clicks = 0;
                seg_jiggler_suspected = false;
                input_segment_mono = Instant::now();
                prev_cursor = None;
                jiggler_detector.reset();
                current_window = None;
                flush_browser_session(&cache, &mut current_browser, &active_user, now, counted_idle);
            } else if idle_mono.elapsed().as_secs() >= update_interval_seconds.max(30) {
                // Periodically flush ongoing idle time so dashboard updates live while user is away
                let duration = (idle_mono.elapsed().as_secs() as i64) + idle_offset_secs;
                if duration > 0 {
                    let start_ts = now - chrono::Duration::seconds(duration);
                    let log = json!({
                        "user_identity": active_user,
                        "start_time": start_ts.to_rfc3339(),
                        "end_time": now.to_rfc3339(),
                        "duration_seconds": duration,
                        "reason": "Keyboard/Mouse Inactivity"
                    });
                    let _ = cache.save_log("idle", &log.to_string());
                }
                idle_mono = Instant::now();
                idle_offset_secs = 0;
            }
        } else if is_idle {
            // User just came back from idle state
            is_idle = false;
            let duration = (idle_mono.elapsed().as_secs() as i64) + idle_offset_secs;
            if duration > 0 {
                let start_ts = now - chrono::Duration::seconds(duration);
                let log = json!({
                    "user_identity": active_user,
                    "start_time": start_ts.to_rfc3339(),
                    "end_time": now.to_rfc3339(),
                    "duration_seconds": duration,
                    "reason": "Keyboard/Mouse Inactivity"
                });
                let _ = cache.save_log("idle", &log.to_string());
            }
            window_mono = Instant::now();
            input_segment_mono = Instant::now();
        }

        // 2. Active Window Tracking & Input Metrics (only if not idle)
        let cfg_track_input = track_input_activity.load(Ordering::Relaxed);
        let cfg_track_mouse = track_mouse_movement.load(Ordering::Relaxed);
        let cfg_detect_jiggler = detect_mouse_jiggler.load(Ordering::Relaxed);

        if cfg_track_input || cfg_track_mouse || cfg_detect_jiggler {
            start_input_hooks();
        }

        let raw_keys = take_keystrokes();
        let raw_clicks = take_mouse_clicks();
        let cur_pos = if cfg_track_mouse || cfg_detect_jiggler {
            get_cursor_pos()
        } else {
            None
        };
        let dist_px: u64 = match (prev_cursor, cur_pos) {
            (Some((px, py)), Some((cx, cy))) => {
                let dx = (cx - px) as f64;
                let dy = (cy - py) as f64;
                ((dx * dx + dy * dy).sqrt().round()) as u64
            }
            _ => 0,
        };
        prev_cursor = cur_pos;

        if !is_idle {
            let polled_window = get_active_window();
            match (&current_window, &polled_window) {
                (None, Some(new_win)) => {
                    current_window = Some(new_win.clone());
                    window_mono = Instant::now();
                    input_segment_mono = Instant::now();
                }
                (Some(old_win), Some(new_win)) => {
                    if old_win.title != new_win.title || old_win.process_name != new_win.process_name {
                        // Window changed! Log the old one
                        let duration = window_mono.elapsed().as_secs() as i64;
                        if duration > 0 {
                            let start_ts = now - chrono::Duration::seconds(duration);
                            let log = json!({
                                "user_identity": active_user,
                                "app_name": old_win.process_name,
                                "window_title": old_win.title,
                                "executable_path": old_win.exe_path,
                                "start_time": start_ts.to_rfc3339(),
                                "end_time": now.to_rfc3339(),
                                "duration_seconds": duration
                            });
                            let _ = cache.save_log("app", &log.to_string());
                        }

                        let input_dur = input_segment_mono.elapsed().as_secs() as i64;
                        if input_dur > 0 && (seg_keystrokes > 0 || seg_mouse_dist > 0 || seg_mouse_clicks > 0 || seg_jiggler_suspected) {
                            let input_start_ts = now - chrono::Duration::seconds(input_dur);
                            let input_log = json!({
                                "user_identity": active_user,
                                "app_name": old_win.process_name,
                                "window_title": old_win.title,
                                "start_time": input_start_ts.to_rfc3339(),
                                "end_time": now.to_rfc3339(),
                                "duration_seconds": input_dur,
                                "keystroke_count": seg_keystrokes,
                                "active_typing_seconds": seg_typing_secs,
                                "mouse_distance_px": seg_mouse_dist,
                                "mouse_active_seconds": seg_mouse_active_secs,
                                "mouse_clicks": seg_mouse_clicks,
                                "jiggler_suspected": seg_jiggler_suspected
                            });
                            let _ = cache.save_log("input", &input_log.to_string());
                        }
                        seg_keystrokes = 0;
                        seg_typing_secs = 0;
                        seg_mouse_dist = 0;
                        seg_mouse_active_secs = 0;
                        seg_mouse_clicks = 0;
                        seg_jiggler_suspected = false;
                        input_segment_mono = Instant::now();
                        
                        // Set current to new
                        current_window = Some(new_win.clone());
                        window_mono = Instant::now();
                    }
                }
                (Some(old_win), None) => {
                    // Current window closed/lost
                    let duration = window_mono.elapsed().as_secs() as i64;
                    if duration > 0 {
                        let start_ts = now - chrono::Duration::seconds(duration);
                        let log = json!({
                            "user_identity": active_user,
                            "app_name": old_win.process_name,
                            "window_title": old_win.title,
                            "executable_path": old_win.exe_path,
                            "start_time": start_ts.to_rfc3339(),
                            "end_time": now.to_rfc3339(),
                            "duration_seconds": duration
                        });
                        let _ = cache.save_log("app", &log.to_string());
                    }

                    let input_dur = input_segment_mono.elapsed().as_secs() as i64;
                    if input_dur > 0 && (seg_keystrokes > 0 || seg_mouse_dist > 0 || seg_mouse_clicks > 0 || seg_jiggler_suspected) {
                        let input_start_ts = now - chrono::Duration::seconds(input_dur);
                        let input_log = json!({
                            "user_identity": active_user,
                            "app_name": old_win.process_name,
                            "window_title": old_win.title,
                            "start_time": input_start_ts.to_rfc3339(),
                            "end_time": now.to_rfc3339(),
                            "duration_seconds": input_dur,
                            "keystroke_count": seg_keystrokes,
                            "active_typing_seconds": seg_typing_secs,
                            "mouse_distance_px": seg_mouse_dist,
                            "mouse_active_seconds": seg_mouse_active_secs,
                            "mouse_clicks": seg_mouse_clicks,
                            "jiggler_suspected": seg_jiggler_suspected
                        });
                        let _ = cache.save_log("input", &input_log.to_string());
                    }
                    seg_keystrokes = 0;
                    seg_typing_secs = 0;
                    seg_mouse_dist = 0;
                    seg_mouse_active_secs = 0;
                    seg_mouse_clicks = 0;
                    seg_jiggler_suspected = false;
                    input_segment_mono = Instant::now();
                    current_window = None;
                }
                (None, None) => {}
            }

            if let Some(ref win) = current_window {
                // Built-in browser URL/domain tracking via Windows UI Automation
                if let Some(browser_name) = detect_browser_name(&win.process_name) {
                    if last_browser_poll.elapsed() >= Duration::from_secs(3)
                        || current_browser.as_ref().map(|b| b.page_title.as_str()) != Some(win.title.as_str())
                    {
                        last_browser_poll = Instant::now();
                        if let Some((url, domain)) = get_active_browser_url() {
                            let same = current_browser.as_ref().map_or(false, |b| {
                                b.browser_name == browser_name && b.url == url
                            });
                            if !same {
                                flush_browser_session(&cache, &mut current_browser, &active_user, now, 0);
                                current_browser = Some(BrowserSession {
                                    browser_name: browser_name.to_string(),
                                    url,
                                    domain,
                                    page_title: win.title.clone(),
                                    started_mono: Instant::now(),
                                });
                            }
                        }
                    }
                } else {
                    flush_browser_session(&cache, &mut current_browser, &active_user, now, 0);
                }

                if cfg_track_input {
                    let apps_guard = keyboard_tracked_apps.read().unwrap();
                    if app_matches_filter(&win.process_name, &apps_guard) && raw_keys > 0 {
                        seg_keystrokes += raw_keys;
                        seg_typing_secs += 1;
                    }
                }
                if cfg_track_mouse {
                    seg_mouse_dist += dist_px;
                    seg_mouse_clicks += raw_clicks;
                    if dist_px > 0 || raw_clicks > 0 {
                        seg_mouse_active_secs += 1;
                    }
                }
                if cfg_detect_jiggler {
                    if jiggler_detector.record_tick(cur_pos, dist_px, raw_keys, raw_clicks) {
                        seg_jiggler_suspected = true;
                    }
                } else {
                    jiggler_detector.reset();
                }

                let input_dur_u64 = input_segment_mono.elapsed().as_secs();
                if input_dur_u64 >= input_flush_secs
                    && (seg_keystrokes > 0 || seg_mouse_dist > 0 || seg_mouse_clicks > 0 || seg_jiggler_suspected)
                {
                    let input_dur = input_dur_u64 as i64;
                    let input_start_ts = now - chrono::Duration::seconds(input_dur);
                    let input_log = json!({
                        "user_identity": active_user,
                        "app_name": win.process_name,
                        "window_title": win.title,
                        "start_time": input_start_ts.to_rfc3339(),
                        "end_time": now.to_rfc3339(),
                        "duration_seconds": input_dur,
                        "keystroke_count": seg_keystrokes,
                        "active_typing_seconds": seg_typing_secs,
                        "mouse_distance_px": seg_mouse_dist,
                        "mouse_active_seconds": seg_mouse_active_secs,
                        "mouse_clicks": seg_mouse_clicks,
                        "jiggler_suspected": seg_jiggler_suspected
                    });
                    let _ = cache.save_log("input", &input_log.to_string());
                    seg_keystrokes = 0;
                    seg_typing_secs = 0;
                    seg_mouse_dist = 0;
                    seg_mouse_active_secs = 0;
                    seg_mouse_clicks = 0;
                    seg_jiggler_suspected = false;
                    input_segment_mono = Instant::now();
                }
            }
        } else {
            flush_browser_session(&cache, &mut current_browser, &active_user, now, 0);
            jiggler_detector.reset();
        }

        // 3. Screenshot Capture Scheduler (only if not idle and configured)
        let do_capture = capture_screenshots.load(Ordering::Relaxed);
        let current_interval = screenshot_interval_seconds.load(Ordering::Relaxed);
        if do_capture && !is_idle {
            let elapsed = last_screenshot_mono.elapsed().as_secs();
            if elapsed >= current_interval {
                last_screenshot_mono = Instant::now();
                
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
