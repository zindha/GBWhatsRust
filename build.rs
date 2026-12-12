//! Compiles translations and embeds the icon and version information in
//! Windows executables.

fn main() {
    fastframe_i18n::build::compile_catalogs("assets/i18n");

    #[cfg(windows)]
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("windows") {
        println!("cargo:rerun-if-changed=packaging/windows/zapfast.ico");
        let mut resource = winresource::WindowsResource::new();
        resource
            .set_icon("packaging/windows/zapfast.ico")
            .set("ProductName", "GBWhatsRust")
            .set("FileDescription", "GBWhatsRust")
            .set("OriginalFilename", "gbwhatsrust-native.exe")
            .set("InternalName", "gbwhatsrust-native");
        if let Err(error) = resource.compile() {
            println!("cargo:warning=Windows resources not embedded: {error}");
        }
        // Vendored OpenSSL static objects reference ossl_static.pdb, which its
        // build does not preserve. LNK4099 is the resulting missing-PDB notice
        // and carries no code meaning; ignore only that notice.
        println!("cargo:rustc-link-arg=/IGNORE:4099");
    }
}
