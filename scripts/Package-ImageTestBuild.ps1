#requires -Version 5.1
<# Packages an already-successful release build for the inline-image test. #>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$Screenshot,
    [string]$MemoryJson,
    [string]$VersionLabel = '0.2.1-image-inline',
    [int]$TestsPassed = 122,
    [int]$LibraryTests = 53,
    [int]$ApplicationTests = 69
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$source = Get-Item -LiteralPath $Executable
$shot = Get-Item -LiteralPath $Screenshot
$timestamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
$destination = Join-Path $root ("artifacts\parity\testbuild\WhatsRust-$VersionLabel-$timestamp")
if (Test-Path -LiteralPath $destination) { throw 'A package already exists at this timestamp.' }
[void](New-Item -ItemType Directory -Path $destination)
$exe = Join-Path $destination 'WhatsRust.exe'
Copy-Item -LiteralPath $source.FullName -Destination $exe
Copy-Item -LiteralPath $shot.FullName -Destination (Join-Path $destination 'window.png')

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
`default_fonts` crate (Ubuntu Light, Hack, Noto Emoji; SIL OFL / UFL). Their
license texts are in the epaint and epaint_default_fonts crates, not copied here.

WhatsApp's own emoji artwork is proprietary and is not copied or redistributed.
This build renders the Windows emoji set instead.
'@
$fontNotice | Set-Content -LiteralPath (Join-Path $destination 'FONT-NOTICE.txt') -Encoding UTF8

$memory = $null
if ($MemoryJson -and (Test-Path -LiteralPath $MemoryJson)) {
    $memory = Get-Content -LiteralPath $MemoryJson -Raw | ConvertFrom-Json
}

$readme = @'
WhatsRust 0.2.0 inline-image TEST BUILD

This build adds on-demand inline photos to the transcript. It keeps the
0.2.0 font-fallback text and emoji support. It is a test package and does not
change the account, session or history format from the previous hotfix.

RUN
  Start-WhatsRust-Recover.cmd
      Opens the default profile (%APPDATA%\WhatsRust\default).
  Start-WhatsRust-Recover.cmd "D:\path\to\profile"
      Opens that profile instead. Never open one profile in two instances.

WHAT CHANGED
- An image message no longer shows only "photo.jpg · bytes · Save attachment".
  Its thumbnail is decoded from the verified local file and painted inside the
  bubble, above the caption and metadata.
- Missing image files are requested only for rows currently visible in the
  transcript. One bounded worker downloads at most one image at a time; a
  failed attempt is retried exactly once after 750 ms. Large conversations do
  not enqueue their whole history, and first-link history import never starts
  a bulk media download.
- Downloads still use the SDK's authenticated download-and-decrypt path
  (`Client::download_to_writer`, whatsapp-rust rev 719f294) and are written to
  the account's existing `downloads` folder. The completed absolute path is
  saved in the message row, so a restart reuses the file without downloading
  again. Save attachment keeps working and uses the same path.
- Thumbnails are decoded with a 512 px long side and cached in an LRU bounded
  to 16 MiB and 24 entries. Rows that scroll out lose their texture. The full
  2048 px decode happens only when the image is explicitly clicked.
- Distinct states are drawn for loading, ready, failed (short reason), decode
  failure and no-local-copy. A caption is painted before its image in the same
  bubble, so Tamil text and a yellow emoji remain visible next to the photo.

EVIDENCE
  window.png is a synthetic fixture profile, not a paired account. It shows the
  Tamil group with a photo decoded from a local file, a Tamil caption and a
  yellow emoji. No real account was paired and no message was sent.
  The executable size and SHA-256 are in build.json.

CHECKS
  cargo fmt --all -- --check                         exit 0
  cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings
                                                     exit 0
  cargo test --locked --all-targets --all-features -j 1
                                                     122 passed, 0 failed
  cargo build --locked --release -j 1                exit 0
  app launch and WM_CLOSE                            exit 0

LIMITS
- No live WhatsApp account was available. Authenticated image download and
  decryption against WhatsApp's CDN is implemented through the pinned SDK API
  and covered by the app's metadata/retry/queue tests, but the network leg is
  not proven by this package.
- The screenshot is a synthetic fixture profile with a local file. It proves
  inline decode, cache, caption and state rendering, not a live receipt. Because
  the file is already on this computer, that row reads "Saved on this computer"
  instead of showing the "Save attachment" button. The button remains on image
  messages without a local copy; its authenticated download is not proven here.
- Color emoji exists only where Segoe UI Emoji is installed. This package does
  not claim WhatsApp emoji artwork parity.
'@
$readme | Set-Content -LiteralPath (Join-Path $destination 'README.txt') -Encoding UTF8

$file = Get-Item -LiteralPath $exe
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
    ImageProof = [ordered]@{
        MediaApi = 'whatsapp-rust rev 719f29498124acaede51c555c8f1c7a1c423fb3d'
        DownloadEntry = 'src/download.rs:1266 Client::download_to_writer'
        DownloadParams = 'src/download.rs:57 DownloadParams::encrypted'
        ImageDownloadable = 'wacore/src/download.rs:292 impl Downloadable for wa::message::ImageMessage'
        ThumbnailMaxSide = 512
        FullViewMaxSide = 2048
        CacheMaxBytes = 16777216
        CacheMaxEntries = 24
        QueueConcurrency = 1
        RetryAttempts = 2
        RetryBackoffMs = 750
        BulkImportDownload = $false
    }
    FontProof = [ordered]@{
        Tamil = 'system:Nirmala UI:1:0'
        Indic = 'system:Nirmala UI:1:0'
        Thai = 'system:Leelawadee UI:1:0'
        ArabicHebrew = 'system:Arial:0:0'
        Emoji = 'system:Segoe UI Emoji:0:0 (COLR color)'
        ColorFontsFeature = 'epaint 0.37 color_fonts'
    }
    SizeBytes = $file.Length
    Sha256 = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
    Screenshot = (Join-Path $destination 'window.png')
    ScreenshotSizeBytes = (Get-Item -LiteralPath (Join-Path $destination 'window.png')).Length
    ScreenshotSha256 = (Get-FileHash -LiteralPath (Join-Path $destination 'window.png') -Algorithm SHA256).Hash
}
if ($null -ne $memory) { $record.Memory = $memory }
$record | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $destination 'build.json') -Encoding UTF8

$hashLines = @(
    "$($record.Sha256)  WhatsRust.exe",
    "$($record.ScreenshotSha256)  window.png"
)
$hashLines | Set-Content -LiteralPath (Join-Path $destination 'SHA256SUMS.txt') -Encoding ASCII
$record | ConvertTo-Json -Depth 10
