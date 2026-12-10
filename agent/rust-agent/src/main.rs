// Hide the console window completely on Windows — user never sees a terminal
#![cfg_attr(target_os = "windows", windows_subsystem = "windows")]

mod config;
mod cache;
mod network;
mod core;

use std::error::Error;
use std::fs;
use std::path::{Path, PathBuf};
use std::time::Duration;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use tokio::time::sleep;
use log::{info, warn, error};
use simplelog::{CombinedLogger, WriteLogger, LevelFilter, Config as LogConfig};

#[cfg(target_os = "windows")]
use std::os::windows::process::CommandExt;

#[cfg(target_os = "windows")]
const CREATE_NO_WINDOW: u32 = 0x08000000;

use crate::config::Config;
use crate::cache::sqlite_cache::SqliteCache;
use crate::network::client::{ApiClient, AuthError, RegisterError};
use crate::network::sync::start_sync_worker;
use crate::core::inventory::get_system_inventory;
use crate::core::browser_bridge::start_browser_ws_bridge;
use crate::core::event_loop::start_event_loop;
use crate::core::live_stream::start_live_stream_worker;
use crate::core::file_monitor::start_file_monitor;

/// Returns the binary installation directory: C:\Program Files\EMPAgent in production
fn get_agent_install_dir() -> PathBuf {
    #[cfg(target_os = "windows")]
    {
        let prog_files = std::env::var("ProgramFiles")
            .unwrap_or_else(|_| "C:\\Program Files".to_string());
        PathBuf::from(prog_files).join("EMPAgent")
    }
    #[cfg(not(target_os = "windows"))]
    {
        std::env::current_exe()
            .ok()
            .and_then(|p| p.parent().map(|parent| parent.to_path_buf()))
            .unwrap_or_else(|| PathBuf::from("."))
    }
}

/// Returns the data directory path: %ProgramData%\EMPAgent in production
fn get_agent_dir() -> PathBuf {
    #[cfg(target_os = "windows")]
    {
        let prog_data = std::env::var("ProgramData")
            .unwrap_or_else(|_| "C:\\ProgramData".to_string());
        PathBuf::from(prog_data).join("EMPAgent")
    }
    #[cfg(not(target_os = "windows"))]
    {
        PathBuf::from(".")
    }
}

/// Returns the log directory path: C:\Program Files\EMPAgent\logs
fn get_log_dir() -> PathBuf {
    get_agent_dir().join("logs")
}

/// Initialises file-based logging. Creates the log directory if it doesn't exist.
fn setup_logging() -> Result<(), Box<dyn Error>> {
    let log_dir = get_log_dir();
    fs::create_dir_all(&log_dir)?;

    let log_file_path = log_dir.join("emp-agent.log");
    let log_file = fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(&log_file_path)?;

    CombinedLogger::init(vec![
        WriteLogger::new(
            LevelFilter::Info,
            LogConfig::default(),
            log_file,
        ),
    ])?;

    info!("=== EMPAgent started. Log file: {} ===", log_file_path.display());
    Ok(())
}

fn main() -> Result<(), Box<dyn Error>> {
    // Enable Per-Monitor V2 DPI awareness before any GDI / system metric queries
    core::screenshot::init_dpi_awareness();

    let args: Vec<String> = std::env::args().collect();
    if args.iter().any(|a| a == "--service") {
        return core::service::run_service_dispatcher();
    }

    let rt = tokio::runtime::Builder::new_multi_thread()
        .enable_all()
        .build()?;
    rt.block_on(run_agent_worker(args))
}

async fn run_agent_worker(args: Vec<String>) -> Result<(), Box<dyn Error>> {
    // A. Perform self-installation check FIRST (only on Windows)
    match ensure_agent_installation() {
        Ok(should_exit) => {
            if should_exit {
                return Ok(());
            }
        }
        Err(e) => {
            eprintln!("Self-installation to C:\\Program Files\\EMPAgent failed: {}. App not installed.", e);
            return Err(format!("Self-installation failed: {}. App not installed.", e).into());
        }
    }

    // B. Single-instance mutex check (only runs when installed worker or local dev process executes)
    #[cfg(target_os = "windows")]
    let _instance_mutex = {
        use winapi::um::synchapi::CreateMutexW;
        use winapi::um::errhandlingapi::GetLastError;
        use winapi::shared::winerror::ERROR_ALREADY_EXISTS;
        use std::os::windows::ffi::OsStrExt;
        
        let mutex_name: Vec<u16> = std::ffi::OsStr::new("Global\\EMPAgentSingleInstanceMutex")
            .encode_wide()
            .chain(std::iter::once(0))
            .collect();
            
        unsafe {
            let handle = CreateMutexW(std::ptr::null_mut(), 0, mutex_name.as_ptr());
            if handle.is_null() {
                eprintln!("Failed to create named mutex for single instance validation.");
            } else if GetLastError() == ERROR_ALREADY_EXISTS {
                eprintln!("Another instance of the EMPAgent is already running. Exiting...");
                return Ok(());
            }
            handle
        }
    };

    // C. Parse CLI utility arguments
    if args.len() > 1 {
        match args[1].as_str() {
            "--register-startup" => {
                ensure_startup_registration()?;
                return Ok(());
            }
            "--unregister-startup" => {
                remove_startup_registration()?;
                return Ok(());
            }
            _ => {}
        }
    }

    // Remove legacy HKCU Run entry if left behind from older versions so it stays out of Startup apps
    let _ = remove_hkcu_run_entry();

    // D. Set up file logging (all output goes to log file from now on)
    if let Err(e) = setup_logging() {
        // Can't use log yet — nothing else we can do silently
        let _ = e;
    }

    // E. Resolve working directory to installation folder
    let agent_dir = get_agent_dir();
    let _ = std::env::set_current_dir(&agent_dir);

    info!("==================================================");
    info!("      Employee Monitoring Platform Agent v1.0      ");
    info!("==================================================");

    // 1. Load configuration (loads from file or initializes from embedded config)
    let config_path = agent_dir.join("config.json");
    let _ = fs::create_dir_all(&agent_dir);

    let mut cfg = Config::load_from_file(&config_path).map_err(|e| {
        error!("Failed to load config: {}", e);
        e
    })?;

    // Check if the running executable has a newer embedded/overlay configuration
    let embedded_cfg = Config::get_embedded_config();
    if embedded_cfg.backend_url != cfg.backend_url || embedded_cfg.enrollment_token != cfg.enrollment_token {
        info!("Updating agent config from embedded binary: backend_url -> {}, token updated", embedded_cfg.backend_url);
        cfg.backend_url = embedded_cfg.backend_url;
        cfg.enrollment_token = embedded_cfg.enrollment_token;
        cfg.device_id = None; // Force re-enrollment for new server/org
        cfg.enrolled_with_token = None;
        if let Err(e) = cfg.save_to_file(&config_path) {
            warn!("Failed to persist updated config: {}", e);
        }
    }

    info!("Configuration loaded from {} (backend_url: {})", config_path.display(), cfg.backend_url);

    // 2. Initialise SQLite cache
    let db_path = agent_dir.join("agent_cache.db");
    let cache = SqliteCache::new(&db_path).map_err(|e| {
        error!("Failed to initialise SQLite cache: {}", e);
        e
    })?;
    info!("Local SQLite cache initialised at: {}", db_path.display());

    // 3. Compile system inventory
    let inventory = get_system_inventory();
    info!("Host inventory compiled — Hostname: {}, OS: {}", inventory.hostname, inventory.os_family);

    // Update config with MAC address if empty
    if cfg.mac_address.is_empty() {
        cfg.mac_address = inventory.mac_address.clone();
        if let Err(e) = cfg.save_to_file(&config_path) {
            warn!("Could not persist MAC address to config: {}", e);
        }
    }

    // 4. Initialise network client
    let api_client = ApiClient::new(cfg.backend_url.clone());

    // 5. Enrollment & authentication flow
    let enrolled_device_id: String;
    loop {
        // If the enrollment_token has changed since the device was last enrolled,
        // clear the stale device_id so the agent re-enrolls with the new token.
        if cfg.device_id.is_some() {
            let last_token = cfg.enrolled_with_token.as_deref().unwrap_or("");
            if !cfg.enrollment_token.is_empty() && last_token != cfg.enrollment_token {
                info!("Enrollment token has changed — clearing cached device_id to force re-enrollment.");
                cfg.device_id = None;
                cfg.enrolled_with_token = None;
                if let Err(e) = cfg.save_to_file(&config_path) {
                    warn!("Could not persist config after token change: {}", e);
                }
            }
        }

        let device_id = match cfg.device_id {
            Some(ref id) => id.clone(),
            None => {
                if cfg.enrollment_token.is_empty() {
                    info!("No enrollment token — requesting automatic default-organisation enrollment...");
                } else {
                    info!("Device not enrolled — enrolling with provided token...");
                }

                match api_client.register_device(&inventory, &cfg.enrollment_token).await {
                    Ok(id) => {
                        info!("Enrollment successful! Device ID: {}", id);
                        cfg.device_id = Some(id.clone());
                        cfg.enrolled_with_token = Some(cfg.enrollment_token.clone());
                        if let Err(e) = cfg.save_to_file(&config_path) {
                            warn!("Could not persist device ID to config: {}", e);
                        }
                        id
                    }
                    Err(RegisterError::LimitReached(msg)) => {
                        error!("Enrollment rejected (device limit reached): {}. Removing startup registration and exiting.", msg);
                        let _ = remove_startup_registration();
                        #[cfg(target_os = "windows")]
                        show_message_box(
                            "SAMPAT Agent - Device Limit Reached",
                            &format!("{}\n\nThe agent cannot be enrolled on this device and will now stop.", msg),
                            true,
                        );
                        std::process::exit(core::service::EXIT_CODE_LIMIT_REACHED as i32);
                    }
                    Err(RegisterError::Other(e)) => {
                        error!("Enrollment failed: {}. Retrying in 10s...", e);
                        sleep(Duration::from_secs(10)).await;
                        continue;
                    }
                }
            }
        };

        // Authenticate agent session
        info!("Authenticating agent session (Device ID: {})...", device_id);
        match api_client.authenticate_agent(&device_id, &cfg.mac_address).await {
            Ok(_) => {
                info!("Agent authenticated successfully.");
                enrolled_device_id = device_id;
                break;
            }
            Err(AuthError::NotFound(msg)) => {
                warn!("Device not found on server (404: {}). Clearing stale device_id and re-enrolling...", msg);
                cfg.device_id = None;
                cfg.enrolled_with_token = None;
                if let Err(e) = cfg.save_to_file(&config_path) {
                    warn!("Could not persist config after clearing device_id: {}", e);
                }
            }
            Err(AuthError::Unauthorized(msg)) => {
                warn!("Hardware address mismatch (401: {}). Clearing stale device_id and re-enrolling...", msg);
                cfg.device_id = None;
                cfg.enrolled_with_token = None;
                if let Err(e) = cfg.save_to_file(&config_path) {
                    warn!("Could not persist config after clearing device_id: {}", e);
                }
            }
            Err(AuthError::Pending(msg)) => {
                info!("Device enrollment is pending admin approval (403: {}). Retrying in 15s...", msg);
                sleep(Duration::from_secs(15)).await;
            }
            Err(AuthError::Blocked(msg)) => {
                warn!("Device is blocked by administrator (403: {}). Retrying in 30s...", msg);
                sleep(Duration::from_secs(30)).await;
            }
            Err(AuthError::Other(msg)) => {
                error!("Authentication failed: {}. Retrying in 15s...", msg);
                sleep(Duration::from_secs(15)).await;
            }
        }
    }

    // Upload full inventory after authentication
    info!("Uploading full system inventory to backend...");
    match api_client.send_full_inventory(&inventory).await {
        Ok(_)  => info!("Full inventory uploaded successfully."),
        Err(e) => warn!("Inventory upload skipped (non-fatal): {}", e),
    }

    // Fetch monitoring policy
    let mut screenshot_enabled = cfg.capture_screenshots;
    let mut screenshot_interval = cfg.screenshot_interval_seconds;
    let mut idle_threshold = cfg.idle_threshold_seconds;
    let mut track_input = cfg.track_input_activity;
    let mut tracked_apps = cfg.keyboard_tracked_apps.clone();
    let mut track_mouse = cfg.track_mouse_movement;
    let mut detect_jiggler = cfg.detect_mouse_jiggler;

    match api_client.fetch_policy().await {
        Ok(policy) => {
            info!("Fetched monitoring policy from backend.");
            screenshot_enabled = policy["capture_screenshots"].as_bool().unwrap_or(screenshot_enabled);
            screenshot_interval = policy["screenshot_interval_minutes"].as_u64().unwrap_or(10) * 60;
            idle_threshold = policy["idle_threshold_seconds"].as_u64().unwrap_or(idle_threshold);
            track_input = policy["track_input_activity"].as_bool().unwrap_or(track_input);
            if let Some(arr) = policy["keyboard_tracked_apps"].as_array() {
                tracked_apps = arr.iter().filter_map(|v| v.as_str().map(|s| s.to_string())).collect();
            }
            track_mouse = policy["track_mouse_movement"].as_bool().unwrap_or(track_mouse);
            detect_jiggler = policy["detect_mouse_jiggler"].as_bool().unwrap_or(detect_jiggler);
        }
        Err(e) => warn!("Could not fetch policy (using defaults): {}", e),
    }

    let live_capture_screenshots = Arc::new(AtomicBool::new(screenshot_enabled));
    let live_screenshot_interval = Arc::new(AtomicU64::new(screenshot_interval));
    let live_idle_threshold = Arc::new(AtomicU64::new(idle_threshold));
    let live_track_input_activity = Arc::new(AtomicBool::new(track_input));
    let live_keyboard_tracked_apps = Arc::new(std::sync::RwLock::new(tracked_apps));
    let live_track_mouse_movement = Arc::new(AtomicBool::new(track_mouse));
    let live_detect_mouse_jiggler = Arc::new(AtomicBool::new(detect_jiggler));

    // 6. Launch background tasks

    // A. Dynamic Policy Refresher (every 60 s) — checks if admin edited policy or changed policy assignment
    let api_client_policy = api_client.clone();
    let cap_ref = live_capture_screenshots.clone();
    let int_ref = live_screenshot_interval.clone();
    let idle_ref = live_idle_threshold.clone();
    let input_ref = live_track_input_activity.clone();
    let apps_ref = live_keyboard_tracked_apps.clone();
    let mouse_ref = live_track_mouse_movement.clone();
    let jiggler_ref = live_detect_mouse_jiggler.clone();
    tokio::spawn(async move {
        loop {
            sleep(Duration::from_secs(60)).await;
            match api_client_policy.fetch_policy().await {
                Ok(policy) => {
                    let new_cap = policy["capture_screenshots"].as_bool().unwrap_or(true);
                    let new_int = policy["screenshot_interval_minutes"].as_u64().unwrap_or(10) * 60;
                    let new_idle = policy["idle_threshold_seconds"].as_u64().unwrap_or(300);

                    let old_cap = cap_ref.swap(new_cap, Ordering::Relaxed);
                    let old_int = int_ref.swap(new_int, Ordering::Relaxed);
                    let old_idle = idle_ref.swap(new_idle, Ordering::Relaxed);

                    if let Some(new_input) = policy["track_input_activity"].as_bool() {
                        input_ref.store(new_input, Ordering::Relaxed);
                    }
                    if let Some(arr) = policy["keyboard_tracked_apps"].as_array() {
                        let new_apps: Vec<String> = arr.iter().filter_map(|v| v.as_str().map(|s| s.to_string())).collect();
                        if let Ok(mut guard) = apps_ref.write() {
                            *guard = new_apps;
                        }
                    }
                    if let Some(new_mouse) = policy["track_mouse_movement"].as_bool() {
                        mouse_ref.store(new_mouse, Ordering::Relaxed);
                    }
                    if let Some(new_jiggler) = policy["detect_mouse_jiggler"].as_bool() {
                        jiggler_ref.store(new_jiggler, Ordering::Relaxed);
                    }

                    if old_cap != new_cap || old_int != new_int || old_idle != new_idle {
                        info!("Policy updated dynamically from backend: screenshots={}, interval={}s, idle={}s", new_cap, new_int, new_idle);
                    }
                }
                Err(e) => {
                    warn!("Policy refresh check failed: {}", e);
                }
            }
        }
    });

    // B. Browser WebSocket bridge
    let cache_ws = cache.clone();
    let ws_port = cfg.ws_bridge_port;
    tokio::spawn(async move {
        start_browser_ws_bridge(ws_port, cache_ws).await;
    });
    info!("Browser WebSocket bridge started on port {}", ws_port);

    // C. SQLite sync worker
    let cache_sync = cache.clone();
    let api_client_sync = api_client.clone();
    let sync_interval = cfg.update_interval_seconds;
    tokio::spawn(async move {
        start_sync_worker(api_client_sync, cache_sync, sync_interval).await;
    });
    info!("Sync worker started (interval: {}s)", sync_interval);

    // D. Heartbeat transmitter (every 60 s) — sends CPU, RAM, disk, user, IP
    let api_client_hb = api_client.clone();
    let inventory_hb = inventory.clone();
    tokio::spawn(async move {
        let mut sys = sysinfo::System::new_all();
        loop {
            sys.refresh_all();
            let cpu = sys.global_cpu_info().cpu_usage();
            let total_ram = sys.total_memory() as f32;
            let used_ram  = sys.used_memory()  as f32;
            let ram = if total_ram > 0.0 { (used_ram / total_ram) * 100.0 } else { 0.0 };

            // Calculate total disk usage across all drives
            let disks = sysinfo::Disks::new_with_refreshed_list();
            let (total_disk, avail_disk) = disks.iter().fold((0u64, 0u64), |(t, a), d| {
                (t + d.total_space(), a + d.available_space())
            });
            let disk_pct = if total_disk > 0 {
                ((total_disk - avail_disk) as f32 / total_disk as f32) * 100.0
            } else { 0.0 };

            const MIN_FREE_DISK_BYTES: u64 = 100 * 1024 * 1024; // 100 MB
            if total_disk > 0 && avail_disk < MIN_FREE_DISK_BYTES {
                let free_mb = avail_disk / (1024 * 1024);
                let details = format!(
                    "Client storage full: {} MB free ({:.1}% used). Agent service stopped.",
                    free_mb, disk_pct
                );
                error!("{}", details);
                let _ = api_client_hb
                    .send_heartbeat_with_stop(
                        cpu,
                        ram,
                        disk_pct,
                        &inventory_hb.active_user,
                        &inventory_hb.local_ip,
                        Some("DISK_FULL"),
                        Some(&details),
                    )
                    .await;
                std::process::exit(1);
            }

            if let Err(e) = api_client_hb
                .send_heartbeat(cpu, ram, disk_pct, &inventory_hb.active_user, &inventory_hb.local_ip)
                .await
            {
                error!("Heartbeat failed: {}", e);
            }

            sleep(Duration::from_secs(60)).await;
        }
    });

    // E. Outbound Live Stream WebSocket Client
    let api_client_live = api_client.clone();
    let device_id_live = enrolled_device_id.clone();
    tokio::spawn(async move {
        start_live_stream_worker(device_id_live, api_client_live).await;
    });
    info!("Outbound live screen streaming worker started.");

    // E2. File Activity & Clipboard Monitor
    start_file_monitor(cache.clone());

    // F. Main event loop (blocking)
    info!("Entering main event loop...");
    start_event_loop(
        api_client,
        cache,
        live_idle_threshold,
        live_capture_screenshots,
        live_screenshot_interval,
        live_track_input_activity,
        live_keyboard_tracked_apps,
        live_track_mouse_movement,
        live_detect_mouse_jiggler,
        cfg.update_interval_seconds,
    ).await;

    Ok(())
}

// ─── Windows startup registry helpers ────────────────────────────────────────

#[cfg(target_os = "windows")]
fn show_message_box(title: &str, msg: &str, is_error: bool) {
    use winapi::um::winuser::{MessageBoxW, MB_ICONERROR, MB_ICONINFORMATION, MB_OK};
    use std::os::windows::ffi::OsStrExt;
    let title_w: Vec<u16> = std::ffi::OsStr::new(title)
        .encode_wide().chain(std::iter::once(0)).collect();
    let msg_w: Vec<u16> = std::ffi::OsStr::new(msg)
        .encode_wide().chain(std::iter::once(0)).collect();
    let flag = if is_error { MB_ICONERROR } else { MB_ICONINFORMATION };
    unsafe {
        MessageBoxW(std::ptr::null_mut(), msg_w.as_ptr(), title_w.as_ptr(), MB_OK | flag);
    }
}

#[cfg(target_os = "windows")]
fn ensure_agent_installation() -> Result<bool, Box<dyn Error>> {
    let install_dir = get_agent_install_dir();
    let data_dir = get_agent_dir();
    let current_exe = std::env::current_exe()?;
    let target_exe = install_dir.join("emp-agent.exe");

    let canonical_current = current_exe.canonicalize().unwrap_or(current_exe.clone());
    let canonical_target = target_exe.canonicalize().unwrap_or(target_exe.clone());

    // If running from anywhere other than C:\Program Files\EMPAgent\emp-agent.exe,
    // this is an installer run!
    if canonical_current != canonical_target {
        // 1. Try creating the install directory to test admin access.
        // If access denied, relaunch elevated with PowerShell RunAs verb.
        if let Err(e) = fs::create_dir_all(&install_dir) {
            if e.kind() == std::io::ErrorKind::PermissionDenied {
                info!("Requesting administrator elevation for installation...");
                let clean_path = current_exe.to_string_lossy().trim_start_matches(r"\\?\").to_string();
                let p_arg = format!("Start-Process -FilePath \"{}\" -Verb RunAs", clean_path.replace("\"", "`\""));
                let status = std::process::Command::new("powershell")
                    .creation_flags(CREATE_NO_WINDOW)
                    .args(&[
                        "-NoProfile",
                        "-WindowStyle", "Hidden",
                        "-Command",
                        &p_arg,
                    ])
                    .status()?;
                if !status.success() {
                    let msg = "Installation aborted: Administrator privileges are required.\n\nApp not installed.";
                    show_message_box("SAMPAT Agent - Installation Error", msg, true);
                    return Err(msg.into());
                }
                return Ok(true); // Terminate non-elevated process
            } else {
                let msg = format!("Installation failed: Could not create directory {}\nError: {}\n\nApp not installed.", install_dir.display(), e);
                show_message_box("SAMPAT Agent - Installation Error", &msg, true);
                return Err(msg.into());
            }
        }

        // 2. Stop existing Windows service (if upgrading) and terminate running agent instances
        let _ = std::process::Command::new("sc")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&["stop", core::service::SERVICE_NAME])
            .status();
        std::thread::sleep(std::time::Duration::from_millis(1200));

        let my_pid = std::process::id();
        let kill_cmd = format!(
            "Get-Process -Name 'emp-agent' -ErrorAction SilentlyContinue | Where-Object {{ $_.Id -ne {} }} | Stop-Process -Force",
            my_pid
        );
        let _ = std::process::Command::new("powershell")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&["-NoProfile", "-WindowStyle", "Hidden", "-Command", &kill_cmd])
            .status();
        std::thread::sleep(std::time::Duration::from_millis(800));

        // 3. Ensure target directories exist
        if let Err(e) = fs::create_dir_all(&install_dir) {
            let msg = format!("Installation failed: Could not create {}\nError: {}\n\nApp not installed.", install_dir.display(), e);
            show_message_box("SAMPAT Agent - Installation Error", &msg, true);
            return Err(msg.into());
        }

        if let Err(e) = fs::create_dir_all(&data_dir) {
            let msg = format!("Installation failed: Could not create {}\nError: {}\n\nApp not installed.", data_dir.display(), e);
            show_message_box("SAMPAT Agent - Installation Error", &msg, true);
            return Err(msg.into());
        }

        // 4. Copy agent executable into C:\Program Files\EMPAgent\emp-agent.exe
        info!("Copying agent executable to {}", target_exe.display());
        if let Err(e) = fs::copy(&current_exe, &target_exe) {
            let msg = format!("Installation failed: Could not copy emp-agent.exe to {}\nError: {}\n\nApp not installed.", target_exe.display(), e);
            show_message_box("SAMPAT Agent - Installation Error", &msg, true);
            return Err(msg.into());
        }

        // 5. Setup configuration inside C:\ProgramData\EMPAgent\config.json
        // Configuration is self-contained directly inside the executable.
        // We write it directly to the target path without attempting to copy local files, preventing any file lock conflicts.
        let target_config = data_dir.join("config.json");
        let mut final_cfg = Config::get_embedded_config();

        // If an external config.json exists beside the installer executable, load it as optional override
        if let Some(parent) = current_exe.parent() {
            let src_config = parent.join("config.json");
            if src_config.exists() && src_config != target_config {
                if let Ok(file_content) = fs::read_to_string(&src_config) {
                    if let Ok(parsed) = serde_json::from_str::<Config>(&file_content) {
                        final_cfg = parsed;
                    }
                }
            }
        }

        if let Err(e) = final_cfg.save_to_file(&target_config) {
            warn!("Could not write initial config to {}: {}", target_config.display(), e);
        }

        // 6. Copy emp-uninstall.exe to install_dir if present in installer folder
        if let Some(parent) = current_exe.parent() {
            let src_uninstall = parent.join("emp-uninstall.exe");
            if src_uninstall.exists() {
                let target_uninstall = install_dir.join("emp-uninstall.exe");
                let _ = fs::copy(&src_uninstall, &target_uninstall);
            }
        }

        // 7. Grant Modify permissions on %ProgramData%\EMPAgent to the local Users group (*S-1-5-32-545)
        let _ = std::process::Command::new("icacls")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&[
                &format!("\"{}\"", data_dir.to_string_lossy()),
                "/grant",
                "*S-1-5-32-545:(OI)(CI)M",
                "/T",
            ])
            .status();

        // 8. Remove any legacy HKLM/HKCU Run keys so the agent does NOT appear in Task Manager -> Startup apps
        let _ = remove_startup_registration();

        // 9. Install, harden, and start the protected Windows Service (LocalSystem watchdog)
        if let Err(e) = install_and_start_service(&target_exe) {
            let msg = format!("Installation failed: Could not start protected monitoring service.\nError: {}\n\nApp not installed.", e);
            show_message_box("SAMPAT Agent - Installation Error", &msg, true);
            return Err(msg.into());
        }

        // 10. Show success confirmation dialog
        let msg = "SAMPAT Monitoring Agent was successfully installed and started as a protected background service!\n\nThe endpoint will appear on the management console under Pending devices.";
        show_message_box("SAMPAT Agent - Installation Successful", msg, false);
            
        return Ok(true);
    }
    
    // Running as the installed worker from C:\Program Files\EMPAgent\emp-agent.exe:
    // Ensure agent data directory exists and continue
    let _ = fs::create_dir_all(&data_dir);
    Ok(false)
}

#[cfg(not(target_os = "windows"))]
fn ensure_agent_installation() -> Result<bool, Box<dyn Error>> { Ok(false) }

#[cfg(target_os = "windows")]
fn install_and_start_service(target_exe: &Path) -> Result<(), Box<dyn Error>> {
    let service_name = core::service::SERVICE_NAME;
    let bin_path = format!("\"{}\" --service", target_exe.to_string_lossy());

    // Delete previous service definition cleanly if reinstalling/upgrading
    let _ = std::process::Command::new("sc")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&["delete", service_name])
        .status();
    std::thread::sleep(std::time::Duration::from_millis(500));

    let create_out = std::process::Command::new("sc")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "create",
            service_name,
            "binPath=",
            &bin_path,
            "start=",
            "auto",
            "DisplayName=",
            core::service::SERVICE_DISPLAY_NAME,
        ])
        .output()?;
    if !create_out.status.success() {
        let stderr = String::from_utf8_lossy(&create_out.stderr);
        let stdout = String::from_utf8_lossy(&create_out.stdout);
        return Err(format!("sc create failed: {} {}", stdout.trim(), stderr.trim()).into());
    }

    let _ = std::process::Command::new("sc")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "description",
            service_name,
            "Continuously monitors endpoint activity and screen telemetry.",
        ])
        .status();

    // Auto-restart within 1 second if the service ever terminates abnormally
    let _ = std::process::Command::new("sc")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "failure",
            service_name,
            "reset=",
            "60",
            "actions=",
            "restart/1000/restart/1000/restart/1000",
        ])
        .status();

    // Lock down service ACL: SYSTEM & Administrators retain full control; Interactive/Service Users
    // can only query status (no Stop, Pause, Delete, or Reconfigure rights).
    let _ = std::process::Command::new("sc")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "sdset",
            service_name,
            "D:(A;;CCLCSWRPWPDTLOCRRC;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCLCSWLOCRRC;;;IU)(A;;CCLCSWLOCRRC;;;SU)",
        ])
        .status();

    let start_out = std::process::Command::new("sc")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&["start", service_name])
        .output()?;
    if !start_out.status.success() {
        let stderr = String::from_utf8_lossy(&start_out.stderr);
        let stdout = String::from_utf8_lossy(&start_out.stdout);
        return Err(format!("sc start failed: {} {}", stdout.trim(), stderr.trim()).into());
    }

    Ok(())
}

#[cfg(target_os = "windows")]
fn ensure_startup_registration() -> Result<(), Box<dyn Error>> {
    let exe_path = get_agent_install_dir().join("emp-agent.exe");
    let exe_str  = exe_path.to_str().ok_or("Invalid exe path")?;

    let status = std::process::Command::new("reg")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "add",
            "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run",
            "/v", "EMPAgent",
            "/t", "REG_SZ",
            "/d", &format!("\"{}\"", exe_str),
            "/f",
        ])
        .status()?;

    if status.success() {
        // Can't use log here — logger may not be initialised yet
    }
    Ok(())
}

#[cfg(not(target_os = "windows"))]
fn ensure_startup_registration() -> Result<(), Box<dyn Error>> { Ok(()) }

#[cfg(target_os = "windows")]
fn remove_hkcu_run_entry() -> Result<(), Box<dyn Error>> {
    let _ = std::process::Command::new("reg")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "delete",
            "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Run",
            "/v", "EMPAgent",
            "/f",
        ])
        .status();
    Ok(())
}

#[cfg(not(target_os = "windows"))]
fn remove_hkcu_run_entry() -> Result<(), Box<dyn Error>> { Ok(()) }

#[cfg(target_os = "windows")]
fn remove_startup_registration() -> Result<(), Box<dyn Error>> {
    let _ = remove_hkcu_run_entry();
    let _ = std::process::Command::new("reg")
        .creation_flags(CREATE_NO_WINDOW)
        .args(&[
            "delete",
            "HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run",
            "/v", "EMPAgent",
            "/f",
        ])
        .status();
    Ok(())
}

#[cfg(not(target_os = "windows"))]
fn remove_startup_registration() -> Result<(), Box<dyn Error>> { Ok(()) }
