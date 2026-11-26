use std::error::Error;

#[cfg(target_os = "windows")]
pub fn capture_screen(quality: u8) -> Result<Vec<u8>, Box<dyn std::error::Error + Send + Sync>> {
    use std::ptr;
    use winapi::shared::minwindef::HGLOBAL;
    use winapi::um::winuser::{GetDC, ReleaseDC, GetSystemMetrics, SM_CXSCREEN, SM_CYSCREEN};
    use winapi::um::wingdi::{
        CreateCompatibleDC, CreateCompatibleBitmap, SelectObject, BitBlt, StretchBlt,
        SetStretchBltMode, GetDIBits, DeleteDC, DeleteObject, SRCCOPY,
        BITMAPINFOHEADER, DIB_RGB_COLORS, BI_RGB, COLORONCOLOR
    };

    const CAPTUREBLT: u32 = 0x40000000;

    unsafe {
        // Passing NULL gets the display DC for the entire interactive screen across all windows
        let hdc = GetDC(ptr::null_mut());
        if hdc.is_null() {
            return Err("Failed to get desktop DC".into());
        }

        let screen_width = GetSystemMetrics(SM_CXSCREEN);
        let screen_height = GetSystemMetrics(SM_CYSCREEN);

        // For smooth, ultra-responsive 30 FPS streaming, scale 1080p/4K to 1280px wide (720p HD)
        // or keep native if screen <= 1280
        let (target_width, target_height) = if screen_width > 1280 {
            let scale = 1280.0 / (screen_width as f32);
            (1280, (screen_height as f32 * scale) as i32)
        } else {
            (screen_width, screen_height)
        };

        let hdc_mem = CreateCompatibleDC(hdc);
        let hbitmap = CreateCompatibleBitmap(hdc, target_width, target_height);
        let old_obj = SelectObject(hdc_mem, hbitmap as HGLOBAL);

        if screen_width == target_width && screen_height == target_height {
            BitBlt(hdc_mem, 0, 0, target_width, target_height, hdc, 0, 0, SRCCOPY | CAPTUREBLT);
        } else {
            SetStretchBltMode(hdc_mem, COLORONCOLOR as i32);
            StretchBlt(
                hdc_mem, 0, 0, target_width, target_height,
                hdc, 0, 0, screen_width, screen_height,
                SRCCOPY | CAPTUREBLT,
            );
        }

        // Unselect the bitmap from DC before calling GetDIBits (required by Windows GDI specification)
        SelectObject(hdc_mem, old_obj);

        let mut bmi = BITMAPINFOHEADER {
            biSize: std::mem::size_of::<BITMAPINFOHEADER>() as u32,
            biWidth: target_width,
            biHeight: -target_height, // top-down bitmap
            biPlanes: 1,
            biBitCount: 32, // RGBA
            biCompression: BI_RGB,
            biSizeImage: (target_width * target_height * 4) as u32,
            biXPelsPerMeter: 0,
            biYPelsPerMeter: 0,
            biClrUsed: 0,
            biClrImportant: 0,
        };

        let mut buffer: Vec<u8> = vec![0; (target_width * target_height * 4) as usize];
        let result = GetDIBits(
            hdc,
            hbitmap,
            0,
            target_height as u32,
            buffer.as_mut_ptr() as *mut _,
            &mut bmi as *mut _ as *mut _,
            DIB_RGB_COLORS,
        );

        DeleteObject(hbitmap as HGLOBAL);
        DeleteDC(hdc_mem);
        ReleaseDC(ptr::null_mut(), hdc);

        if result == 0 {
            return Err("GetDIBits failed to copy pixels".into());
        }

        // Fast BGRA -> RGB conversion
        let mut rgb_buffer = Vec::with_capacity((target_width * target_height * 3) as usize);
        for chunk in buffer.chunks_exact(4) {
            rgb_buffer.push(chunk[2]); // R
            rgb_buffer.push(chunk[1]); // G
            rgb_buffer.push(chunk[0]); // B
        }

        let mut jpeg_bytes = Vec::new();
        let mut encoder = image::codecs::jpeg::JpegEncoder::new_with_quality(&mut jpeg_bytes, quality);
        encoder.encode(
            &rgb_buffer,
            target_width as u32,
            target_height as u32,
            image::ExtendedColorType::Rgb8,
        )?;

        Ok(jpeg_bytes)
    }
}

#[cfg(not(target_os = "windows"))]
pub fn capture_screen(_quality: u8) -> Result<Vec<u8>, Box<dyn std::error::Error + Send + Sync>> {
    // Non-Windows stub: Return a tiny 1x1 black pixel JPEG
    let rgb_buffer = vec![0u8; 3];
    let mut jpeg_bytes = Vec::new();
    let mut encoder = image::codecs::jpeg::JpegEncoder::new_with_quality(&mut jpeg_bytes, 80);
    encoder.encode(&rgb_buffer, 1, 1, image::ExtendedColorType::Rgb8)?;
    Ok(jpeg_bytes)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_capture_screen() {
        let start = std::time::Instant::now();
        let res = capture_screen(50);
        let elapsed = start.elapsed();
        match res {
            Ok(bytes) => {
                println!("Captured frame: {} bytes in {:?}", bytes.len(), elapsed);
                assert!(!bytes.is_empty());
                assert_eq!(bytes[0], 0xFF);
                assert_eq!(bytes[1], 0xD8);
                let _ = std::fs::write("test_frame.jpg", &bytes);
            }
            Err(e) => {
                panic!("Capture failed: {}", e);
            }
        }
    }
}
