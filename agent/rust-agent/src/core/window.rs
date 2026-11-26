use serde::{Serialize, Deserialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActiveWindowInfo {
    pub title: String,
    pub process_name: String,
    pub exe_path: String,
}

#[cfg(target_os = "windows")]
pub fn get_active_window() -> Option<ActiveWindowInfo> {
    use std::os::windows::ffi::OsStringExt;
    use winapi::um::winuser::{GetForegroundWindow, GetWindowTextW, GetWindowThreadProcessId};
    use winapi::um::processthreadsapi::OpenProcess;
    use winapi::um::winbase::QueryFullProcessImageNameW;
    use winapi::um::winnt::{PROCESS_QUERY_INFORMATION, PROCESS_VM_READ};
    use winapi::shared::minwindef::DWORD;
    use std::ffi::OsString;
    use std::path::Path;

    unsafe {
        let hwnd = GetForegroundWindow();
        if hwnd.is_null() {
            return None;
        }

        // 1. Get window title
        let mut title_buf = [0u16; 512];
        let len = GetWindowTextW(hwnd, title_buf.as_mut_ptr(), 512);
        let title = if len > 0 {
            String::from_utf16_lossy(&title_buf[..len as usize])
        } else {
            "Unknown Window".to_string()
        };

        // 2. Get process ID
        let mut pid: DWORD = 0;
        GetWindowThreadProcessId(hwnd, &mut pid);
        if pid == 0 {
            return None;
        }

        // 3. Get executable path and name
        let process_handle = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, 0, pid);
        let mut exe_path = "Unknown".to_string();
        let mut process_name = "Unknown".to_string();

        if !process_handle.is_null() {
            let mut path_buf = [0u16; 1024];
            let mut size = 1024 as DWORD;
            if QueryFullProcessImageNameW(process_handle, 0, path_buf.as_mut_ptr(), &mut size) != 0 {
                let raw_path = String::from_utf16_lossy(&path_buf[..size as usize]);
                exe_path = raw_path.clone();
                if let Some(filename) = Path::new(&raw_path).file_name() {
                    process_name = filename.to_string_lossy().into_owned();
                }
            }
            winapi::um::handleapi::CloseHandle(process_handle);
        }

        Some(ActiveWindowInfo {
            title,
            process_name,
            exe_path,
        })
    }
}

#[cfg(not(target_os = "windows"))]
pub fn get_active_window() -> Option<ActiveWindowInfo> {
    // Non-Windows stub
    Some(ActiveWindowInfo {
        title: "Active Browser".to_string(),
        process_name: "chrome.exe".to_string(),
        exe_path: "/usr/bin/chrome".to_string(),
    })
}
