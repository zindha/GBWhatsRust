//! Inherited updater helper flags are rejected before startup has side effects.
//!
//! GBWhatsRust has no trusted release publisher. An upstream update handoff must
//! never run an installer, consume a receipt, or open an account profile.

use std::path::Path;
use std::process::{Command, Output};

/// Runs the built executable with every per-user location inside `home`.
fn whatsrust(home: &Path, arguments: &[&str]) -> Output {
    let mut command = Command::new(env!("CARGO_BIN_EXE_gbwhatsrust-native"));
    command
        .arg("--data-dir")
        .arg(home.join("profile"))
        .args(arguments)
        .env_remove("RUST_LOG");
    for variable in [
        "HOME",
        "USERPROFILE",
        "APPDATA",
        "LOCALAPPDATA",
        "XDG_CONFIG_HOME",
        "XDG_DATA_HOME",
        "XDG_STATE_HOME",
        "XDG_CACHE_HOME",
        "XDG_RUNTIME_DIR",
    ] {
        command.env(variable, home);
    }
    command.output().expect("the GBWhatsRust executable runs")
}

fn entries(directory: &Path) -> Vec<String> {
    std::fs::read_dir(directory)
        .unwrap()
        .map(|entry| entry.unwrap().file_name().to_string_lossy().into_owned())
        .collect()
}

#[test]
fn inherited_update_flags_are_rejected_before_touching_the_profile() {
    for flag in ["--apply-update", "--update-receipt", "--update-error"] {
        let home = tempfile::tempdir().unwrap();
        let job = home.path().join("missing").join("handoff.json");
        let output = whatsrust(home.path(), &[flag, job.to_str().unwrap()]);
        let stderr = String::from_utf8_lossy(&output.stderr);
        assert_eq!(output.status.code(), Some(2), "{flag}: {stderr}");
        assert!(stderr.contains("unexpected argument"), "{flag}: {stderr}");
        assert!(stderr.contains(flag), "{flag}: {stderr}");
        assert!(output.stdout.is_empty(), "{flag}: unexpected stdout");
        assert!(
            entries(home.path()).is_empty(),
            "{flag}: profile was touched"
        );
    }
}

#[test]
fn version_reports_whatsrust_without_touching_the_profile() {
    let home = tempfile::tempdir().unwrap();
    let output = whatsrust(home.path(), &["--version"]);
    let stdout = String::from_utf8_lossy(&output.stdout);
    let stderr = String::from_utf8_lossy(&output.stderr);
    assert!(output.status.success(), "stderr: {stderr}");
    assert_eq!(
        stdout.trim(),
        format!("gbwhatsrust {}", env!("CARGO_PKG_VERSION")),
        "stderr: {stderr}"
    );
    assert!(entries(home.path()).is_empty());
}
