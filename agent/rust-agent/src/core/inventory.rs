use sysinfo::{System, Disks, Networks};
use serde::{Serialize, Deserialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DiskInfo {
    pub name: String,
    pub total_bytes: u64,
    pub available_bytes: u64,
    pub file_system: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NetworkInterface {
    pub name: String,
    pub ip_address: String,
    pub mac_address: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SystemInventory {
    pub hostname: String,
    pub os_family: String,
    pub os_version: String,
    pub os_build: String,
    pub cpu_model: String,
    pub cpu_count: u32,
    pub ram_bytes: u64,
    pub mac_address: String,
    pub agent_version: String,
    pub active_user: String,
    pub domain: String,
    pub disks: Vec<DiskInfo>,
    pub network_interfaces: Vec<NetworkInterface>,
    pub local_ip: String,
    pub timezone: String,
    pub architecture: String,
    pub installed_apps: Vec<String>,
    pub uptime_seconds: u64,
    pub screen_resolution: String,
}

pub fn get_system_inventory() -> SystemInventory {
    let mut sys = System::new_all();
    sys.refresh_all();

    let hostname = System::host_name().unwrap_or_else(|| "UnknownHost".to_string());

    let os_family = if cfg!(target_os = "windows") {
        "Windows".to_string()
    } else if cfg!(target_os = "macos") {
        "macOS".to_string()
    } else {
        "Linux".to_string()
    };

    let os_version = System::long_os_version().unwrap_or_else(|| {
        System::os_version().unwrap_or_else(|| "Unknown".to_string())
    });

    let os_build = System::kernel_version().unwrap_or_else(|| "Unknown".to_string());

    let cpu_count = sys.cpus().len() as u32;
    let cpu_model = sys.cpus().first()
        .map(|c| c.brand().trim().to_string())
        .unwrap_or_else(|| "Unknown Processor".to_string());

    let ram_bytes = sys.total_memory();
    let uptime_seconds = System::uptime();

    let active_user = if cfg!(target_os = "windows") {
        std::env::var("USERNAME").unwrap_or_else(|_| "UnknownUser".to_string())
    } else {
        std::env::var("USER").unwrap_or_else(|_| "UnknownUser".to_string())
    };

    let domain = get_domain();

    // ── Disks ──
    let disks_info = Disks::new_with_refreshed_list();
    let mut disks: Vec<DiskInfo> = disks_info.iter().map(|d| DiskInfo {
        name: d.name().to_string_lossy().to_string(),
        total_bytes: d.total_space(),
        available_bytes: d.available_space(),
        file_system: d.file_system().to_string_lossy().to_string(),
    }).collect();
    disks.dedup_by_key(|d| d.name.clone());

    // ── Network interfaces ──
    let nets = Networks::new_with_refreshed_list();
    let mut network_interfaces: Vec<NetworkInterface> = nets.iter()
        .filter(|(name, _)| !name.contains("Loopback") && !name.starts_with("lo"))
        .map(|(name, data)| NetworkInterface {
            name: name.clone(),
            ip_address: String::new(),           // filled below
            mac_address: data.mac_address().to_string(),
        })
        .collect();

    // Try to get IP addresses via std (cross-platform)
    let mut local_ip = "127.0.0.1".to_string();
    if let Ok(addrs) = get_local_ips() {
        if let Some(ip) = addrs.first() {
            local_ip = ip.clone();
        }
        // Match IPs to interfaces by index where possible; fallback: set first on first iface
        for (i, iface) in network_interfaces.iter_mut().enumerate() {
            if let Some(ip) = addrs.get(i) {
                iface.ip_address = ip.clone();
            }
        }
    }

    // ── MAC address: prefer physical adapters, skip virtual/VPN/Hyper-V ──
    let mac_address = pick_best_mac(&network_interfaces)
        .unwrap_or_else(|| get_mac_wmi_fallback());

    // ── Architecture ──
    let architecture = if cfg!(target_arch = "x86_64") {
        "x86_64".to_string()
    } else if cfg!(target_arch = "aarch64") {
        "ARM64".to_string()
    } else {
        "Unknown".to_string()
    };

    // ── Timezone ──
    let timezone = get_timezone();

    // ── Screen resolution ──
    let screen_resolution = get_screen_resolution();

    // ── Installed apps (Windows only, top 50) ──
    let installed_apps = get_installed_apps();

    SystemInventory {
        hostname,
        os_family,
        os_version,
        os_build,
        cpu_model,
        cpu_count,
        ram_bytes,
        mac_address,
        agent_version: "1.0.0".to_string(),
        active_user,
        domain,
        disks,
        network_interfaces,
        local_ip,
        timezone,
        architecture,
        installed_apps,
        uptime_seconds,
        screen_resolution,
    }
}

// ─── Platform helpers ─────────────────────────────────────────────────────────

fn get_local_ips() -> Result<Vec<String>, Box<dyn std::error::Error>> {
    let addrs = std::net::UdpSocket::bind("0.0.0.0:0")?;
    addrs.connect("8.8.8.8:80")?;
    let ip = addrs.local_addr()?.ip().to_string();
    Ok(vec![ip])
}

fn get_domain() -> String {
    #[cfg(target_os = "windows")]
    {
        std::process::Command::new("wmic")
            .args(&["computersystem", "get", "Domain"])
            .output()
            .ok()
            .and_then(|o| {
                let s = String::from_utf8_lossy(&o.stdout).to_string();
                s.lines()
                    .filter(|l| !l.trim().is_empty() && !l.trim().eq_ignore_ascii_case("Domain"))
                    .next()
                    .map(|l| l.trim().to_string())
            })
            .unwrap_or_else(|| "WORKGROUP".to_string())
    }
    #[cfg(not(target_os = "windows"))]
    {
        std::process::Command::new("hostname")
            .arg("-d")
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| "localdomain".to_string())
    }
}

fn get_timezone() -> String {
    #[cfg(target_os = "windows")]
    {
        std::process::Command::new("powershell")
            .args(&["-NoProfile", "-Command", "(Get-TimeZone).Id"])
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| "UTC".to_string())
    }
    #[cfg(not(target_os = "windows"))]
    {
        std::fs::read_to_string("/etc/timezone")
            .unwrap_or_else(|_| "UTC".to_string())
            .trim()
            .to_string()
    }
}

fn get_screen_resolution() -> String {
    #[cfg(target_os = "windows")]
    {
        let out = std::process::Command::new("powershell")
            .args(&[
                "-NoProfile", "-Command",
                "[System.Windows.Forms.Screen]::PrimaryScreen.Bounds | Select-Object -ExpandProperty Width; [System.Windows.Forms.Screen]::PrimaryScreen.Bounds | Select-Object -ExpandProperty Height"
            ])
            .output();
        if let Ok(o) = out {
            let s = String::from_utf8_lossy(&o.stdout);
            let nums: Vec<&str> = s.split_whitespace().collect();
            if nums.len() >= 2 {
                return format!("{}x{}", nums[0].trim(), nums[1].trim());
            }
        }
        // Fallback via wmic
        let out2 = std::process::Command::new("wmic")
            .args(&["path", "Win32_VideoController", "get", "CurrentHorizontalResolution,CurrentVerticalResolution"])
            .output();
        if let Ok(o) = out2 {
            let s = String::from_utf8_lossy(&o.stdout).to_string();
            let nums: Vec<u64> = s.split_whitespace()
                .filter_map(|w| w.parse().ok())
                .collect();
            if nums.len() >= 2 {
                return format!("{}x{}", nums[0], nums[1]);
            }
        }
        "Unknown".to_string()
    }
    #[cfg(not(target_os = "windows"))]
    {
        "Unknown".to_string()
    }
}

fn get_installed_apps() -> Vec<String> {
    #[cfg(target_os = "windows")]
    {
        let ps_script = r#"
Get-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*,
                 HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* |
Where-Object { $_.DisplayName -ne $null } |
Select-Object -ExpandProperty DisplayName |
Sort-Object -Unique |
Select-Object -First 100
"#;
        std::process::Command::new("powershell")
            .args(&["-NoProfile", "-NonInteractive", "-Command", ps_script])
            .output()
            .ok()
            .map(|o| {
                String::from_utf8_lossy(&o.stdout)
                    .lines()
                    .map(|l| l.trim().to_string())
                    .filter(|l| !l.is_empty())
                    .collect()
            })
            .unwrap_or_default()
    }
    #[cfg(not(target_os = "windows"))]
    {
        vec![]
    }
}

/// Virtual / software adapter name fragments to exclude when picking a MAC.
const VIRTUAL_ADAPTER_KEYWORDS: &[&str] = &[
    "virtual", "hyper-v", "vethernet", "vmware", "vpn", "tap",
    "loopback", "pseudo", "bluetooth", "isatap", "teredo",
    "6to4", "tunnel", "miniport", "wan miniport",
];

/// Returns true if the adapter name looks like a physical NIC.
fn is_physical_adapter(name: &str) -> bool {
    let lower = name.to_lowercase();
    !VIRTUAL_ADAPTER_KEYWORDS.iter().any(|kw| lower.contains(kw))
}

/// Pick the best MAC from the collected interfaces:
///   1. Physical adapter with a non-zero MAC  
///   2. Any adapter with a non-zero MAC  
fn pick_best_mac(interfaces: &[NetworkInterface]) -> Option<String> {
    let is_valid = |m: &str| m != "00:00:00:00:00:00";

    // First pass: physical adapters only
    if let Some(mac) = interfaces.iter()
        .filter(|n| is_physical_adapter(&n.name) && is_valid(&n.mac_address))
        .map(|n| n.mac_address.clone())
        .next()
    {
        return Some(mac);
    }

    // Second pass: any adapter with a real MAC
    interfaces.iter()
        .filter(|n| is_valid(&n.mac_address))
        .map(|n| n.mac_address.clone())
        .next()
}

fn get_mac_wmi_fallback() -> String {
    #[cfg(target_os = "windows")]
    {
        // `getmac /fo csv /nh /v` includes transport name — skip disconnected entries
        std::process::Command::new("getmac")
            .args(&["/fo", "csv", "/nh", "/v"])
            .output()
            .ok()
            .and_then(|o| {
                let s = String::from_utf8_lossy(&o.stdout).to_string();
                s.lines()
                    .filter(|l| !l.is_empty())
                    .filter_map(|l| {
                        // CSV columns: Connection Name, Network Adapter, Physical Address, Transport Name
                        let cols: Vec<&str> = l.splitn(5, ',').collect();
                        if cols.len() < 3 { return None; }
                        let mac = cols[2].trim().trim_matches('"');
                        let transport = cols.get(3).unwrap_or(&"").to_lowercase();
                        // Skip N/A or disconnected entries
                        if mac == "N/A" || transport.contains("disconnected") {
                            return None;
                        }
                        // Skip virtual adapters by connection name
                        let conn_name = cols[0].trim_matches('"').to_lowercase();
                        if !is_physical_adapter(&conn_name) { return None; }
                        Some(mac.replace('-', ":").to_string())
                    })
                    .next()
            })
            .unwrap_or_else(|| "00:00:00:00:00:00".to_string())
    }
    #[cfg(not(target_os = "windows"))]
    {
        "00:00:00:00:00:00".to_string()
    }
}
