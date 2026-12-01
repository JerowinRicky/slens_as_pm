use serde::{Serialize, Deserialize};
use std::fs::File;
use std::io::{Read, Write};
use std::path::Path;

fn default_update_interval() -> u64 { 60 }
fn default_idle_threshold() -> u64 { 300 }
fn default_capture_screenshots() -> bool { true }
fn default_screenshot_interval() -> u64 { 600 }
fn default_ws_bridge_port() -> u16 { 5005 }
fn default_false() -> bool { false }

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Config {
    pub backend_url: String,
    pub enrollment_token: String,
    #[serde(default)]
    pub device_id: Option<String>,
    /// Stores the token that was used when device_id was last obtained.
    /// If this differs from enrollment_token, the agent will re-enroll.
    #[serde(default)]
    pub enrolled_with_token: Option<String>,
    #[serde(default)]
    pub mac_address: String,
    #[serde(default = "default_update_interval")]
    pub update_interval_seconds: u64,
    #[serde(default = "default_idle_threshold")]
    pub idle_threshold_seconds: u64,
    #[serde(default = "default_capture_screenshots")]
    pub capture_screenshots: bool,
    #[serde(default = "default_screenshot_interval")]
    pub screenshot_interval_seconds: u64,
    #[serde(default = "default_ws_bridge_port")]
    pub ws_bridge_port: u16,
    #[serde(default = "default_false")]
    pub track_input_activity: bool,
    #[serde(default)]
    pub keyboard_tracked_apps: Vec<String>,
    #[serde(default = "default_false")]
    pub track_mouse_movement: bool,
    #[serde(default = "default_false")]
    pub detect_mouse_jiggler: bool,
}

impl Default for Config {
    fn default() -> Self {
        Self {
            backend_url: "http://192.168.1.108:8000".to_string(),
            enrollment_token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJvcmdfaWQiOiIyYWJiOGVlMC1hYWQ1LTQ4MGYtYTFjYy02ZjA1ZDY3Y2EzYTQiLCJwdXJwb3NlIjoiYWdlbnRfZW5yb2xsbWVudCJ9.PC_tQpZIXXWa7l9fHi2oC9QKZYlTn21Lmxdke775vFo".to_string(),
            device_id: None,
            enrolled_with_token: None,
            mac_address: "".to_string(),
            update_interval_seconds: 60,
            idle_threshold_seconds: 300,
            capture_screenshots: true,
            screenshot_interval_seconds: 600,
            ws_bridge_port: 5005,
            track_input_activity: false,
            keyboard_tracked_apps: Vec::new(),
            track_mouse_movement: false,
            detect_mouse_jiggler: false,
        }
    }
}

const COMPILE_TIME_CONFIG: &str = include_str!("../config.json");

impl Config {
    /// Reads config appended to the end of the running executable (binary overlay).
    pub fn read_overlay_config() -> Option<Self> {
        if let Ok(exe_path) = std::env::current_exe() {
            if let Ok(bytes) = std::fs::read(&exe_path) {
                let start_marker = b"\n---EMBEDDED_CONFIG_START---\n";
                let end_marker = b"\n---EMBEDDED_CONFIG_END---\n";
                if let Some(start_pos) = bytes.windows(start_marker.len()).rposition(|w| w == start_marker) {
                    let json_start = start_pos + start_marker.len();
                    if let Some(end_offset) = bytes[json_start..].windows(end_marker.len()).position(|w| w == end_marker) {
                        let json_bytes = &bytes[json_start..json_start + end_offset];
                        if let Ok(json_str) = std::str::from_utf8(json_bytes) {
                            if let Ok(cfg) = serde_json::from_str::<Config>(json_str.trim()) {
                                return Some(cfg);
                            }
                        }
                    }
                }
            }
        }
        None
    }

    /// Returns the embedded configuration (overlay if present, else compile-time embedded).
    pub fn get_embedded_config() -> Self {
        if let Some(overlay_cfg) = Self::read_overlay_config() {
            return overlay_cfg;
        }
        if let Ok(cfg) = serde_json::from_str::<Config>(COMPILE_TIME_CONFIG) {
            return cfg;
        }
        Config::default()
    }

    pub fn load_from_file<P: AsRef<Path>>(path: P) -> Result<Self, Box<dyn std::error::Error>> {
        if !path.as_ref().exists() {
            let embedded = Self::get_embedded_config();
            let _ = embedded.save_to_file(path);
            return Ok(embedded);
        }

        let mut file = File::open(&path)?;
        let mut content = String::new();
        file.read_to_string(&mut content)?;
        match serde_json::from_str::<Config>(&content) {
            Ok(config) => Ok(config),
            Err(_) => {
                let embedded = Self::get_embedded_config();
                let _ = embedded.save_to_file(path);
                Ok(embedded)
            }
        }
    }

    pub fn save_to_file<P: AsRef<Path>>(&self, path: P) -> Result<(), Box<dyn std::error::Error>> {
        let content = serde_json::to_string_pretty(self)?;
        let mut file = File::create(path)?;
        file.write_all(content.as_bytes())?;
        Ok(())
    }
}
