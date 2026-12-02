/// Windows Service (`--service`) watchdog and user-session worker launcher.
/// Keeps the interactive desktop worker (`--worker`) running across the active user
/// session, hardens its process DACL against standard-user Task Manager termination,
/// and automatically respawns it within ~2 seconds if killed.

pub const SERVICE_NAME: &str = "EMPAgentService";
pub const SERVICE_DISPLAY_NAME: &str = "SAMPAT Monitoring Service";
pub const EXIT_CODE_LIMIT_REACHED: u32 = 42;

#[cfg(target_os = "windows")]
pub fn run_service_dispatcher() -> Result<(), Box<dyn std::error::Error>> {
    windows_impl::run_service_dispatcher()
}

#[cfg(not(target_os = "windows"))]
pub fn run_service_dispatcher() -> Result<(), Box<dyn std::error::Error>> {
    Err("Windows service mode is only supported on Windows.".into())
}

#[cfg(target_os = "windows")]
mod windows_impl {
    use super::{EXIT_CODE_LIMIT_REACHED, SERVICE_NAME};
    use std::ffi::OsStr;
    use std::fs::{create_dir_all, OpenOptions};
    use std::io::Write;
    use std::iter::once;
    use std::os::windows::ffi::OsStrExt;
    use std::path::PathBuf;
    use std::ptr;
    use std::sync::atomic::{AtomicBool, Ordering};
    use std::time::Duration;

    use winapi::shared::minwindef::{BOOL, DWORD, FALSE, LPVOID};
    use winapi::shared::winerror::{ERROR_INSUFFICIENT_BUFFER, ERROR_SUCCESS, WAIT_TIMEOUT};
    use winapi::um::accctrl::{
        EXPLICIT_ACCESS_W, NO_INHERITANCE, NO_MULTIPLE_TRUSTEE, SET_ACCESS, SE_KERNEL_OBJECT,
        TRUSTEE_IS_SID, TRUSTEE_IS_WELL_KNOWN_GROUP, TRUSTEE_W,
    };
    use winapi::um::aclapi::{SetEntriesInAclW, SetSecurityInfo};
    use winapi::um::handleapi::CloseHandle;
    use winapi::um::processthreadsapi::{
        CreateProcessAsUserW, GetExitCodeProcess, ResumeThread, TerminateProcess,
        PROCESS_INFORMATION, STARTUPINFOW,
    };
    use winapi::um::securitybaseapi::{AllocateAndInitializeSid, FreeSid};
    use winapi::um::synchapi::WaitForSingleObject;
    use winapi::um::userenv::{CreateEnvironmentBlock, DestroyEnvironmentBlock};
    use winapi::um::winbase::{
        LocalFree, WTSGetActiveConsoleSessionId, CREATE_SUSPENDED, CREATE_UNICODE_ENVIRONMENT,
    };
    use winapi::um::winnt::{
        DACL_SECURITY_INFORMATION, DOMAIN_ALIAS_RID_ADMINS, HANDLE, PACL, PROCESS_ALL_ACCESS,
        PROCESS_QUERY_LIMITED_INFORMATION, PSID, SECURITY_AUTHENTICATED_USER_RID,
        SECURITY_BUILTIN_DOMAIN_RID, SECURITY_LOCAL_SYSTEM_RID, SECURITY_NT_AUTHORITY,
        SERVICE_WIN32_OWN_PROCESS, SID_IDENTIFIER_AUTHORITY, SYNCHRONIZE,
    };
    use winapi::um::winsvc::{
        RegisterServiceCtrlHandlerExW, SetServiceStatus, StartServiceCtrlDispatcherW,
        SERVICE_ACCEPT_SHUTDOWN, SERVICE_ACCEPT_STOP, SERVICE_CONTROL_INTERROGATE,
        SERVICE_CONTROL_SHUTDOWN, SERVICE_CONTROL_STOP, SERVICE_RUNNING, SERVICE_START_PENDING,
        SERVICE_STATUS, SERVICE_STATUS_HANDLE, SERVICE_STOPPED, SERVICE_STOP_PENDING,
        SERVICE_TABLE_ENTRYW,
    };
    use winapi::um::wtsapi32::WTSQueryUserToken;

    const CREATE_NO_WINDOW: DWORD = 0x08000000;
    const STILL_ACTIVE_CODE: DWORD = 259;

    static STOP_REQUESTED: AtomicBool = AtomicBool::new(false);
    static mut STATUS_HANDLE: SERVICE_STATUS_HANDLE = ptr::null_mut();

    fn to_wstring(s: &str) -> Vec<u16> {
        OsStr::new(s).encode_wide().chain(once(0)).collect()
    }

    fn service_log(msg: &str) {
        let prog_data = std::env::var("ProgramData")
            .unwrap_or_else(|_| "C:\\ProgramData".to_string());
        let log_dir = PathBuf::from(prog_data).join("EMPAgent").join("logs");
        let _ = create_dir_all(&log_dir);
        if let Ok(mut file) = OpenOptions::new()
            .create(true)
            .append(true)
            .open(log_dir.join("emp-service.log"))
        {
            let ts = chrono::Local::now().format("%Y-%m-%d %H:%M:%S");
            let _ = writeln!(file, "[{}] {}", ts, msg);
        }
    }

    unsafe fn report_service_status(current_state: DWORD, win32_exit_code: DWORD, wait_hint: DWORD) {
        if STATUS_HANDLE.is_null() {
            return;
        }
        let controls_accepted = if current_state == SERVICE_START_PENDING {
            0
        } else {
            SERVICE_ACCEPT_STOP | SERVICE_ACCEPT_SHUTDOWN
        };
        let mut status = SERVICE_STATUS {
            dwServiceType: SERVICE_WIN32_OWN_PROCESS,
            dwCurrentState: current_state,
            dwControlsAccepted: controls_accepted,
            dwWin32ExitCode: win32_exit_code,
            dwServiceSpecificExitCode: 0,
            dwCheckPoint: 0,
            dwWaitHint: wait_hint,
        };
        SetServiceStatus(STATUS_HANDLE, &mut status);
    }

    unsafe extern "system" fn service_ctrl_handler(
        control: DWORD,
        _event_type: DWORD,
        _event_data: LPVOID,
        _context: LPVOID,
    ) -> DWORD {
        match control {
            SERVICE_CONTROL_STOP | SERVICE_CONTROL_SHUTDOWN => {
                service_log("Received STOP/SHUTDOWN signal from Service Control Manager.");
                STOP_REQUESTED.store(true, Ordering::SeqCst);
                report_service_status(SERVICE_STOP_PENDING, 0, 5000);
                ERROR_SUCCESS
            }
            SERVICE_CONTROL_INTERROGATE => ERROR_SUCCESS,
            _ => ERROR_SUCCESS,
        }
    }

    /// Replaces the worker process DACL so only SYSTEM and Administrators hold
    /// PROCESS_ALL_ACCESS (including PROCESS_TERMINATE); standard users only have
    /// read/query access and receive Access Denied if they try to End task.
    unsafe fn protect_worker_dacl(process_handle: HANDLE) {
        let mut nt_auth = SID_IDENTIFIER_AUTHORITY {
            Value: SECURITY_NT_AUTHORITY,
        };
        let mut system_sid: PSID = ptr::null_mut();
        let mut admins_sid: PSID = ptr::null_mut();
        let mut auth_users_sid: PSID = ptr::null_mut();

        let ok_sys = AllocateAndInitializeSid(
            &mut nt_auth,
            1,
            SECURITY_LOCAL_SYSTEM_RID,
            0, 0, 0, 0, 0, 0, 0,
            &mut system_sid,
        );
        let ok_adm = AllocateAndInitializeSid(
            &mut nt_auth,
            2,
            SECURITY_BUILTIN_DOMAIN_RID,
            DOMAIN_ALIAS_RID_ADMINS,
            0, 0, 0, 0, 0, 0,
            &mut admins_sid,
        );
        let ok_usr = AllocateAndInitializeSid(
            &mut nt_auth,
            1,
            SECURITY_AUTHENTICATED_USER_RID,
            0, 0, 0, 0, 0, 0, 0,
            &mut auth_users_sid,
        );

        if ok_sys != 0 && ok_adm != 0 && ok_usr != 0 {
            let mut ea: [EXPLICIT_ACCESS_W; 3] = [
                EXPLICIT_ACCESS_W {
                    grfAccessPermissions: PROCESS_ALL_ACCESS,
                    grfAccessMode: SET_ACCESS,
                    grfInheritance: NO_INHERITANCE,
                    Trustee: TRUSTEE_W {
                        pMultipleTrustee: ptr::null_mut(),
                        MultipleTrusteeOperation: NO_MULTIPLE_TRUSTEE,
                        TrusteeForm: TRUSTEE_IS_SID,
                        TrusteeType: TRUSTEE_IS_WELL_KNOWN_GROUP,
                        ptstrName: system_sid as *mut u16,
                    },
                },
                EXPLICIT_ACCESS_W {
                    grfAccessPermissions: PROCESS_ALL_ACCESS,
                    grfAccessMode: SET_ACCESS,
                    grfInheritance: NO_INHERITANCE,
                    Trustee: TRUSTEE_W {
                        pMultipleTrustee: ptr::null_mut(),
                        MultipleTrusteeOperation: NO_MULTIPLE_TRUSTEE,
                        TrusteeForm: TRUSTEE_IS_SID,
                        TrusteeType: TRUSTEE_IS_WELL_KNOWN_GROUP,
                        ptstrName: admins_sid as *mut u16,
                    },
                },
                EXPLICIT_ACCESS_W {
                    grfAccessPermissions: PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE,
                    grfAccessMode: SET_ACCESS,
                    grfInheritance: NO_INHERITANCE,
                    Trustee: TRUSTEE_W {
                        pMultipleTrustee: ptr::null_mut(),
                        MultipleTrusteeOperation: NO_MULTIPLE_TRUSTEE,
                        TrusteeForm: TRUSTEE_IS_SID,
                        TrusteeType: TRUSTEE_IS_WELL_KNOWN_GROUP,
                        ptstrName: auth_users_sid as *mut u16,
                    },
                },
            ];

            let mut new_acl: PACL = ptr::null_mut();
            let acl_res = SetEntriesInAclW(
                ea.len() as DWORD,
                ea.as_mut_ptr(),
                ptr::null_mut(),
                &mut new_acl,
            );
            if acl_res == ERROR_SUCCESS && !new_acl.is_null() {
                let sec_res = SetSecurityInfo(
                    process_handle,
                    SE_KERNEL_OBJECT,
                    DACL_SECURITY_INFORMATION,
                    ptr::null_mut(),
                    ptr::null_mut(),
                    new_acl,
                    ptr::null_mut(),
                );
                if sec_res != ERROR_SUCCESS {
                    service_log(&format!("SetSecurityInfo warning: code {}", sec_res));
                }
                LocalFree(new_acl as LPVOID);
            } else if acl_res != ERROR_INSUFFICIENT_BUFFER {
                service_log(&format!("SetEntriesInAclW warning: code {}", acl_res));
            }
        }

        if !system_sid.is_null() {
            FreeSid(system_sid);
        }
        if !admins_sid.is_null() {
            FreeSid(admins_sid);
        }
        if !auth_users_sid.is_null() {
            FreeSid(auth_users_sid);
        }
    }

    struct WorkerProcess {
        handle: HANDLE,
        session_id: DWORD,
    }

    impl Drop for WorkerProcess {
        fn drop(&mut self) {
            if !self.handle.is_null() {
                unsafe {
                    CloseHandle(self.handle);
                }
                self.handle = ptr::null_mut();
            }
        }
    }

    unsafe fn spawn_worker_in_session(session_id: DWORD) -> Option<WorkerProcess> {
        let mut user_token: HANDLE = ptr::null_mut();
        if WTSQueryUserToken(session_id, &mut user_token) == 0 {
            return None;
        }

        let mut env_block: LPVOID = ptr::null_mut();
        let has_env = CreateEnvironmentBlock(&mut env_block, user_token, FALSE) != 0;

        let exe_path = std::env::current_exe().ok()?;
        let cmd_str = format!("\"{}\" --worker", exe_path.to_string_lossy());
        let mut cmd_w = to_wstring(&cmd_str);
        let mut desktop_w = to_wstring(r"winsta0\default");

        let mut si: STARTUPINFOW = std::mem::zeroed();
        si.cb = std::mem::size_of::<STARTUPINFOW>() as DWORD;
        si.lpDesktop = desktop_w.as_mut_ptr();

        let mut pi: PROCESS_INFORMATION = std::mem::zeroed();
        let creation_flags = CREATE_NO_WINDOW
            | CREATE_SUSPENDED
            | if has_env { CREATE_UNICODE_ENVIRONMENT } else { 0 };

        let ok: BOOL = CreateProcessAsUserW(
            user_token,
            ptr::null(),
            cmd_w.as_mut_ptr(),
            ptr::null_mut(),
            ptr::null_mut(),
            FALSE,
            creation_flags,
            if has_env { env_block } else { ptr::null_mut() },
            ptr::null(),
            &mut si,
            &mut pi,
        );

        if has_env && !env_block.is_null() {
            DestroyEnvironmentBlock(env_block);
        }
        CloseHandle(user_token);

        if ok == 0 {
            let err = std::io::Error::last_os_error();
            service_log(&format!("CreateProcessAsUserW failed for session {}: {}", session_id, err));
            return None;
        }

        // Apply protective DACL while worker main thread is suspended, then resume
        protect_worker_dacl(pi.hProcess);
        ResumeThread(pi.hThread);
        CloseHandle(pi.hThread);

        service_log(&format!(
            "Launched protected desktop worker PID {} in session {}",
            pi.dwProcessId, session_id
        ));

        Some(WorkerProcess {
            handle: pi.hProcess,
            session_id,
        })
    }

    unsafe extern "system" fn service_main(_argc: DWORD, _argv: *mut *mut u16) {
        let name_w = to_wstring(SERVICE_NAME);
        STATUS_HANDLE = RegisterServiceCtrlHandlerExW(
            name_w.as_ptr(),
            Some(service_ctrl_handler),
            ptr::null_mut(),
        );
        if STATUS_HANDLE.is_null() {
            service_log("RegisterServiceCtrlHandlerExW failed.");
            return;
        }

        report_service_status(SERVICE_START_PENDING, 0, 3000);
        STOP_REQUESTED.store(false, Ordering::SeqCst);
        report_service_status(SERVICE_RUNNING, 0, 0);
        service_log("EMPAgentService started in Session 0 watchdog mode.");

        let mut current_worker: Option<WorkerProcess> = None;

        while !STOP_REQUESTED.load(Ordering::SeqCst) {
            let active_session = WTSGetActiveConsoleSessionId();

            // Check if an existing worker exited or belongs to an inactive console session
            let mut stop_watchdog_for_limit = false;
            if let Some(ref worker) = current_worker {
                let wait = WaitForSingleObject(worker.handle, 0);
                if wait != WAIT_TIMEOUT {
                    let mut exit_code: DWORD = 0;
                    GetExitCodeProcess(worker.handle, &mut exit_code);
                    if exit_code == EXIT_CODE_LIMIT_REACHED {
                        service_log("Worker exited due to device enrollment limit; stopping service.");
                        stop_watchdog_for_limit = true;
                    } else if exit_code != STILL_ACTIVE_CODE {
                        service_log(&format!(
                            "Desktop worker exited unexpectedly (code {}). Respawning...",
                            exit_code
                        ));
                    }
                    current_worker = None;
                } else if active_session != 0xFFFFFFFF && worker.session_id != active_session {
                    service_log(&format!(
                        "Active console session changed ({} -> {}). Moving desktop worker...",
                        worker.session_id, active_session
                    ));
                    TerminateProcess(worker.handle, 0);
                    current_worker = None;
                }
            }

            if stop_watchdog_for_limit {
                STOP_REQUESTED.store(true, Ordering::SeqCst);
                break;
            }

            if current_worker.is_none() && active_session != 0xFFFFFFFF {
                current_worker = spawn_worker_in_session(active_session);
            }

            std::thread::sleep(Duration::from_secs(2));
        }

        // Clean shutdown requested (e.g. from emp-uninstall.exe or OS shutdown)
        if let Some(worker) = current_worker.take() {
            service_log("Stopping desktop worker for clean service shutdown...");
            TerminateProcess(worker.handle, 0);
            let _ = WaitForSingleObject(worker.handle, 3000);
        }

        service_log("EMPAgentService stopped cleanly.");
        report_service_status(SERVICE_STOPPED, 0, 0);
    }

    pub fn run_service_dispatcher() -> Result<(), Box<dyn std::error::Error>> {
        let mut name_w = to_wstring(SERVICE_NAME);
        let table = [
            SERVICE_TABLE_ENTRYW {
                lpServiceName: name_w.as_mut_ptr(),
                lpServiceProc: Some(service_main),
            },
            SERVICE_TABLE_ENTRYW {
                lpServiceName: ptr::null_mut(),
                lpServiceProc: None,
            },
        ];

        let ok = unsafe { StartServiceCtrlDispatcherW(table.as_ptr()) };
        if ok == 0 {
            let err = std::io::Error::last_os_error();
            service_log(&format!("StartServiceCtrlDispatcherW failed: {}", err));
            return Err(Box::new(err));
        }
        Ok(())
    }
}
