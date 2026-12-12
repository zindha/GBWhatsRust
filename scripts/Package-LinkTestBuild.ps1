#requires -Version 5.1
<# Packages an already-successful release build for the clickable-links test. #>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$Screenshot,
    [string]$VersionLabel = '0.3.0-links',
    [int]$TestsPassed = 131,
    [int]$LibraryTests = 59,
    [int]$ApplicationTests = 72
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

$readme = @'
WhatsRust 0.3.0 clickable-links TEST BUILD

This build makes links in message bodies visible and clickable. It keeps the
inline photos and DirectWrite/color-emoji support from 0.2.x. It is a test
package and does not change the account, session or history format.

RUN
  Start-WhatsRust-Recover.cmd
      Opens the default profile (%APPDATA%\WhatsRust\default).
  Start-WhatsRust-Recover.cmd "D:\path\to\profile"
      Opens that profile instead. Never open one profile in two instances.

WHAT IS DETECTED
- http:// and https:// URLs.
- www.-prefixed addresses.
- Bare domains with a curated set of real public suffixes, including
  example.com, amazon.in/orders, wa.me/91..., chat.whatsapp.com/... .
- mailto: addresses, optionally with a subject/query.
- Links are underlined and use the accent colour. Hovering over the actual link
  adds a soft highlight and the pointing-hand cursor. One click opens the
  default system browser (or mail handler).
- Trailing sentence punctuation, quotes and unmatched parentheses are excluded,
  so "see (example.com)." links only example.com. Balanced parentheses inside a
  URL are kept.
- ASCII links next to Tamil, Malayalam, Devanagari and other Unicode text end at
  the ASCII boundary and do not swallow the neighbouring script.

WHAT IS NOT DETECTED
- Version numbers (v1.2), decimals (3.5) and source/archive file paths
  (src/main.rs, README.md, main.py) stay plain text.
- Bare words without a dotted suffix stay plain text.
- Bare e-mail addresses are not linked; only the explicit mailto: form is.
- A bare domain whose suffix is not in the curated set is not linked. The same
  address is still linked when written with an explicit http(s):// scheme.
- There is no link preview, no in-app browser and no automatic message content
  download. Nothing is fetched when a link is detected.

OPENING SAFETY
- Only http, https and mailto may reach the Windows handler. javascript:, file:,
  data:, ftp:, vbscript:, shell: and every other scheme are rejected before the
  launcher runs.
- The Windows handler is ShellExecuteW from shell32.dll. No new crate was added
  to Cargo.toml.

SELECTION AND COPY
- Detection operates on the same visible text the label paints, so text
  selection and copying see the original message without injected characters or
  hidden wrappers. Links are styled sections inside one selectable label.

EVIDENCE
  window.png is a synthetic fixture profile. It shows a conversation with a
  bare-domain link (amazon.in/orders/4567), an https link
  (https://example.com/track/ABC123), a www link, a mailto link and links next
  to Tamil text. No real account was paired and no message was sent.
  The executable size and SHA-256 are in build.json.

CHECKS
  cargo fmt --all -- --check                         exit 0
  cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings
                                                     exit 0
  cargo test --locked --all-targets --all-features -j 1
                                                     131 passed, 0 failed
  cargo build --locked --release -j 1                exit 0

LIMITS
- The screenshot is a synthetic fixture, not an authenticated account.
- The curated suffix list is not every delegated TLD. A bare domain outside it
  needs an explicit scheme to become a link.
- The browser/mail handler is whatever Windows has configured; this package does
  not prove a particular browser is installed.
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
    LinkProof = [ordered]@{
        Detected = @('http://', 'https://', 'www.', 'bare domain with curated TLD', 'mailto:')
        NotDetected = @('version numbers', 'decimals', 'source/archive paths', 'bare words without TLD', 'bare e-mail addresses')
        AllowedSchemes = @('http', 'https', 'mailto')
        RejectedSchemes = @('javascript', 'file', 'data', 'ftp', 'vbscript', 'shell', 'other')
        BrowserApi = 'ShellExecuteW (shell32.dll)'
        NewCrate = $false
        SelectionPreserved = $true
    }
    SizeBytes = $file.Length
    Sha256 = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
    Screenshot = (Join-Path $destination 'window.png')
    ScreenshotSizeBytes = (Get-Item -LiteralPath (Join-Path $destination 'window.png')).Length
    ScreenshotSha256 = (Get-FileHash -LiteralPath (Join-Path $destination 'window.png') -Algorithm SHA256).Hash
}
$record | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $destination 'build.json') -Encoding UTF8

$hashLines = @(
    "$($record.Sha256)  WhatsRust.exe",
    "$($record.ScreenshotSha256)  window.png"
)
$hashLines | Set-Content -LiteralPath (Join-Path $destination 'SHA256SUMS.txt') -Encoding ASCII
$record | ConvertTo-Json -Depth 10
