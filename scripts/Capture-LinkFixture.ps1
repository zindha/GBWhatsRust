#requires -Version 5.1
<#
.SYNOPSIS
Launches a synthetic link fixture, opens its first chat and captures the window.

No session keys or real WhatsApp messages are involved. The real foreground
window is verified before CopyFromScreen.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$FixtureProfile,
    [string]$OutputDirectory,
    [ValidateRange(0, 8192)][int]$ClickX = 180,
    [ValidateRange(0, 8192)][int]$ClickY = 320,
    [ValidateRange(1, 8192)][int]$WindowWidthPixels = 1280,
    [ValidateRange(1, 8192)][int]$WindowHeightPixels = 880,
    [ValidateRange(1, 600)][double]$ReadyTimeoutSeconds = 120,
    [ValidateRange(1, 300)][double]$CloseTimeoutSeconds = 20
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
$helpers = New-Module -Name WhatsrustLinkCaptureHelpers -ArgumentList (Join-Path $PSScriptRoot 'Measure-Memory.ps1') -ScriptBlock {
    param($Source)
    . $Source
    Export-ModuleMember -Function '*-Wr*'
}
Import-Module -ModuleInfo $helpers -Scope Local -DisableNameChecking
Add-Type -AssemblyName System.Drawing
Initialize-WrNative
Add-Type -Namespace WhatsrustLinks -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, int data, System.UIntPtr extra);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr hWnd, out RECT rect);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool RedrawWindow(System.IntPtr hWnd, System.IntPtr rect, System.IntPtr region, uint flags);
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)] public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
'@

$Executable = (Resolve-Path -LiteralPath $Executable).Path
$FixtureProfile = (Resolve-Path -LiteralPath $FixtureProfile).Path
if (-not (Test-Path -LiteralPath (Join-Path $FixtureProfile 'SYNTHETIC-FIXTURE.txt'))) {
    throw 'FixtureProfile must contain SYNTHETIC-FIXTURE.txt.'
}
if (Test-Path -LiteralPath (Join-Path $FixtureProfile 'session.db')) {
    throw 'A synthetic fixture must not contain session keys.'
}
$stamp = [datetime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path (Split-Path -Parent $PSScriptRoot) "artifacts\link-screenshot-$stamp"
}
if (Test-Path -LiteralPath $OutputDirectory) { throw "Output directory already exists: $OutputDirectory" }
[void](New-Item -ItemType Directory -Path $OutputDirectory)
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$data = Join-Path $OutputDirectory 'data'
[void](New-Item -ItemType Directory -Path $data)
Copy-Item -LiteralPath (Join-Path $FixtureProfile 'conversations.db') -Destination (Join-Path $data 'conversations.db')
Copy-Item -LiteralPath (Join-Path $FixtureProfile 'SYNTHETIC-FIXTURE.txt') -Destination (Join-Path $data 'SYNTHETIC-FIXTURE.txt')
$diagnostics = Join-Path $OutputDirectory 'diagnostics.json'
$png = Join-Path $OutputDirectory 'window.png'
$log = Join-Path $OutputDirectory 'smoke.log'
$summaryPath = Join-Path $OutputDirectory 'summary.json'

function Write-Event([string]$Message) {
    ('{0} {1}' -f [datetime]::UtcNow.ToString('o'), $Message) | Add-Content -LiteralPath $log -Encoding UTF8
}
function Read-State {
    try { return Get-Content -LiteralPath $diagnostics -Raw | ConvertFrom-Json } catch { return $null }
}

$process = $null
$window = [IntPtr]::Zero
$capture = $null
$failure = $null
$exitCode = $null
if ($env:HTTP_PROXY -eq 'http://127.0.0.1:41987') { $env:HTTP_PROXY = '' }
if ($env:HTTPS_PROXY -eq 'http://127.0.0.1:41987') { $env:HTTPS_PROXY = '' }
if ($env:ALL_PROXY -eq 'http://127.0.0.1:41987') { $env:ALL_PROXY = '' }
try {
    $process = Start-Process -FilePath $Executable -ArgumentList @('--data-dir', $data, '--diagnostics-file', $diagnostics) -WorkingDirectory $data -PassThru
    Write-Event "Started pid $($process.Id)"
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.Elapsed.TotalSeconds -lt $ReadyTimeoutSeconds) {
        if ($process.HasExited) { throw "App exited early (exit $($process.ExitCode))." }
        $process.Refresh()
        if ($process.MainWindowHandle -ne [IntPtr]::Zero -and [WhatsrustLinks.Native]::IsWindowVisible($process.MainWindowHandle)) {
            $window = $process.MainWindowHandle
            break
        }
        Start-Sleep -Milliseconds 200
    }
    if ($window -eq [IntPtr]::Zero) { throw 'No visible window appeared.' }
    while ($clock.Elapsed.TotalSeconds -lt $ReadyTimeoutSeconds) {
        $state = Read-State
        if ($null -ne $state -and $state.state -eq 'awaiting_qr') { break }
        Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 1200
    $null = [Whatsrust.ScriptNative]::SetWindowPos($window, [IntPtr](-1), 20, 20, $WindowWidthPixels, $WindowHeightPixels, 0x0040)
    Start-Sleep -Milliseconds 600

    $rect = New-Object WhatsrustLinks.Native+RECT
    if ([WhatsrustLinks.Native]::GetWindowRect($window, [ref]$rect)) {
        $beforeBounds = New-Object Drawing.Rectangle($rect.Left, $rect.Top, ($rect.Right - $rect.Left), ($rect.Bottom - $rect.Top))
        $before = New-Object Drawing.Bitmap($beforeBounds.Width, $beforeBounds.Height)
        $beforeGraphics = [Drawing.Graphics]::FromImage($before)
        try {
            $beforeGraphics.CopyFromScreen($beforeBounds.Left, $beforeBounds.Top, 0, 0, $beforeBounds.Size)
            $before.Save((Join-Path $OutputDirectory 'window-before.png'), [Drawing.Imaging.ImageFormat]::Png)
        }
        finally {
            $beforeGraphics.Dispose(); $before.Dispose()
        }
    }
    $opened = $false
    for ($attempt = 0; $attempt -lt 8; $attempt++) {
        if (-not [WhatsrustLinks.Native]::GetWindowRect($window, [ref]$rect)) { throw 'GetWindowRect failed.' }
        $null = [Whatsrust.ScriptNative]::ShowWindow($window, 9)
        $null = [Whatsrust.ScriptNative]::SetWindowPos($window, [IntPtr](-1), $rect.Left, $rect.Top, ($rect.Right - $rect.Left), ($rect.Bottom - $rect.Top), 0x0040)
        $focused = Set-WrForegroundWindow -Handle $window
        Start-Sleep -Milliseconds 300
        $screenX = $rect.Left + $ClickX
        $screenY = $rect.Top + $ClickY
        Write-Event "Attempt $attempt foreground=$focused clicking ($screenX,$screenY)"
        $null = [WhatsrustLinks.Native]::SetCursorPos($screenX, $screenY)
        Start-Sleep -Milliseconds 200
        [WhatsrustLinks.Native]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 80
        [WhatsrustLinks.Native]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 1400
        $state = Read-State
        if ($null -ne $state -and [int]$state.retained_messages -gt 0) {
            $opened = $true
            break
        }
    }
    if (-not $opened) { throw 'The chat row click was not accepted; the pairing page stayed visible.' }

    if ([WhatsrustLinks.Native]::GetForegroundWindow() -ne $window) {
        $null = Set-WrForegroundWindow -Handle $window
        Start-Sleep -Milliseconds 400
    }
    if ([WhatsrustLinks.Native]::GetForegroundWindow() -ne $window) {
        throw 'The app window is not foreground; refusing to capture another window.'
    }
    Start-Sleep -Milliseconds 700
    $null = [WhatsrustLinks.Native]::RedrawWindow($window, [IntPtr]::Zero, [IntPtr]::Zero, 0x0585)
    Start-Sleep -Milliseconds 500
    if (-not [WhatsrustLinks.Native]::GetWindowRect($window, [ref]$rect)) { throw 'GetWindowRect failed.' }
    $bounds = New-Object Drawing.Rectangle($rect.Left, $rect.Top, ($rect.Right - $rect.Left), ($rect.Bottom - $rect.Top))
    $bitmap = New-Object Drawing.Bitmap($bounds.Width, $bounds.Height)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.CopyFromScreen($bounds.Left, $bounds.Top, 0, 0, $bounds.Size)
        $bitmap.Save($png, [Drawing.Imaging.ImageFormat]::Png)
    }
    finally {
        $graphics.Dispose(); $bitmap.Dispose()
    }
    $final = Read-State
    $capture = [ordered]@{
        Path = $png; Width = $bounds.Width; Height = $bounds.Height
        Method = 'System.Drawing.Graphics.CopyFromScreen of verified foreground window rect'
        RetainedMessages = [int]$final.retained_messages
    }
    Write-Event "Captured $png"
}
catch {
    $failure = $_.Exception.Message
    Write-Event "Failure: $failure"
}
finally {
    if ($null -ne $process -and -not $process.HasExited) {
        $null = $process.CloseMainWindow()
        $closeClock = [Diagnostics.Stopwatch]::StartNew()
        while (-not $process.HasExited -and $closeClock.Elapsed.TotalSeconds -lt $CloseTimeoutSeconds) {
            Start-Sleep -Milliseconds 200
        }
        if (-not $process.HasExited) {
            Write-Event 'Graceful close timed out; stopping process.'
            $process.Kill()
            $null = $process.WaitForExit(5000)
        }
    }
    if ($null -ne $process) { $exitCode = if ($process.HasExited) { $process.ExitCode } else { $null } }
    $summary = [ordered]@{
        Succeeded = ($null -eq $failure)
        Failure = $failure
        Executable = $Executable
        Fixture = $FixtureProfile
        DataCopy = $data
        Diagnostics = $diagnostics
        ClickWindowRelative = @($ClickX, $ClickY)
        Screenshot = $capture
        ExitCode = $exitCode
        Log = $log
    }
    $summary | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
    if ($null -ne $process) { $process.Dispose() }
}
if ($failure) { throw $failure }
Write-Output "Screenshot: $png"
Write-Output "Summary: $summaryPath"
