#requires -Version 5.1
<#
.SYNOPSIS
Launches a synthetic fixture profile, optionally clicks one chat row, and captures
the real app window. No session keys are copied and no live account is used.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$FixtureProfile,
    [string]$OutputDirectory,
    [ValidateRange(0, 8192)][int]$ClickX = 0,
    [ValidateRange(0, 8192)][int]$ClickY = 0,
    [ValidateRange(1, 8192)][int]$WindowWidthPixels = 1280,
    [ValidateRange(1, 8192)][int]$WindowHeightPixels = 880,
    [ValidateRange(1, 600)][double]$ReadyTimeoutSeconds = 120,
    [ValidateRange(0, 10000)][int]$CaptureDelayMs = 1500,
    [ValidateRange(1, 300)][double]$CloseTimeoutSeconds = 20
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
Add-Type -AssemblyName System.Drawing
Add-Type -Namespace WhatsrustFont -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr hWnd, out uint pid);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool AttachThreadInput(uint attach, uint attachTo, bool doAttach);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr hWnd, int cmd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool BringWindowToTop(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool RedrawWindow(System.IntPtr hWnd, System.IntPtr rect, System.IntPtr region, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, int data, System.UIntPtr extra);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr hWnd, System.IntPtr deviceContext, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr hWnd, out RECT rect);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PostMessage(System.IntPtr hWnd, uint msg, System.IntPtr wParam, System.IntPtr lParam);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr hWnd, System.IntPtr after, int x, int y, int cx, int cy, uint flags);
[System.Runtime.InteropServices.DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)] public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
'@
try { [void][WhatsrustFont.Native]::SetProcessDpiAwareness(2) } catch { }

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
    $OutputDirectory = Join-Path (Split-Path -Parent $PSScriptRoot) "artifacts\font-fixture-smoke-$stamp"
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
        if ($process.MainWindowHandle -ne [IntPtr]::Zero -and [WhatsrustFont.Native]::IsWindowVisible($process.MainWindowHandle)) {
            $window = $process.MainWindowHandle
            break
        }
        Start-Sleep -Milliseconds 200
    }
    if ($window -eq [IntPtr]::Zero) { throw 'No visible window appeared.' }
    while ($clock.Elapsed.TotalSeconds -lt $ReadyTimeoutSeconds) {
        if (Test-Path -LiteralPath $diagnostics) {
            try {
                $state = Get-Content -LiteralPath $diagnostics -Raw | ConvertFrom-Json
                if ($state.state -eq 'awaiting_qr') { break }
            } catch { }
        }
        Start-Sleep -Milliseconds 300
    }
    # Let winit finish its initial window placement before overriding it.
    Start-Sleep -Milliseconds 1000
    # HWND_TOPMOST (-1) keeps the app over unrelated windows for the capture;
    # the process closes at the end of this script.
    $null = [WhatsrustFont.Native]::SetWindowPos($window, [IntPtr](-1), 20, 20, $WindowWidthPixels, $WindowHeightPixels, 0x0040)
    Start-Sleep -Milliseconds 500
    # A real click on the title bar also defeats the Windows foreground lock.
    $probeRect = New-Object WhatsrustFont.Native+RECT
    if ([WhatsrustFont.Native]::GetWindowRect($window, [ref]$probeRect)) {
        $null = [WhatsrustFont.Native]::SetCursorPos($probeRect.Left + [int](($probeRect.Right - $probeRect.Left) / 2), $probeRect.Top + 12)
        Start-Sleep -Milliseconds 150
        [WhatsrustFont.Native]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
        [WhatsrustFont.Native]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
    }
    Start-Sleep -Milliseconds 400
    for ($attempt = 0; $attempt -lt 5; $attempt++) {
        [uint32]$foregroundPid = 0
        [uint32]$ownerPid = 0
        $foregroundThread = [WhatsrustFont.Native]::GetWindowThreadProcessId([WhatsrustFont.Native]::GetForegroundWindow(), [ref]$foregroundPid)
        $ownerThread = [WhatsrustFont.Native]::GetWindowThreadProcessId($window, [ref]$ownerPid)
        $attached = $false
        if ($foregroundThread -ne 0 -and $foregroundThread -ne $ownerThread) {
            $attached = [WhatsrustFont.Native]::AttachThreadInput($foregroundThread, $ownerThread, $true)
        }
        $null = [WhatsrustFont.Native]::ShowWindow($window, 9)
        $null = [WhatsrustFont.Native]::BringWindowToTop($window)
        $null = [WhatsrustFont.Native]::SetForegroundWindow($window)
        if ($attached) { $null = [WhatsrustFont.Native]::AttachThreadInput($foregroundThread, $ownerThread, $false) }
        Start-Sleep -Milliseconds 250
        if ([WhatsrustFont.Native]::GetForegroundWindow() -eq $window) { break }
    }
    $null = [WhatsrustFont.Native]::SetWindowPos($window, [IntPtr](-1), 20, 20, $WindowWidthPixels, $WindowHeightPixels, 0x0040)
    Start-Sleep -Milliseconds 500
    $null = [WhatsrustFont.Native]::RedrawWindow($window, [IntPtr]::Zero, [IntPtr]::Zero, 0x0585)
    Start-Sleep -Milliseconds 800
    $rect = New-Object WhatsrustFont.Native+RECT
    if (-not [WhatsrustFont.Native]::GetWindowRect($window, [ref]$rect)) { throw 'GetWindowRect failed.' }
    if ($ClickX -gt 0 -and $ClickY -gt 0) {
        $screenX = $rect.Left + $ClickX
        $screenY = $rect.Top + $ClickY
        Write-Event "Clicking window-relative ($ClickX,$ClickY) at screen ($screenX,$screenY)"
        $null = [WhatsrustFont.Native]::SetCursorPos($screenX, $screenY)
        Start-Sleep -Milliseconds 250
        [WhatsrustFont.Native]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
        [WhatsrustFont.Native]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
    }
    Start-Sleep -Milliseconds $CaptureDelayMs
    $bounds = New-Object Drawing.Rectangle($rect.Left, $rect.Top, ($rect.Right - $rect.Left), ($rect.Bottom - $rect.Top))
    $bitmap = New-Object Drawing.Bitmap($bounds.Width, $bounds.Height)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        # A glow/OpenGL surface is not reliably visible to PrintWindow; capture the
        # foreground pixels of the verified window rect instead.
        $graphics.CopyFromScreen($bounds.Left, $bounds.Top, 0, 0, $bounds.Size)
        $bitmap.Save($png, [Drawing.Imaging.ImageFormat]::Png)
    }
    finally {
        $graphics.Dispose(); $bitmap.Dispose()
    }
    $capture = [ordered]@{ Path = $png; Width = $bounds.Width; Height = $bounds.Height; Method = 'System.Drawing.Graphics.CopyFromScreen of the foreground window rect' }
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
