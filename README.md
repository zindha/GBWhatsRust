<p align="center">
  <img src="packaging/macos/icon-1024.png" alt="GBWhatsRust logo" width="96" height="96">
</p>

<h1 align="center">GBWhatsRust</h1>

<p align="center">A fast, native WhatsApp linked-device client for Windows with GB-style privacy, productivity, media, status, channel and community options — written in Rust.</p>

<p align="center">
  <a href="Cargo.toml"><img src="https://img.shields.io/badge/Built%20with-Rust-e01616?logo=rust&logoColor=white" alt="Built with Rust"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-111114" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/Platform-Windows-0078D6?logo=windows&logoColor=white" alt="Windows">
  <a href="https://github.com/zindha/GBWhatsRust/releases"><img src="https://img.shields.io/github/downloads/zindha/GBWhatsRust/total" alt="Downloads"></a>
  <a href="https://github.com/zindha/GBWhatsRust/stargazers"><img src="https://img.shields.io/github/stars/zindha/GBWhatsRust" alt="Stars"></a>
</p>

GBWhatsRust is built from **ZapFast Plus v0.24.0** (commit `1f8ffe232eeca60cc1e5b53a8cbe2b04389400c7`), the personal MIT-licensed fork of upstream ZapFast, with the GBWhatsRust product identity and a GBWhatsApp-style green theme by default. It links to your WhatsApp account as a companion device — no phone automation, no web wrapper: a native Rust/egui application talking the WhatsApp protocol directly.

## Screenshots

<p align="center">
  <img src="docs/images/main-window.png" alt="GBWhatsRust main window" width="720">
</p>
<p align="center"><i>Chats, calls, channels and communities in the left rail — Status and Channels included.</i></p>

<table>
  <tr>
    <td align="center"><img src="docs/images/status-viewer.png" alt="Immersive status viewer" width="320"><br><i>Immersive status viewer with auto-advance</i></td>
    <td align="center"><img src="docs/images/communities.png" alt="Communities panel" width="320"><br><i>Communities: subgroups, join, link, unlink</i></td>
  </tr>
</table>

## Features

Everything below is in Settings → GB sections and chat/message context menus unless noted.

### Privacy and discretion

- **Ghost mode** master switch: freezes online presence, hides the second tick, typing and recording indicators, and blocks read, played and status receipts
- **Freeze last seen**, **hide second tick**, and **read receipts only after replying**
- Per-chat and per-contact overrides for ticks, typing, status-view receipts and view-once handling
- **Anti-delete messages and statuses**: revoked content stays locally, marked as preserved
- **View-Once preservation**: decrypts and caches view-once photos, videos and voice notes when keys arrive — unlimited replay, one-click save, suppressed played receipts, optional click-to-reveal mask, plus a mobile-compatible pairing profile for key delivery
- Anonymous status viewing, per-contact status-watch notifications, and status-view receipt suppression
- **Screen privacy blur** (`Ctrl+Shift+B`) for the chat list and optionally open bubbles
- Call screening: reject or silence selected callers, block unknown callers
- **App lock** (PIN, password or pattern, inactivity auto-lock) and per-chat **locked chats folder** with its own credential
- Notification privacy toggles: hide sender, hide preview, hide caller

### Messaging and productivity

- **Scheduled messages** queue when the account that created them is active and connected. A queued message can still fail before delivery.
- Keyword, time-window and group-scoped **auto-replies** with per-chat cooldown
- Quick replies (`/shortcut` templates), quick send to unsaved numbers, multi-chat broadcast
- Inline **message translation** with selectable target language
- Confirmations before sending stickers, voice notes or starting calls; option to hide call buttons
- Message **reminders** with desktop notifications and go-to-message on the originating account. Recreate schedules and reminders saved before account ownership was recorded. Those older items stay hidden and paused because their owner is unknown.
- Untagged-by-default forwarding (per-dispatch override), forward audio as a fresh voice note
- Voice changer presets with preview, voice playback speed control
- **Selective archive cleanup** (age and content-kind filters, replay barrier), local history backup, conversation export, global message search, persistent drafts
- Integrated in-app **reader** for links (no scripts, images optional)
- Group tools: member discovery, roster CSV export, promote/demote/remove, join requests, invite link with QR

### Media, calls and statuses

- Voice, video and group calls, call links, device selection, call history
- **Immersive status viewer**: full-height portrait framing, animated progress segments that auto-advance (hold to pause), keyboard and tap navigation, reply bar, download and copy-text actions
- Publish text, photo and auto-segmented video statuses (HD quality option), anonymous-view controls per contact
- Download rules: global and per-chat auto-download policy, size ceilings, pause, concurrent workers
- Sticker maker (static, animated and video stickers), audio stickers, sticker packs management
- Polls, locations (including live-location receiving), reactions, message editing and revoke

### Channels and communities

- **Channels rail view** (`Ctrl+Shift+4`): followed channels with unread badges, mute all/subscribe state sync
- **Join a channel** by invite link from the Channels header
- **Create your own channel**, edit its name and description, change or remove its photo in channel info, and publish text, media and polls. Use WhatsApp on your phone to vote in channel polls and view results. Followed channels stay read-only.
- **Communities rail view** (`Ctrl+Shift+5`): every community you belong to with its subgroups, announcement/general badges and unread totals
- **Create a community**, add subgroups, **link existing groups**, unlink subgroups, deactivate a community (groups survive as standalone), and **join** subgroups you are not a member of

### Interface

- **GBWhatsApp theme by default** (deep teal, WhatsApp green), plus AMOLED, Dark, Light, System and Messages palettes and custom theme files
- Left navigation rail: Chats (`Ctrl+Shift+1`), Calls (`2`), Status (`3`), Channels (`4`), Communities (`5`), Starred, Archived, Locked, Settings and account switcher — with unread badges and full keyboard focus order
- Classic GB chat tabs with counters, unlimited local pins, bubble radius and font-scale sliders, monospace messages, per-chat wallpapers (colour or image)
- **Emoji styles**: System, Noto, Monochrome, Twemoji, OpenMoji, Apple, Facebook and custom-directory PNG/SVG packs
- Narrow-window slide navigation, screen-reader announcements, tray icon with unread badge, taskbar attention for notifications and calls

## Download

Prebuilt Windows builds are published on the [Releases page](https://github.com/zindha/GBWhatsRust/releases). Download the latest portable ZIP, extract it anywhere, and run `gbwhatsrust-native.exe` — no installer required. Builds are currently unsigned, so Windows may show a SmartScreen prompt on first run.

Prefer to build it yourself? See below.

## Build from source (Windows)

Requirements: Rust **1.98.0** (see `rust-toolchain.toml`), the MSVC C++ workload (Visual Studio 2022), CMake, and a full Windows Perl with `Locale::Maketext::Simple`/`IPC::Cmd` plus `ExtUtils::MakeMaker` for SQLCipher's vendored OpenSSL build — Git's bundled Perl is too stripped. A verified portable Strawberry Perl is kept under `.migration/tools/strawberry/` in this workspace; point OpenSSL at it with `OPENSSL_SRC_PERL` instead of changing your system Perl.

```powershell
$env:OPENSSL_SRC_PERL = (Resolve-Path .migration\tools\strawberry\perl\bin\perl.exe).Path
$env:PATH = "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin;" + $env:PATH
$env:CMAKE_GENERATOR = "Visual Studio 17 2022"
$env:CMAKE_GENERATOR_INSTANCE = "C:\Program Files\Microsoft Visual Studio\2022\Community"
cargo build --locked --target-dir target\plus-base --release --bin gbwhatsrust-native -j 1
.\Start-GBWhatsRust.cmd
```

Notes from the trenches:

- Build **inside the VS 2022 developer environment** (or pin the generator/instance as above). With Visual Studio 18 installed, CMake/cc otherwise pick it and older C dependencies (opus, libwebp) fail.
- Build **serially** (`-j 1`) on memory-tight machines: this crate's rustc invocations are large, and parallel builds OOM. After a killed build, check for orphaned `cargo`/`rustc` processes before retrying — they hold the build lock and eat RAM.
- If a link fails with `LNK1318` (PDB error), check free disk space first; `cargo clean -p gbwhatsrust-native` frees several GiB of stale artifacts without touching dependency caches.

To preview the interface without linking an account:

```powershell
cargo run --locked --target-dir target\plus-base --features demo -j 1 --bin gbwhatsrust-native -- --demo-page chat --demo-shot screenshot.png
```

## Profiles, storage and updates

- GBWhatsRust uses its **own profile** (`ProjectDirs("org", "WhatsRust", "WhatsRust-Plus")`) and deliberately does **not** import history, drafts, settings or sessions from ZapFast, FastsApp, FastWhatsApp or the previous WhatsRust app. Link a new account from WhatsApp → Linked devices when the QR appears. Do not copy archive databases between profiles by hand.
- An isolated profile can be used with a separate data directory, e.g. `.\Start-GBWhatsRust.cmd --data-dir "D:\GBWhatsRust Profiles\Plus Test"`. An explicit `quit` subcommand targets that profile's running instance.
- The archive stays SQLCipher-encrypted with its key in your OS keyring (inherited from the base app). That does not encrypt every attachment or exported backup — be careful with plaintext exports.
- There is **no auto-update publisher yet**: update checks explain that manual installation is required, and ZapFast/ZapFast Plus releases can never overwrite GBWhatsRust. Watch Releases for new builds.

## Project status

- Full test suite at cutover: **2678 passed, 0 failed, 14 ignored** (lib, bin, integration, examples), strict clippy clean; new features since then are covered by targeted tests. See `docs/status.md`, `progress.md` and `docs/acceptance-2026-12-12.md` for the running record.
- QR-idle memory (whole process tree, fresh/unlinked profile, 20 s warmup + 10 s idle, non-foreground, measured on Windows in December 2025; see `docs/qa-2026-12-14.md` and `docs/parity/quality-gates.md`):

  | App | Working set median (post-trim) | Private bytes median |
  |---|---:|---:|
  | **GBWhatsRust 0.24.0** | 9.4–9.5 MiB after idle working-set trim (~95 MiB before trim) | **87.4–87.6 MiB** |
  | ZapFast Plus 0.24.0 | 149.8–153.7 MiB | 117.0–126.2 MiB |
  | ZapFast v0.21.3 (recorded comparator) | 143.1 MiB | 109.5 MiB |
  | WhatsApp Desktop 2.2648.101.0 | 595–982 MiB | 626–653 MiB |

  The **9.4–9.5 MiB** figure is the post-trim working set (Windows releases idle pages); the meaningful committed-memory figure is **87.4–87.6 MiB private bytes**. GBWhatsRust is the only one under the strict gate limits (95.207 / 87.699 MiB), with under 0.3 MiB of private-bytes margin. Its defining foreground 1280×800 run remains unverified because a Windows Security secure-desktop prompt blocked it on the test machine. WhatsApp Desktop is multi-process Electron, so its row sums the whole tree; ZapFast Plus was built from the pinned v0.24.0 source to measure it.
- Live paired-account acceptance (calls, status audiences, channel/community operations) is **in progress** — offline fixtures and demo builds prove the UI and plumbing, not server behavior. Working through `docs/acceptance-2026-12-12.md` section by section.
- Known limits: promoting/adding channel admins is not exposed by the current WhatsApp newsletter API (demote/owner-change are wired but need live verification), desktop channel voting/results, screen sharing, scheduled calls/events, Meta AI, and usernames. Status-reply quoting and community/channel management flows are implemented in code but still need paired-account verification. Several items depend on SDK/protocol support.

## About this fork

GBWhatsRust is an unofficial fork of [lucasapolinarioo/zapfast-plus](https://github.com/lucasapolinarioo/zapfast-plus) (itself a personal fork of [crmne/zapfast](https://github.com/crmne/zapfast)), made with Rust, [egui](https://www.egui.rs), [fastframe](https://fastframe.dev) and [whatsapp-rust](https://github.com/oxidezap/whatsapp-rust). The pinned upstream source is preserved under `.migration/plus-source` in this workspace (not tracked in git). Original copyright, license terms and third-party notices remain in [LICENSE](LICENSE) and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Disclaimer and license

Using an unofficial WhatsApp client may violate WhatsApp's terms of service and carries account suspension risk. Use at your own risk. WhatsApp is a trademark of WhatsApp LLC. This project is not affiliated with WhatsApp, Meta, ZapFast or ZapFast Plus.

Licensed under the [MIT License](LICENSE). Notification sounds in `assets/sounds/` come from [Pidgin](https://pidgin.im) under the GPL-2.0 (see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).
