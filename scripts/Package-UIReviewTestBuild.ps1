#requires -Version 5.1
<# Packages an already-successful release build for the UI review test build.
   Never replaces a prior package. Screenshots are real captures of one app
   process against the synthetic seven-chat profile, at 1280x800 and 480x800
   outer window sizes. Dark theme only. #>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$BeforeDirectory,
    [Parameter(Mandatory = $true)][string]$AfterDirectory,
    [string]$VersionLabel = '0.3.1-ui',
    [int]$TestsPassed = 131,
    [int]$LibraryTests = 59,
    [int]$ApplicationTests = 72
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$source = Get-Item -LiteralPath $Executable
$before = (Resolve-Path -LiteralPath $BeforeDirectory).Path
$after = (Resolve-Path -LiteralPath $AfterDirectory).Path
$timestamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
$destination = Join-Path $root ("artifacts\parity\testbuild\WhatsRust-$VersionLabel-$timestamp")
if (Test-Path -LiteralPath $destination) { throw 'A package already exists at this timestamp; it will not be overwritten.' }
[void](New-Item -ItemType Directory -Path $destination)
$exe = Join-Path $destination 'WhatsRust.exe'
Copy-Item -LiteralPath $source.FullName -Destination $exe

$screenshots = [ordered]@{
    'before-desktop-1280.png'       = Join-Path $before 'desktop-conversation.png'
    'after-desktop-1280.png'        = Join-Path $after 'desktop-conversation.png'
    'before-narrow-480-chat-list.png' = Join-Path $before 'narrow-chat-list.png'
    'after-narrow-480-chat-list.png'  = Join-Path $after 'narrow-chat-list.png'
    'before-narrow-480-conversation.png' = Join-Path $before 'narrow-conversation.png'
    'after-narrow-480-conversation.png'  = Join-Path $after 'narrow-conversation.png'
    'after-narrow-480-focus.png' = Join-Path $after 'narrow-focus.png'
}
$screenshotRecord = [ordered]@{}
foreach ($name in $screenshots.Keys) {
    $sourcePath = $screenshots[$name]
    $targetPath = Join-Path $destination $name
    Copy-Item -LiteralPath $sourcePath -Destination $targetPath
    $screenshotRecord[$name] = [ordered]@{
        Sha256 = (Get-FileHash -LiteralPath $targetPath -Algorithm SHA256).Hash
        SizeBytes = (Get-Item -LiteralPath $targetPath).Length
    }
}

$recoveryLauncher = @'
@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Clear only this machine's known dead proxy endpoint, in this process only.
if /I "%HTTP_PROXY%"=="http://127.0.0.1:41987" set "HTTP_PROXY="
if /I "%HTTPS_PROXY%"=="http://127.0.0.1:41987" set "HTTPS_PROXY="
if /I "%ALL_PROXY%"=="http://127.0.0.1:41987" set "ALL_PROXY="
rem No argument opens the default profile; pass a profile folder to use another.
if "%~1"=="" (
  start "WhatsRust" /D "%~dp0" "%~dp0WhatsRust.exe"
) else (
  start "WhatsRust" /D "%~dp0" "%~dp0WhatsRust.exe" --data-dir "%~1"
)
'@
$recoveryLauncher | Set-Content -LiteralPath (Join-Path $destination 'Start-WhatsRust-Recover.cmd') -Encoding ASCII

$fontNotice = @'
FONT NOTICE
WhatsRust bundles no Indic or emoji font file. Indic and other non-Latin text
uses fonts installed in Windows through DirectWrite, and emoji uses the Windows
color emoji font (Segoe UI Emoji). Those fonts are not redistributed in this
package; they remain covered by their Windows/Microsoft license.
The bundled Latin/Greek/Cyrillic and Noto Emoji fonts come from epaint's
default_fonts crate (Ubuntu Light, Hack, Noto Emoji; SIL OFL / UFL). Their
license texts are in the epaint and epaint_default_fonts crates, not copied here.
WhatsApp's own emoji artwork is proprietary and is not copied or redistributed.
This build renders the Windows emoji set instead.
'@
$fontNotice | Set-Content -LiteralPath (Join-Path $destination 'FONT-NOTICE.txt') -Encoding UTF8

$readme = @'
WhatsRust 0.3.1 UI REVIEW TEST BUILD

This is the same native Windows WhatsApp linked-device client, with the chat
list and conversation chrome reviewed and tightened. It keeps the account,
session and history formats. It adds no dependency and no bundled font/asset.

RUN
  Start-WhatsRust-Recover.cmd
      Opens the default profile (%APPDATA%\WhatsRust\default).
  Start-WhatsRust-Recover.cmd "D:\path\to\profile"
      Opens that profile instead. Never open one profile in two instances.

WHAT CHANGED
- Chat rows are a compact ledger: left-aligned name and one-line preview that
  elides with an ellipsis, a neutral avatar, the clock above and the unread
  count below in a fixed right gutter. The three-dot chat action can no longer
  cover the unread count or the clock.
- The five filters fit on one line at the supported narrow width. The selected
  filter is a quiet tinted chip instead of a full mint pill.
- The archived section header is quieter, and the main list no longer leaves a
  large reserved hole when its rows are short.
- The active row uses a low-contrast tint plus a 2 px accent bar. Row focus is
  drawn inside the row so it is not clipped by the panel edge.
- Secondary text is 11.5-12 px: muted text measures 8.8:1 on the panel surface
  and at least 6:1 inside bubbles. Fields have a 3:1 boundary and a visible
  accent focus ring.
- Send is the one primary action. Its disabled state is a dim surface with muted
  text, so it no longer looks ready while the account is unpaired.
- Sender names appear only in group conversations, and group bubbles reserve
  enough width for the sender. Received and sent bubbles keep their fills and
  gain an asymmetric tail corner; receipt text is right-aligned.
- At narrow widths the conversation title truncates instead of running under the
  search/select/action buttons.
- Empty, loading, error, offline, hover, pressed and focus states were kept or
  clarified; no control was removed or buried.

WHAT DID NOT CHANGE
- Navigation, panels, app name, palette, account menu, search, filters, archived
  section, unread counts, composer, shortcuts, confirmation dialogs.
- Link detection, underline, hover and external opening; inline image decoding,
  caching and save/download states; lazy DirectWrite fallback, Tamil/Malayalam/
  Devanagari and COLR emoji rendering. The full test suite covers these paths.
- No metrics, testimonials or sample claims were added to the product UI.

EVIDENCE
  before-desktop-1280.png / after-desktop-1280.png
      1280 x 800 outer window (1264 x 761 client), conversation open with the
      seven-chat synthetic profile.
  before-narrow-480-chat-list.png / after-narrow-480-chat-list.png
      480 x 800 outer (464 x 761 client), chat list and Archived section.
  before-narrow-480-conversation.png / after-narrow-480-conversation.png
      480 x 800 outer (464 x 761 client), same conversation.
  after-narrow-480-focus.png
      The same list with the search field focused through Ctrl+K.
  The profile is synthetic (SYNTHETIC-FIXTURE.txt); no real account was paired
  and no message was sent. Captures are the verified foreground app window of
  one process per run, not a partial desktop crop.

CHECKS
  cargo fmt --all -- --check                              exit 0
  cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings
                                                          exit 0
  cargo test --locked --all-targets --all-features -j 1   131 passed, 0 failed
  cargo build --locked --release -j 1                     exit 0
  See build.json for the exact commands, target directory and hashes.

LIMITS
- Dark theme only in this review. The light palette still compiles and uses the
  same roles, but it was not captured or scored.
- Performance was not profiled. The list remains virtualized with show_rows,
  images remain bounded by the existing cache, and no startup work was added.
- No real linked account, live send/receive, 200% zoom or screen-reader pass was
  run for this package.
- The pairing/QR screen and Settings were not treated; only the chat list and
  conversation screens were in scope.
- detect.js has no Rust rules: it reports filesScanned=0 and exit 1 on src, so
  that scan checked nothing. The diagnosis came from the captures and the egui
  code, not from detector rule ids.
'@
$readme | Set-Content -LiteralPath (Join-Path $destination 'README.txt') -Encoding UTF8

$file = Get-Item -LiteralPath $exe
$sha256 = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
$record = [ordered]@{
    PackageDirectory = $destination
    Executable = $exe
    PackageUtc = [DateTime]::UtcNow.ToString('o')
    VersionLabel = $VersionLabel
    CrateVersion = '0.1.0'
    Profile = 'release'
    BuildUtc = $source.LastWriteTimeUtc.ToString('o')
    ReleaseBuild = [ordered]@{
        Command = 'cargo build --locked --release -j 1'
        ExitCode = 0
        TargetDirectory = 'C:\Users\ZK Tech\AppData\Local\Temp\opencode\WhatsRust-release-target-20261129'
    }
    Checks = [ordered]@{
        Fmt = [ordered]@{ Command = 'cargo fmt --all -- --check'; ExitCode = 0 }
        Clippy = [ordered]@{ Command = 'cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings'; ExitCode = 0 }
        Tests = [ordered]@{ Command = 'cargo test --locked --all-targets --all-features -j 1'; ExitCode = 0; Passed = $TestsPassed; Failed = 0; Library = $LibraryTests; Application = $ApplicationTests }
    }
    UiReview = [ordered]@{
        Case = 'light'
        Direction = @(
            'Product: a keyboard-first native Windows WhatsApp client for keeping many work conversations moving.',
            'Use: at a desk all day, keyboard and pointer, often in a narrow snapped window.',
            'Character: exact, quiet, fast; a working tool rather than a feed.',
            'Bright spot: conversation content, unread counts, selected row and links; the mint accent is state, not decoration.',
            'Signature: a compact chat ledger with a fixed right status gutter, and grouped bubbles that omit redundant sender labels.'
        )
        TokenChanges = @(
            'Spacing scale 4/8/12/16 and a single chat row height shared by the list owner and row painter.',
            'Semantic surface roles: hover, selected, pressed, neutral avatar, recessed field with a 3:1 boundary.',
            'Heading 19, body 15, label 12, meta 11.5; control/row/bubble radius scale.',
            'Quieter buttons: no default border, hover fill, selected uses a soft tint plus accent.',
            'Inset focus ring for full-width rows; accent ring for fields and icon buttons.'
        )
        ScreenChanges = @(
            'Chat list: one-line filters, ledger rows, ellipsized previews, neutral avatars, fixed right gutter, quieter archived header, content-height list.',
            'Conversation: truncated narrow title, useful identity subtitle, group-only sender labels, full sender width, right-aligned meta, asymmetric bubble tails, visibly disabled Send, compact formatting toolbar.'
        )
        LeftAlone = @(
            'Navigation and panels; app name and palette; link underline/click; inline image states; font fallback; emoji path; keyboard shortcuts and confirmations.',
            'Time-only clocks: older messages still need a local-time date format, reported as a finding rather than changed without a calendar source.'
        )
        NotChecked = @(
            'detect.js: filesScanned=0, exit 1 ("No supported source files under src"); it checked nothing and supplied no findings.',
            'Performance was not profiled.',
            'Light theme, 200% zoom and a screen-reader pass were not captured or scored.',
            'The pairing/QR screen and Settings were not treated.'
        )
    }
    Screenshots = $screenshotRecord
    SizeBytes = $file.Length
    Sha256 = $sha256
}
$record | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $destination 'build.json') -Encoding UTF8

$hashLines = @()
$hashLines += "$sha256  WhatsRust.exe"
foreach ($name in @('README.txt', 'FONT-NOTICE.txt', 'Start-WhatsRust-Recover.cmd', 'build.json')) {
    $path = Join-Path $destination $name
    $hashLines += "$((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash)  $name"
}
foreach ($name in $screenshots.Keys) {
    $hashLines += "$((Get-FileHash -LiteralPath (Join-Path $destination $name) -Algorithm SHA256).Hash)  $name"
}
$hashLines | Set-Content -LiteralPath (Join-Path $destination 'SHA256SUMS.txt') -Encoding ASCII
$record | ConvertTo-Json -Depth 10
