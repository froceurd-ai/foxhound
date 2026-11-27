//! Windows 10 Agility SDK exports, following victory-low-end-pc 754534b.
//! The local D3D12Core.dll must come from Microsoft.Direct3D.D3D12 1.620.x.
#![allow(non_upper_case_globals)]

#[unsafe(no_mangle)]
pub static D3D12SDKVersion: u32 = 620;

#[repr(transparent)]
pub struct SdkPath(*const std::ffi::c_char);

// SAFETY: this holds a pointer to a static, immutable C string.
unsafe impl Sync for SdkPath {}

#[unsafe(no_mangle)]
pub static D3D12SDKPath: SdkPath = SdkPath(c".\\D3D12\\".as_ptr());
