#[cfg(target_os = "windows")]
pub fn get_idle_time_seconds() -> u64 {
    use winapi::um::winuser::{GetLastInputInfo, LASTINPUTINFO};
    use winapi::um::sysinfoapi::GetTickCount;
    use std::mem;

    unsafe {
        let mut lii: LASTINPUTINFO = mem::zeroed();
        lii.cbSize = mem::size_of::<LASTINPUTINFO>() as u32;

        if GetLastInputInfo(&mut lii) != 0 {
            let current_tick = GetTickCount();
            let last_input_tick = lii.dwTime;

            if current_tick >= last_input_tick {
                ((current_tick - last_input_tick) / 1000) as u64
            } else {
                // Handle rollover wrap (GetTickCount wraps every 49.7 days)
                (((u32::MAX - last_input_tick) + current_tick) / 1000) as u64
            }
        } else {
            0
        }
    }
}

#[cfg(not(target_os = "windows"))]
pub fn get_idle_time_seconds() -> u64 {
    // Non-Windows stub: simulate 0 seconds of idleness
    0
}
