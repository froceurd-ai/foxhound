fn main() {
    println!("cargo:rustc-check-cfg=cfg(agility_sdk)");
    if std::env::var("CARGO_CFG_TARGET_ENV").as_deref() != Ok("msvc") {
        return;
    }
    let out = std::path::PathBuf::from(std::env::var_os("OUT_DIR").expect("Cargo sets OUT_DIR"));
    let Some(profile) = out.ancestors().nth(3) else { return };
    let core = profile.join("D3D12").join("D3D12Core.dll");
    println!("cargo:rerun-if-changed={}", core.display());
    if core.is_file() {
        println!("cargo:rustc-cfg=agility_sdk");
        println!("cargo:rustc-link-arg-bin=victory=/EXPORT:D3D12SDKVersion,DATA");
        println!("cargo:rustc-link-arg-bin=victory=/EXPORT:D3D12SDKPath,DATA");
    }
}
