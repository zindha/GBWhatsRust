# GBWhatsRust

A native WhatsApp linked-device client built from **ZapFast Plus v0.24.0**, commit `1f8ffe232eeca60cc1e5b53a8cbe2b04389400c7`, with the **GBWhatsRust** product identity.

This project now uses the actual [ZapFast Plus application](https://github.com/lucasapolinarioo/zapfast-plus/tree/1f8ffe232eeca60cc1e5b53a8cbe2b04389400c7)—its Rust/egui/fastframe UI, account/archive model and messaging/media engines. It no longer recreates Plus workflows inside the previous WhatsRust client. Plus is the personal MIT-licensed fork of upstream ZapFast v0.21.3, not a paid upstream tier. Original copyright and licensing notices remain in `LICENSE` and `THIRD-PARTY-NOTICES.md`.

## Appearance

The default theme is **GBWhatsApp**: WhatsApp's green accent, deep teal surfaces, green outgoing bubbles and light-on-dark text. Existing AMOLED Crimson/red-theme selections automatically become GBWhatsApp without resetting other preferences. Settings → Appearance also offers Dark, Light, Follow system and Messages. Custom theme files remain available. The app, tray and packaged icons use the GB speech-bubble mark.

GBWhatsRust keeps the previous product's storage namespace and keyring service so an existing encrypted profile is not orphaned by the rename.

## Build and launch

Requires Rust **1.98.0**, Windows MSVC/C++ build tools, CMake and a native Windows Perl with `Locale::Maketext::Simple` and `IPC::Cmd` for SQLCipher's vendored OpenSSL build. Git's bundled Perl on this machine lacks those modules. A verified project-local Strawberry Perl is available under `.migration/tools/strawberry/perl/bin/perl.exe`; select it with `OPENSSL_SRC_PERL` rather than changing the system Perl.

```powershell
$env:OPENSSL_SRC_PERL = (Resolve-Path .migration\tools\strawberry\perl\bin\perl.exe).Path
$env:PATH = "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin;" + $env:PATH
$env:CMAKE_GENERATOR = "Visual Studio 17 2022"
$env:CMAKE_GENERATOR_INSTANCE = "C:\Program Files\Microsoft Visual Studio\2022\Community"
cargo build --locked --target-dir target\plus-base --release --bin gbwhatsrust-native -j 1
.\Start-GBWhatsRust.cmd
```

The launcher prefers the release build at `target\plus-base\release\gbwhatsrust-native.exe` and falls back to the debug build at `target\plus-base\debug\gbwhatsrust-native.exe`. It never silently falls back to the old application in `dist`. Existing packages remain available there, unchanged, but are not the new source base.

For an isolated profile, including paths containing spaces:

```powershell
.\Start-GBWhatsRust.cmd --data-dir "D:\GBWhatsRust Profiles\Plus Test"
```

`--data-dir` places configuration, state and caches under that directory. An explicit `quit` subcommand targets that profile's running instance:

```powershell
.\target\plus-base\release\gbwhatsrust-native.exe --data-dir "D:\GBWhatsRust Profiles\Plus Test" quit
```

## Separate profile; no automatic import

The default profile uses the platform directories for `ProjectDirs::from("org", "WhatsRust", "WhatsRust-Plus")`. On Windows, configuration is under `%APPDATA%\WhatsRust\WhatsRust-Plus\config`; state is under `%LOCALAPPDATA%\WhatsRust\WhatsRust-Plus\data`; caches are under its `cache` directory.

The directory keeps the previous product's name on purpose: the archive encryption key and profile namespace are data-bearing, so renaming them would orphan an existing linked profile. This is deliberately separate from the old `%APPDATA%\WhatsRust\default` profile and from ZapFast, FastsApp and FastWhatsApp profiles. Startup does not adopt those installations. **No old history, drafts, settings or sessions are automatically imported.** Link a new account only when ready, using WhatsApp's Linked devices screen. Do not manually copy incompatible archive databases into the new profile.

Each linked account uses its own archive/session/cache directories. The inherited SQLCipher/keyring archive design remains; encryption of an archive does not establish encryption of every attachment or exported backup entry.

## Updates and distribution

No trusted GBWhatsRust release repository/signing publisher is configured. Update operations reject with an explanatory error before network or install side effects; inherited update-helper arguments are rejected. **ZapFast or ZapFast Plus releases must not overwrite GBWhatsRust.** A future update channel requires an explicitly configured trusted GBWhatsRust publisher.

The source origin and About credits are not a GBWhatsRust update service. The inherited Windows/macOS releases were reported unsigned; importing their source does not establish signed GBWhatsRust distribution.

## Verification boundary

Retaining Plus source is not certification of every workflow. Live messaging, calls, privacy behavior, status audience resolution and large-file transfers require paired-account acceptance. An isolated unlinked launch proves startup only. No automatic pairing, sends or account changes are part of cutover validation.

The strict memory requirements in [quality-gates](docs/parity/quality-gates.md) remain unchanged and are **not met**. The release build measured 127.227 MiB working set / 103.992 MiB private at QR idle against limits of 95.207 / 87.699 MiB; both release runs also lost foreground and are therefore not stable acceptance samples. No claim that this base uses less memory than ZapFast Plus is implied.

Verification status: strict clippy passes, and the full suite now passes: **2678 passed, 0 failed, 14 ignored** across lib, bin, integration and example targets. The six earlier failures were fixed as test/fixture corrections only, with product behavior unchanged: three stale speed expectations, the all-speeds default in two chip tests, a demo fixture that had automatic downloads off, an accessibility traversal-order assertion, and a tour script that left the video viewer covering the picker.


Historical parity inventories and previous-client results remain under `docs/parity` and `docs/status.md`; they do not certify this new application. Original imported documentation is under `docs/zapfast-plus` and its scripts under `scripts/zapfast-plus`.

## Recovery and provenance

- Original pinned Plus source: `.migration/plus-source`.
- Previous WhatsRust (now GBWhatsRust) application source, manifest, lockfile, assets, build script, launcher and README: `.migration/legacy-before-plus`.
- Existing stable/development packages and historical evidence remain under `dist` and `artifacts`.

Do not restore old source over a running application or copy a live profile between instances.
