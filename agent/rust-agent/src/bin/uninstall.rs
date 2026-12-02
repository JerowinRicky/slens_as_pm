// emp-uninstall.exe
// Standalone Windows uninstaller for EMP Agent.
// Automatically copied to C:\Program Files\EMPAgent\ during agent self-install.
// Double-click to cleanly uninstall the agent.

#![cfg_attr(target_os = "windows", windows_subsystem = "windows")]

fn main() {
    #[cfg(target_os = "windows")]
    {
        windows::run();
    }
    #[cfg(not(target_os = "windows"))]
    {
        eprintln!("Uninstaller is only supported on Windows.");
    }
}

#[cfg(target_os = "windows")]
mod windows {
    use std::ffi::OsStr;
    use std::iter::once;
    use std::os::windows::ffi::OsStrExt;
    use std::os::windows::process::CommandExt;
    use std::process::Command;

    const CREATE_NO_WINDOW: u32 = 0x08000000;
    const AGENT_DIR: &str = r"C:\Program Files\EMPAgent";
    const AGENT_DATA_DIR: &str = r"C:\ProgramData\EMPAgent";
    const AGENT_EXE: &str = "emp-agent.exe";
    const SERVICE_NAME: &str = "EMPAgentService";

    /// Encode a &str to a null-terminated UTF-16 Vec for WinAPI calls.
    fn to_wstring(s: &str) -> Vec<u16> {
        OsStr::new(s).encode_wide().chain(once(0)).collect()
    }

    /// Show a native Windows MessageBox.
    fn message_box(title: &str, text: &str, style: u32) -> i32 {
        use winapi::um::winuser::MessageBoxW;
        let title_w = to_wstring(title);
        let text_w = to_wstring(text);
        unsafe { MessageBoxW(std::ptr::null_mut(), text_w.as_ptr(), title_w.as_ptr(), style) }
    }

    /// Check if we have admin privileges by attempting to open a token.
    fn is_elevated() -> bool {
        use winapi::um::processthreadsapi::OpenProcessToken;
        use winapi::um::processthreadsapi::GetCurrentProcess;
        use winapi::um::securitybaseapi::GetTokenInformation;
        use winapi::um::winnt::{TOKEN_QUERY, TOKEN_ELEVATION, TokenElevation};
        use winapi::shared::minwindef::DWORD;

        unsafe {
            let mut token = std::ptr::null_mut();
            if OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &mut token) == 0 {
                return false;
            }
            let mut elevation = TOKEN_ELEVATION { TokenIsElevated: 0 };
            let mut ret_len: DWORD = 0;
            let ok = GetTokenInformation(
                token,
                TokenElevation,
                &mut elevation as *mut _ as *mut _,
                std::mem::size_of::<TOKEN_ELEVATION>() as DWORD,
                &mut ret_len,
            );
            winapi::um::handleapi::CloseHandle(token);
            ok != 0 && elevation.TokenIsElevated != 0
        }
    }

    /// Re-launch this exe elevated via ShellExecuteW runas.
    fn relaunch_as_admin() {
        use winapi::um::shellapi::ShellExecuteW;
        use winapi::um::winuser::SW_SHOWNORMAL;

        let current_exe = std::env::current_exe().expect("current_exe");
        let exe_w = to_wstring(current_exe.to_str().unwrap_or(""));
        let verb_w = to_wstring("runas");

        unsafe {
            ShellExecuteW(
                std::ptr::null_mut(),
                verb_w.as_ptr(),
                exe_w.as_ptr(),
                std::ptr::null(),
                std::ptr::null(),
                SW_SHOWNORMAL,
            );
        }
    }

    pub fn run() {
        // Ensure we have admin rights first (so we don't prompt twice)
        if !is_elevated() {
            relaunch_as_admin();
            return;
        }

        // MB_YESNO | MB_ICONQUESTION
        const MB_YESNO: u32 = 0x00000004;
        const MB_ICONQUESTION: u32 = 0x00000020;
        const MB_ICONINFORMATION: u32 = 0x00000040;
        const IDYES: i32 = 6;

        // Ask for confirmation
        let answer = message_box(
            "SAMPAT Agent - Uninstaller",
            "Are you sure you want to uninstall SAMPAT Agent?\n\nThis will terminate the running agent, remove all data and logs, and clean up Windows startup registration.",
            MB_YESNO | MB_ICONQUESTION,
        );

        if answer != IDYES {
            return;
        }

        // ── 1. Stop and remove the Windows Watchdog Service first ──────────
        let _ = Command::new("sc")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&["stop", SERVICE_NAME])
            .status();

        std::thread::sleep(std::time::Duration::from_millis(1500));

        let _ = Command::new("sc")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&["delete", SERVICE_NAME])
            .status();

        // ── 2. Kill any lingering agent worker instances ───────────────────
        let _ = Command::new("taskkill")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&["/F", "/IM", AGENT_EXE])
            .status();

        let _ = Command::new("powershell")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&[
                "-NoProfile",
                "-WindowStyle", "Hidden",
                "-Command",
                "Stop-Process -Name 'emp-agent' -Force -ErrorAction SilentlyContinue"
            ])
            .status();

        // Give it a moment to die and release all file locks
        std::thread::sleep(std::time::Duration::from_millis(1500));

        // ── 3. Remove any legacy startup registry keys ─────────────────────
        let _ = Command::new("reg")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&[
                "delete",
                r"HKCU\Software\Microsoft\Windows\CurrentVersion\Run",
                "/v", "EMPAgent",
                "/f",
            ])
            .status();

        let _ = Command::new("reg")
            .creation_flags(CREATE_NO_WINDOW)
            .args(&[
                "delete",
                r"HKLM\Software\Microsoft\Windows\CurrentVersion\Run",
                "/v", "EMPAgent",
                "/f",
            ])
            .status();

        // ── 3. Delete the install folder and data folder ───────────────────
        // Remove data folder immediately
        let _ = std::fs::remove_dir_all(AGENT_DATA_DIR);

        // For installation folder, if running outside it, remove immediately.
        // If running inside it, schedule delayed deletion after exit.
        let is_running_inside_install_dir = std::env::current_exe()
            .ok()
            .and_then(|p| p.to_str().map(|s| s.to_lowercase().starts_with(&AGENT_DIR.to_lowercase())))
            .unwrap_or(false);

        if !is_running_inside_install_dir {
            let _ = std::fs::remove_dir_all(AGENT_DIR);
        } else {
            let delete_cmd = format!(
                "ping 127.0.0.1 -n 3 > nul & rd /s /q \"{}\" & rd /s /q \"{}\"",
                AGENT_DIR,
                AGENT_DATA_DIR
            );
            let _ = Command::new("cmd")
                .creation_flags(CREATE_NO_WINDOW)
                .args(&["/C", &delete_cmd])
                .spawn();
        }

        // ── 4. Success message ─────────────────────────────────────────────
        message_box(
            "SAMPAT Agent - Uninstaller",
            "SAMPAT Agent has been uninstalled successfully.\n\nAll running agent processes, data files, and startup entries have been removed.",
            MB_ICONINFORMATION,
        );
    }
}
