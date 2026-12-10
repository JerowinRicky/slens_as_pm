/// Built-in browser URL & domain extractor using Windows UI Automation.
/// Reads the address bar of Chrome, Edge, Brave, Firefox, Opera, and Vivaldi
/// directly from the foreground window without requiring a browser extension.

pub fn detect_browser_name(process_name: &str) -> Option<&'static str> {
    match process_name.to_lowercase().as_str() {
        "chrome.exe" => Some("Chrome"),
        "msedge.exe" => Some("Edge"),
        "brave.exe" => Some("Brave"),
        "firefox.exe" => Some("Firefox"),
        "opera.exe" => Some("Opera"),
        "vivaldi.exe" => Some("Vivaldi"),
        _ => None,
    }
}

fn normalize_url_and_domain(raw: &str) -> Option<(String, String)> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.contains(' ') || trimmed.len() > 2048 {
        return None;
    }

    let lower = trimmed.to_lowercase();
    if lower.starts_with("chrome://")
        || lower.starts_with("edge://")
        || lower.starts_with("about:")
        || lower.starts_with("chrome-extension://")
        || lower.starts_with("extension://")
        || lower.starts_with("file://")
    {
        return None;
    }

    let full_url = if lower.starts_with("http://") || lower.starts_with("https://") {
        trimmed.to_string()
    } else if trimmed.contains('.') {
        format!("https://{}", trimmed)
    } else {
        return None;
    };

    let without_scheme = full_url
        .split("://")
        .nth(1)
        .unwrap_or("");
    let host_port = without_scheme
        .split(&['/', '?', '#'][..])
        .next()
        .unwrap_or("");
    let domain = host_port
        .split(':')
        .next()
        .unwrap_or("")
        .trim()
        .to_lowercase();

    if domain.is_empty() || domain == "localhost" || domain == "127.0.0.1" || !domain.contains('.') {
        return None;
    }

    Some((full_url, domain))
}

#[cfg(target_os = "windows")]
pub fn get_active_browser_url() -> Option<(String, String)> {
    use windows::Win32::System::Com::{
        CoCreateInstance, CoInitializeEx, CLSCTX_INPROC_SERVER, COINIT_APARTMENTTHREADED,
    };
    use windows::Win32::System::Variant::{VARIANT, VT_I4};
    use windows::Win32::UI::Accessibility::{
        CUIAutomation, IUIAutomation, IUIAutomationValuePattern, TreeScope_Descendants,
        UIA_ControlTypePropertyId, UIA_EditControlTypeId, UIA_ValuePatternId,
    };
    use windows::Win32::UI::WindowsAndMessaging::GetForegroundWindow;

    unsafe {
        let hwnd = GetForegroundWindow();
        if hwnd.0 == 0 {
            return None;
        }

        let _ = CoInitializeEx(None, COINIT_APARTMENTTHREADED);
        let automation: IUIAutomation =
            CoCreateInstance(&CUIAutomation, None, CLSCTX_INPROC_SERVER).ok()?;
        let root = automation.ElementFromHandle(hwnd).ok()?;

        let mut edit_variant = VARIANT::default();
        (*edit_variant.Anonymous.Anonymous).vt = VT_I4;
        (*edit_variant.Anonymous.Anonymous).Anonymous.lVal = UIA_EditControlTypeId.0 as i32;
        let cond = automation
            .CreatePropertyCondition(UIA_ControlTypePropertyId, edit_variant)
            .ok()?;

        let edits = root.FindAll(TreeScope_Descendants, &cond).ok()?;
        let len = edits.Length().ok()?;

        for i in 0..len.min(12) {
            if let Ok(elem) = edits.GetElement(i) {
                if let Ok(pattern) = elem.GetCurrentPatternAs::<IUIAutomationValuePattern>(UIA_ValuePatternId) {
                    if let Ok(bstr_val) = pattern.CurrentValue() {
                        let s = bstr_val.to_string();
                        if let Some((url, domain)) = normalize_url_and_domain(&s) {
                            return Some((url, domain));
                        }
                    }
                }
            }
        }
        None
    }
}

#[cfg(not(target_os = "windows"))]
pub fn get_active_browser_url() -> Option<(String, String)> {
    None
}
