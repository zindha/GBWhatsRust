#requires -Version 5.1
<# Packages an already-successful release build for the font-fallback test. #>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$Screenshot,
    [string]$MemoryJson,
    [string]$VersionLabel = '0.2.0-font-fallback',
    [int]$TestsPassed = 110,
    [int]$LibraryTests = 53,
    [int]$ApplicationTests = 57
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
WhatsRust 0.2.0 font-fallback TEST BUILD

This build fixes Tamil/Indic and emoji rendering. It is a test package and does
not change the account, session or history format from the previous hotfix.

RUN
  Start-WhatsRust-Recover.cmd
      Opens the default profile (%APPDATA%\WhatsRust\default).
  Start-WhatsRust-Recover.cmd "D:\path\to\profile"
      Opens that profile instead. Never open one profile in two instances.

WHAT CHANGED
- eframe 0.37 is built with the `system_fonts` feature. On the first character
  the bundled fonts cannot draw, the app installs the DirectWrite fallback
  provider. Windows then supplies Tamil and the other Indic scripts from
  Nirmala UI, Thai from Leelawadee UI, and Arabic/Hebrew from Arial. Font files
  are memory-mapped; they are not read into a large Vec.
- epaint 0.37's `color_fonts` feature is enabled, so emoji use the COLR color
  glyph rasterizer instead of empty outlines. The proportional font chain uses
  Segoe UI Emoji; the picker and chat names show yellow color emoji.
- The previous build read C:\Windows\Fonts\seguiemj.ttf (12,934,920 bytes) into
  memory when a conversation opened and used a 5.5 KB monochrome reaction
  subset. Both are removed. No system font is loaded on an ASCII-only QR-idle
  screen.
- WhatsApp's own emoji artwork is proprietary and is not copied. This build uses
  the Windows yellow emoji set, not a byte-for-byte WhatsApp set.

EVIDENCE
  docs/fonts.md in the source tree lists every measured font source and the
  exact unit tests. The fixture screenshot window.png is a synthetic profile
  with Tamil, Malayalam and Devanagari chat names/messages and emoji chat names;
  no real account was paired and no message was sent.
  Memory figures and the executable SHA-256 are in build.json.

CHECKS
  cargo fmt --all -- --check                         exit 0
  cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings
                                                     exit 0
  cargo test --locked --all-targets --all-features -j 1
                                                     110 passed, 0 failed
  cargo build --locked --release -j 1                exit 0
  app launch and WM_CLOSE                            exit 0

LIMITS
- The screenshot is a synthetic fixture profile, not an authenticated account.
- Color emoji exists only where Segoe UI Emoji is installed; other Windows
  installs without it show tofu. The monospace family keeps epaint's bundled
  Noto Emoji and is monochrome.
- This package does not claim WhatsApp emoji artwork parity or a full account
  re-pairing. It does not alter message, session or history semantics.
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
        Tests = [ordered]@{ Command = 'cargo test --locked --all-targets --all-features -j 1'; Passed = $TestsPassed; Failed = 0; Library = $LibraryTests; Application = $ApplicationTests }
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
    ScreenshotSha256 = (Get-FileHash -LiteralPath (Join-Path $destination 'window.png') -Algorithm SHA256).Hash
    Memory = $memory
}
$record | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $destination 'build.json') -Encoding UTF8

$hashLines = @(
    "$($record.Sha256)  WhatsRust.exe",
    "$($record.ScreenshotSha256)  window.png"
)
$hashLines | Set-Content -LiteralPath (Join-Path $destination 'SHA256SUMS.txt') -Encoding ASCII
$record | ConvertTo-Json -Depth 8
