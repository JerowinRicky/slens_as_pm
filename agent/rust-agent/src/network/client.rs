use reqwest::{Client, multipart::Form};
use std::error::Error;
use std::sync::{Arc, Mutex};
use serde_json::Value;

use crate::core::inventory::SystemInventory;

#[derive(Debug)]
pub enum AuthError {
    NotFound(String),     // 404: Device not registered on server -> needs re-enrollment
    Unauthorized(String), // 401: Hardware mismatch -> needs re-enrollment
    Pending(String),      // 403: Device is pending approval -> wait & retry auth
    Blocked(String),      // 403: Device is blocked -> wait & retry auth
    Other(String),        // network or server error -> retry auth
}

impl std::fmt::Display for AuthError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            AuthError::NotFound(s) => write!(f, "Device not registered (404): {}", s),
            AuthError::Unauthorized(s) => write!(f, "Unauthorized (401): {}", s),
            AuthError::Pending(s) => write!(f, "Pending approval (403): {}", s),
            AuthError::Blocked(s) => write!(f, "Blocked (403): {}", s),
            AuthError::Other(s) => write!(f, "Auth error: {}", s),
        }
    }
}

impl Error for AuthError {}

#[derive(Debug)]
pub enum RegisterError {
    LimitReached(String), // 403: Device or build installation quota exceeded
    Other(String),        // Network or transient error -> retry
}

impl std::fmt::Display for RegisterError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            RegisterError::LimitReached(s) => write!(f, "Device limit reached (403): {}", s),
            RegisterError::Other(s) => write!(f, "Registration error: {}", s),
        }
    }
}

impl Error for RegisterError {}

#[derive(Clone)]
pub struct ApiClient {
    client: Client,
    backend_url: String,
    token: Arc<Mutex<Option<String>>>,
}

impl ApiClient {
    pub fn new(backend_url: String) -> Self {
        Self {
            client: Client::new(),
            backend_url,
            token: Arc::new(Mutex::new(None)),
        }
    }

    pub fn set_token(&self, new_token: String) {
        let mut token = self.token.lock().unwrap();
        *token = Some(new_token);
    }

    pub fn has_token(&self) -> bool {
        self.token.lock().unwrap().is_some()
    }

    pub fn get_token(&self) -> Option<String> {
        self.token.lock().unwrap().clone()
    }

    pub fn get_backend_url(&self) -> String {
        self.backend_url.clone()
    }

    async fn get_auth_headers(&self) -> Option<String> {
        let token = self.token.lock().unwrap();
        token.as_ref().map(|t| format!("Bearer {}", t))
    }

    pub async fn register_device(&self, inv: &SystemInventory, enroll_token: &str) -> Result<String, RegisterError> {
        let url = format!("{}/api/v1/devices/register", self.backend_url);

        let payload = serde_json::json!({
            "hostname":        inv.hostname,
            "os_family":       inv.os_family,
            "os_version":      inv.os_version,
            "os_build":        inv.os_build,
            "cpu_model":       inv.cpu_model,
            "cpu_count":       inv.cpu_count,
            "ram_bytes":       inv.ram_bytes,
            "mac_address":     inv.mac_address,
            "agent_version":   inv.agent_version,
            "active_user":     inv.active_user,
            "domain":          inv.domain,
            "local_ip":        inv.local_ip,
            "timezone":        inv.timezone,
            "architecture":    inv.architecture,
            "screen_resolution": inv.screen_resolution,
            "enrollment_token": enroll_token
        });

        let resp = self.client.post(&url)
            .json(&payload)
            .send()
            .await
            .map_err(|e| RegisterError::Other(e.to_string()))?;

        let status = resp.status();
        if status.is_success() {
            let json: Value = resp.json().await.map_err(|e| RegisterError::Other(e.to_string()))?;
            let device_id = json["id"].as_str().ok_or_else(|| RegisterError::Other("No device ID returned".to_string()))?;
            Ok(device_id.to_string())
        } else {
            let err_text = resp.text().await.unwrap_or_default();
            if status == reqwest::StatusCode::FORBIDDEN {
                let detail = serde_json::from_str::<Value>(&err_text)
                    .ok()
                    .and_then(|v| v.get("detail").and_then(|d| d.as_str()).map(|s| s.to_string()))
                    .unwrap_or_else(|| err_text.clone());
                return Err(RegisterError::LimitReached(detail));
            }
            Err(RegisterError::Other(format!("HTTP {}: {}", status, err_text)))
        }
    }

    pub async fn authenticate_agent(&self, device_id: &str, mac_address: &str) -> Result<String, AuthError> {
        let url = format!("{}/api/v1/devices/token", self.backend_url);
        
        let payload = serde_json::json!({
            "device_id": device_id,
            "mac_address": mac_address
        });

        let resp = match self.client.post(&url).json(&payload).send().await {
            Ok(r) => r,
            Err(e) => return Err(AuthError::Other(e.to_string())),
        };

        let status = resp.status();
        if status.is_success() {
            let json: Value = match resp.json().await {
                Ok(j) => j,
                Err(e) => return Err(AuthError::Other(e.to_string())),
            };
            let access_token = match json["access_token"].as_str() {
                Some(t) => t.to_string(),
                None => return Err(AuthError::Other("No access token returned".to_string())),
            };
            self.set_token(access_token.clone());
            Ok(access_token)
        } else {
            let err_text = resp.text().await.unwrap_or_default();
            match status.as_u16() {
                404 => Err(AuthError::NotFound(err_text)),
                401 => Err(AuthError::Unauthorized(err_text)),
                403 => {
                    if err_text.to_lowercase().contains("blocked") {
                        Err(AuthError::Blocked(err_text))
                    } else {
                        Err(AuthError::Pending(err_text))
                    }
                }
                _ => Err(AuthError::Other(format!("HTTP {}: {}", status, err_text))),
            }
        }
    }

    pub async fn fetch_policy(&self) -> Result<Value, Box<dyn Error>> {
        let url = format!("{}/api/v1/policies/device-config", self.backend_url);
        let header_val = self.get_auth_headers().await.ok_or("Not authenticated")?;

        let resp = self.client.get(&url)
            .header("Authorization", header_val)
            .send()
            .await?;

        if resp.status().is_success() {
            let policy: Value = resp.json().await?;
            Ok(policy)
        } else {
            Err(format!("Policy fetch failed: {}", resp.status()).into())
        }
    }

    /// Send the full system inventory as a device update to the backend.
    pub async fn send_full_inventory(&self, inv: &SystemInventory) -> Result<(), Box<dyn Error>> {
        let url = format!("{}/api/v1/devices/inventory", self.backend_url);
        let header_val = self.get_auth_headers().await.ok_or("Not authenticated")?;

        let disks_json: Vec<serde_json::Value> = inv.disks.iter().map(|d| serde_json::json!({
            "name": d.name,
            "total_bytes": d.total_bytes,
            "available_bytes": d.available_bytes,
            "file_system": d.file_system,
        })).collect();

        let nets_json: Vec<serde_json::Value> = inv.network_interfaces.iter().map(|n| serde_json::json!({
            "name": n.name,
            "ip_address": n.ip_address,
            "mac_address": n.mac_address,
        })).collect();

        let payload = serde_json::json!({
            "hostname":           inv.hostname,
            "os_family":          inv.os_family,
            "os_version":         inv.os_version,
            "os_build":           inv.os_build,
            "cpu_model":          inv.cpu_model,
            "cpu_count":          inv.cpu_count,
            "ram_bytes":          inv.ram_bytes,
            "mac_address":        inv.mac_address,
            "agent_version":      inv.agent_version,
            "active_user":        inv.active_user,
            "domain":             inv.domain,
            "local_ip":           inv.local_ip,
            "timezone":           inv.timezone,
            "architecture":       inv.architecture,
            "screen_resolution":  inv.screen_resolution,
            "uptime_seconds":     inv.uptime_seconds,
            "disks":              disks_json,
            "network_interfaces": nets_json,
            "installed_apps":     inv.installed_apps,
        });

        let resp = self.client.post(&url)
            .header("Authorization", &header_val)
            .json(&payload)
            .send()
            .await?;

        if resp.status().is_success() {
            Ok(())
        } else {
            Err(format!("Inventory upload failed: {}", resp.status()).into())
        }
    }

    pub async fn send_heartbeat(
        &self,
        cpu: f32,
        ram: f32,
        disk: f32,
        user: &str,
        ip: &str
    ) -> Result<(), Box<dyn Error>> {
        self.send_heartbeat_with_stop(cpu, ram, disk, user, ip, None, None).await
    }

    pub async fn send_heartbeat_with_stop(
        &self,
        cpu: f32,
        ram: f32,
        disk: f32,
        user: &str,
        ip: &str,
        stop_reason: Option<&str>,
        stop_details: Option<&str>
    ) -> Result<(), Box<dyn Error>> {
        let url = format!("{}/api/v1/tracking/heartbeat", self.backend_url);
        let header_val = self.get_auth_headers().await.ok_or("Not authenticated")?;

        let mut payload = serde_json::json!({
            "cpu_usage": cpu,
            "ram_usage": ram,
            "disk_usage": disk,
            "active_user": user,
            "network_ip": ip
        });
        if let Some(reason) = stop_reason {
            payload["stop_reason"] = serde_json::json!(reason);
        }
        if let Some(details) = stop_details {
            payload["stop_details"] = serde_json::json!(details);
        }

        let resp = self.client.post(&url)
            .header("Authorization", &header_val)
            .json(&payload)
            .send()
            .await?;

        if resp.status().is_success() {
            Ok(())
        } else {
            Err(format!("Heartbeat failed: {}", resp.status()).into())
        }
    }

    pub async fn upload_logs(&self, log_type: &str, batch_logs: Vec<Value>) -> Result<(), Box<dyn Error>> {
        let endpoint = match log_type {
            "app" => "app-logs",
            "browser" => "browser-logs",
            "idle" => "idle-logs",
            "input" => "input-logs",
            "file" => "file-logs",
            _ => return Err("Invalid log type".into()),
        };

        let url = format!("{}/api/v1/tracking/{}", self.backend_url, endpoint);
        let header_val = self.get_auth_headers().await.ok_or("Not authenticated")?;
        
        let payload = serde_json::json!({
            "logs": batch_logs
        });

        let resp = self.client.post(&url)
            .header("Authorization", &header_val)
            .json(&payload)
            .send()
            .await?;

        if resp.status().is_success() {
            Ok(())
        } else {
            Err(format!("Upload logs ({}) failed: {}", log_type, resp.status()).into())
        }
    }

    pub async fn upload_screenshot(
        &self,
        jpeg_bytes: Vec<u8>,
        user_identity: &str,
        trigger_type: &str,
        blur_level: u32,
        captured_at: &str,
    ) -> Result<(), Box<dyn Error>> {
        let url = format!("{}/api/v1/tracking/screenshot", self.backend_url);
        let header_val = self.get_auth_headers().await.ok_or("Not authenticated")?;

        // Construct multipart form
        let part = reqwest::multipart::Part::bytes(jpeg_bytes)
            .file_name("screenshot.jpg")
            .mime_str("image/jpeg")?;

        let form = Form::new()
            .text("user_identity", user_identity.to_string())
            .text("trigger_type", trigger_type.to_string())
            .text("blur_level", blur_level.to_string())
            .text("captured_at", captured_at.to_string())
            .part("file", part);

        let resp = self.client.post(&url)
            .header("Authorization", &header_val)
            .multipart(form)
            .send()
            .await?;

        if resp.status().is_success() {
            Ok(())
        } else {
            Err(format!("Screenshot upload failed: {}", resp.status()).into())
        }
    }

    pub async fn download_binary(&self, url: &str) -> Result<Vec<u8>, Box<dyn Error>> {
        let header_val = self.get_auth_headers().await.ok_or("Not authenticated")?;
        let resp = self.client.get(url)
            .header("Authorization", &header_val)
            .send()
            .await?;

        if resp.status().is_success() {
            let bytes = resp.bytes().await?;
            Ok(bytes.to_vec())
        } else {
            Err(format!("Binary download failed: {}", resp.status()).into())
        }
    }
}
