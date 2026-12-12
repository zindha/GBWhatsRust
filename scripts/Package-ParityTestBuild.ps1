#requires -Version 5.1
<# Packages an already-successful release build. Never replaces a prior package. #>
[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Executable)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$source = Get-Item -LiteralPath $Executable
$timestamp = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
$destination = Join-Path $root ('artifacts\parity\testbuild\WhatsRust-0.2.0-test-' + $timestamp)
if (Test-Path -LiteralPath $destination) { throw 'A package already exists at this timestamp; it will not be overwritten.' }
[void](New-Item -ItemType Directory -Path $destination)
$exe = Join-Path $destination 'WhatsRust.exe'
Copy-Item -LiteralPath $source.FullName -Destination $exe
Copy-Item -LiteralPath (Join-Path $root 'assets\fonts\OFL.txt') -Destination (Join-Path $destination 'FONT-LICENSE.txt')
$launcher = @'
@echo off
setlocal EnableExtensions DisableDelayedExpansion
if /I "%HTTP_PROXY%"=="http://127.0.0.1:41987" set "HTTP_PROXY="
if /I "%HTTPS_PROXY%"=="http://127.0.0.1:41987" set "HTTPS_PROXY="
if /I "%ALL_PROXY%"=="http://127.0.0.1:41987" set "ALL_PROXY="
start "WhatsRust parity test" /D "%~dp0" "%~dp0WhatsRust.exe" --data-dir "%~dp0test-profile" %*
'@
$launcher | Set-Content -LiteralPath (Join-Path $destination 'Start-WhatsRust-Test.cmd') -Encoding ASCII
$recoveryLauncher = @'
@echo off
setlocal EnableExtensions DisableDelayedExpansion
if /I "%HTTP_PROXY%"=="http://127.0.0.1:41987" set "HTTP_PROXY="
if /I "%HTTPS_PROXY%"=="http://127.0.0.1:41987" set "HTTPS_PROXY="
if /I "%ALL_PROXY%"=="http://127.0.0.1:41987" set "ALL_PROXY="
start "WhatsRust history recovery" /D "%~dp0" "%~dp0WhatsRust.exe" --data-dir "%~dp0recovery-profile" %*
'@
$recoveryLauncher | Set-Content -LiteralPath (Join-Path $destination 'Start-WhatsRust-Recover.cmd') -Encoding ASCII
$readme = @'
WhatsRust business account history TEST BUILD

The 0.2.0-test folder label names the test milestone; the crate version remains
0.1.0. Previous packages and the November 29 dist release were not overwritten.

Unlink WhatsRust in WhatsApp > Linked devices, then run Start-WhatsRust-Recover.cmd and scan its QR to import your chats.

The recovery launcher creates a new companion profile beside this package. Your
old default profile/session keys are preserved. Keep your phone online while
history imports. The list shows received conversation metadata even before its
message bodies arrive, including groups, archives, names and unread counts.
Progress describes received history stages; connecting alone does not prove sync.
The previous build discarded already-acknowledged history. Waiting on that
existing pairing does not restore it. A real-account recovery has not been
verified by this package's synthetic fixture tests.

Start-WhatsRust-Test.cmd opens a separate unpaired test-profile. WhatsRust.exe
run directly uses the existing default profile; that does not request a new
history transfer for the old pairing. To use another profile, pass --data-dir
"C:\Path\To\Profile" to either launcher.

The fixture screenshot uses seven synthetic chats and no real session keys.
No live account was paired and no live message was sent during verification.
Durable imported message retention remains bounded to 10,000 rows; compact chat
previews and conversation metadata survive message pruning. Interrupted retained
chunks resume on launch. Support logging is in the selected profile's whatsrust.log.

This package does not claim completed ZapFast/Plus parity. See the source-tree
business-history report for the actual tests, memory measurements and limits.

Font attribution: the compact reaction fallback derives from Noto Emoji Regular
under SIL OFL 1.1; see FONT-LICENSE.txt. Windows fonts are loaded from the OS on
demand and are not redistributed.
'@
$readme | Set-Content -LiteralPath (Join-Path $destination 'README.txt') -Encoding UTF8
$file = Get-Item -LiteralPath $exe
$record = [ordered]@{
    PackageDirectory=$destination; Executable=$exe; PackageUtc=[DateTime]::UtcNow.ToString('o')
    BuildUtc=$source.LastWriteTimeUtc.ToString('o'); BuildExitCode=0; Profile='release'
    SizeBytes=$file.Length; Sha256=(Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
    SourceExecutable=$source.FullName; Launch='Not yet verified'; Screenshot=$null
}
$record | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $destination 'build.json') -Encoding UTF8
$record | ConvertTo-Json -Depth 6
