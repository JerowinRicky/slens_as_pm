use std::collections::VecDeque;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};

static HOOKS_STARTED: AtomicBool = AtomicBool::new(false);
static KEYSTROKE_COUNTER: AtomicU64 = AtomicU64::new(0);
static MOUSE_CLICK_COUNTER: AtomicU64 = AtomicU64::new(0);

#[cfg(target_os = "windows")]
pub fn start_input_hooks() {
    if HOOKS_STARTED.swap(true, Ordering::SeqCst) {
        return;
    }

    std::thread::spawn(|| {
        use winapi::um::winuser::{
            CallNextHookEx, DispatchMessageW, GetMessageW, SetWindowsHookExW, TranslateMessage,
            UnhookWindowsHookEx, KBDLLHOOKSTRUCT, MSG, WH_KEYBOARD_LL, WH_MOUSE_LL, WM_KEYDOWN,
            WM_LBUTTONDOWN, WM_MBUTTONDOWN, WM_RBUTTONDOWN, WM_SYSKEYDOWN,
        };
        use winapi::shared::minwindef::{LPARAM, LRESULT, WPARAM};
        use winapi::ctypes::c_int;

        unsafe extern "system" fn keyboard_hook_proc(
            code: c_int,
            w_param: WPARAM,
            l_param: LPARAM,
        ) -> LRESULT {
            if code >= 0 && (w_param == WM_KEYDOWN as usize || w_param == WM_SYSKEYDOWN as usize) {
                // Only count key-down events; never inspect vkCode or capture typed text.
                let kbd = &*(l_param as *const KBDLLHOOKSTRUCT);
                // Ignore injected synthetic keys (LLKHF_INJECTED = 0x10)
                if (kbd.flags & 0x10) == 0 {
                    KEYSTROKE_COUNTER.fetch_add(1, Ordering::Relaxed);
                }
            }
            CallNextHookEx(std::ptr::null_mut(), code, w_param, l_param)
        }

        unsafe extern "system" fn mouse_hook_proc(
            code: c_int,
            w_param: WPARAM,
            l_param: LPARAM,
        ) -> LRESULT {
            if code >= 0
                && (w_param == WM_LBUTTONDOWN as usize
                    || w_param == WM_RBUTTONDOWN as usize
                    || w_param == WM_MBUTTONDOWN as usize)
            {
                MOUSE_CLICK_COUNTER.fetch_add(1, Ordering::Relaxed);
            }
            CallNextHookEx(std::ptr::null_mut(), code, w_param, l_param)
        }

        unsafe {
            let kb_hook = SetWindowsHookExW(WH_KEYBOARD_LL, Some(keyboard_hook_proc), std::ptr::null_mut(), 0);
            let ms_hook = SetWindowsHookExW(WH_MOUSE_LL, Some(mouse_hook_proc), std::ptr::null_mut(), 0);

            let mut msg: MSG = std::mem::zeroed();
            while GetMessageW(&mut msg, std::ptr::null_mut(), 0, 0) > 0 {
                TranslateMessage(&msg);
                DispatchMessageW(&msg);
            }

            if !kb_hook.is_null() {
                UnhookWindowsHookEx(kb_hook);
            }
            if !ms_hook.is_null() {
                UnhookWindowsHookEx(ms_hook);
            }
        }
    });
}

#[cfg(not(target_os = "windows"))]
pub fn start_input_hooks() {
    HOOKS_STARTED.store(true, Ordering::SeqCst);
}

pub fn take_keystrokes() -> u64 {
    KEYSTROKE_COUNTER.swap(0, Ordering::Relaxed)
}

pub fn take_mouse_clicks() -> u64 {
    MOUSE_CLICK_COUNTER.swap(0, Ordering::Relaxed)
}

#[cfg(target_os = "windows")]
pub fn get_cursor_pos() -> Option<(i32, i32)> {
    use winapi::shared::windef::POINT;
    use winapi::um::winuser::GetCursorPos;

    unsafe {
        let mut pt = POINT { x: 0, y: 0 };
        if GetCursorPos(&mut pt) != 0 {
            Some((pt.x, pt.y))
        } else {
            None
        }
    }
}

#[cfg(not(target_os = "windows"))]
pub fn get_cursor_pos() -> Option<(i32, i32)> {
    None
}

struct SampleTick {
    pos: (i32, i32),
    dist_px: u64,
    keys: u64,
    clicks: u64,
}

pub struct JigglerDetector {
    samples: VecDeque<SampleTick>,
    cooldown_ticks: u32,
}

impl JigglerDetector {
    pub fn new() -> Self {
        Self {
            samples: VecDeque::with_capacity(64),
            cooldown_ticks: 0,
        }
    }

    pub fn reset(&mut self) {
        self.samples.clear();
    }

    /// Evaluates 1-second input samples over a 60s rolling window.
    /// Flags repetitive tight cursor oscillation (>300px total travel confined within an 80x80px box)
    /// across >=45 of the last 60 seconds with zero keystrokes and zero mouse clicks.
    pub fn record_tick(&mut self, pos: Option<(i32, i32)>, dist_px: u64, keys: u64, clicks: u64) -> bool {
        if self.cooldown_ticks > 0 {
            self.cooldown_ticks -= 1;
        }
        let Some(p) = pos else {
            return false;
        };

        if self.samples.len() >= 60 {
            self.samples.pop_front();
        }
        self.samples.push_back(SampleTick {
            pos: p,
            dist_px,
            keys,
            clicks,
        });

        if self.samples.len() < 60 || self.cooldown_ticks > 0 {
            return false;
        }

        let mut min_x = i32::MAX;
        let mut max_x = i32::MIN;
        let mut min_y = i32::MAX;
        let mut max_y = i32::MIN;
        let mut total_dist = 0u64;
        let mut move_ticks = 0u32;
        let mut total_keys = 0u64;
        let mut total_clicks = 0u64;

        for s in &self.samples {
            min_x = min_x.min(s.pos.0);
            max_x = max_x.max(s.pos.0);
            min_y = min_y.min(s.pos.1);
            max_y = max_y.max(s.pos.1);
            total_dist += s.dist_px;
            if s.dist_px > 0 {
                move_ticks += 1;
            }
            total_keys += s.keys;
            total_clicks += s.clicks;
        }

        let span_x = (max_x - min_x).abs();
        let span_y = (max_y - min_y).abs();

        if total_keys == 0 && total_clicks == 0 && move_ticks >= 45 && total_dist > 300 && span_x <= 80 && span_y <= 80 {
            self.cooldown_ticks = 300;
            self.samples.clear();
            return true;
        }
        false
    }
}
