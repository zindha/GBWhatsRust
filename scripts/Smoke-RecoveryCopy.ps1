#requires -Version 5.1
<#
.SYNOPSIS
Launches the release GUI against a COPY of an account profile, waits for retained
history replay to finish, captures the real chat list and closes the app.
.DESCRIPTION
The source profile is opened read-only for copying and is never passed to the
application. Every file the app writes goes to the output directory's data copy.
Requires an interactive unlocked desktop.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$AccountProfile,
    [string]$OutputDirectory,
    [ValidateRange(30, 3600)][double]$WindowTimeoutSeconds = 120,
    [ValidateRange(30, 3600)][double]$ImportTimeoutSeconds = 240,
    [ValidateRange(1, 8192)][int]$WindowWidthPixels = 1280,
    [ValidateRange(1, 8192)][int]$WindowHeightPixels = 880,
    [ValidateRange(1, 300)][double]$CloseTimeoutSeconds = 20,
    [ValidateRange(-100, 100)][int]$ScrollTicks = 0
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName Microsoft.VisualBasic
Add-Type -Namespace WhatsrustRecovery -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr hWnd, out uint pid);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool AttachThreadInput(uint attach, uint attachTo, bool doAttach);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr hWnd, int cmd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool BringWindowToTop(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool RedrawWindow(System.IntPtr hWnd, System.IntPtr rect, System.IntPtr region, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, int data, System.UIntPtr extra);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc callback, System.IntPtr value);
public delegate bool EnumProc(System.IntPtr handle, System.IntPtr value);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr hWnd, System.IntPtr deviceContext, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet=System.Runtime.InteropServices.CharSet.Unicode)] public static extern int GetWindowTextW(System.IntPtr hWnd, System.Text.StringBuilder text, int count);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr hWnd, out RECT rect);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PostMessage(System.IntPtr hWnd, uint msg, System.IntPtr wParam, System.IntPtr lParam);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetWindowPos(System.IntPtr hWnd, System.IntPtr after, int x, int y, int cx, int cy, uint flags);
[System.Runtime.InteropServices.DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)] public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
'@
try { [void][WhatsrustRecovery.Native]::SetProcessDpiAwareness(2) } catch { }
$executablePath = (Resolve-Path -LiteralPath $Executable).Path
$profilePath = (Resolve-Path -LiteralPath $AccountProfile).Path
if (-not (Test-Path -LiteralPath (Join-Path $profilePath 'conversations.db'))) { throw 'AccountProfile has no conversations.db.' }
if ($profilePath.TrimEnd('\') -eq (Split-Path -Parent $executablePath).TrimEnd('\')) { throw 'Refusing to launch against the package directory.' }
$stamp = [datetime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $env:TEMP "WhatsRust-recovery-proof-$stamp"
}
$output = (New-Item -ItemType Directory -Path $OutputDirectory -Force).FullName
$dataPath = Join-Path $output 'data'
$diagnosticsPath = Join-Path $output 'diagnostics.json'
$pngPath = Join-Path $output 'window.png'
$eventPath = Join-Path $output 'smoke.log'
$summaryPath = Join-Path $output 'summary.json'
if (Test-Path -LiteralPath $dataPath) { throw "Output data directory already exists: $dataPath" }
[void](New-Item -ItemType Directory -Path $dataPath)
function Write-Event([string]$Message) {
    ('{0} {1}' -f [datetime]::UtcNow.ToString('o'), $Message) | Add-Content -LiteralPath $eventPath -Encoding UTF8
}
# Copy every profile file, including session keys: the app writes only here.
Copy-Item -Path (Join-Path $profilePath '*') -Destination $dataPath -Recurse -Force
Write-Event "Copied account profile from $profilePath to $dataPath (source is not passed to the app)."
$sourceHashBefore = (Get-FileHash -LiteralPath (Join-Path $profilePath 'conversations.db') -Algorithm SHA256).Hash
$arguments = @('--data-dir', $dataPath, '--diagnostics-file', $diagnosticsPath)
$startedUtc = [datetime]::UtcNow
$clock = [Diagnostics.Stopwatch]::StartNew()
$process = $null
$window = [IntPtr]::Zero
$failure = $null
$capture = $null
$history = $null
try {
    $process = Start-Process -FilePath $executablePath -ArgumentList $arguments -WorkingDirectory $dataPath -PassThru
    Write-Event "Started pid $($process.Id)"
    while ($clock.Elapsed.TotalSeconds -lt $WindowTimeoutSeconds) {
        if ($process.HasExited) { throw "App exited before a window appeared (exit $($process.ExitCode))." }
        $process.Refresh()
        if ($process.MainWindowHandle -ne [IntPtr]::Zero -and [WhatsrustRecovery.Native]::IsWindowVisible($process.MainWindowHandle)) {
            $window = $process.MainWindowHandle
            break
        }
        Start-Sleep -Milliseconds 200
    }
    if ($window -eq [IntPtr]::Zero) { throw 'No visible window appeared before the timeout.' }
    Write-Event "Window $window appeared after $([int]$clock.Elapsed.TotalSeconds)s"
    # Replay is committed during startup, before the socket opens; wait for the
    # durable history phase to settle instead of guessing a delay.
    $importClock = [Diagnostics.Stopwatch]::StartNew()
    $failedSince = $null
    while ($importClock.Elapsed.TotalSeconds -lt $ImportTimeoutSeconds) {
        if (Test-Path -LiteralPath $diagnosticsPath) {
            try {
                $state = Get-Content -LiteralPath $diagnosticsPath -Raw | ConvertFrom-Json
                $history = $state.history_sync
                if ($null -ne $history -and $history.phase -eq 'complete') { break }
                if ($null -ne $history -and $history.phase -eq 'failed') {
                    # The copy starts with the previous build's failure text; give
                    # the offline replay a bounded chance to replace it.
                    if ($null -eq $failedSince) { $failedSince = [datetime]::UtcNow }
                    elseif (([datetime]::UtcNow - $failedSince).TotalSeconds -gt 10) { break }
                }
                else { $failedSince = $null }
            } catch { }
        }
        if ($process.HasExited) { throw 'App exited while history replay was settling.' }
        Start-Sleep -Milliseconds 500
    }
    if ($null -eq $history) { throw 'No history diagnostics were written.' }
    Write-Event ("History phase={0} chats={1} messages={2} chunks={3} error={4}" -f $history.phase, $history.chats, $history.messages, $history.chunks, $history.error)
    # Let the chat list repaint with the replayed rows before capturing.
    Start-Sleep -Milliseconds 1500
    for ($attempt = 0; $attempt -lt 4; $attempt++) {
        try { [void][Microsoft.VisualBasic.Interaction]::AppActivate($process.Id) } catch { }
        [uint32]$foregroundPid = 0
        [uint32]$ownerPid = 0
        $foregroundThread = [WhatsrustRecovery.Native]::GetWindowThreadProcessId([WhatsrustRecovery.Native]::GetForegroundWindow(), [ref]$foregroundPid)
        $ownerThread = [WhatsrustRecovery.Native]::GetWindowThreadProcessId($window, [ref]$ownerPid)
        $attached = $false
        if ($foregroundThread -ne 0 -and $foregroundThread -ne $ownerThread) {
            $attached = [WhatsrustRecovery.Native]::AttachThreadInput($foregroundThread, $ownerThread, $true)
        }
        $null = [WhatsrustRecovery.Native]::ShowWindow($window, 9)
        $null = [WhatsrustRecovery.Native]::BringWindowToTop($window)
        $null = [WhatsrustRecovery.Native]::SetForegroundWindow($window)
        if ($attached) { $null = [WhatsrustRecovery.Native]::AttachThreadInput($foregroundThread, $ownerThread, $false) }
        Start-Sleep -Milliseconds 250
        if ([WhatsrustRecovery.Native]::GetForegroundWindow() -eq $window) { break }
    }
    $null = [WhatsrustRecovery.Native]::RedrawWindow($window, [IntPtr]::Zero, [IntPtr]::Zero, 0x0585)
    Start-Sleep -Milliseconds 600
    if ($ScrollTicks -ne 0) {
        # Move the real pointer into the chat list and inject real wheel events so
        # egui scrolls; then capture a page that contains named contacts.
        $null = [WhatsrustRecovery.Native]::SetCursorPos(240, 560)
        Start-Sleep -Milliseconds 300
        $direction = if ($ScrollTicks -gt 0) { -120 } else { 120 }
        for ($tick = 0; $tick -lt [math]::Abs($ScrollTicks); $tick++) {
            [WhatsrustRecovery.Native]::mouse_event(0x0800, 0, 0, $direction, [UIntPtr]::Zero)
            Start-Sleep -Milliseconds 90
        }
        Start-Sleep -Milliseconds 800
    }
    $rectangle = New-Object WhatsrustRecovery.Native+RECT
    if (-not [WhatsrustRecovery.Native]::GetWindowRect($window, [ref]$rectangle)) { throw 'GetWindowRect failed.' }
    $bounds = New-Object Drawing.Rectangle($rectangle.Left, $rectangle.Top, ($rectangle.Right - $rectangle.Left), ($rectangle.Bottom - $rectangle.Top))
    if ($bounds.Width -le 0 -or $bounds.Height -le 0) { throw 'The app window has no capture area.' }
    # PrintWindow renders the window itself, so the proof is the app even when
    # another window covers it or the window partly extends past the desktop.
    $bitmap = New-Object Drawing.Bitmap($bounds.Width, $bounds.Height)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $printed = $false
    try {
        $deviceContext = $graphics.GetHdc()
        $printed = [WhatsrustRecovery.Native]::PrintWindow($window, $deviceContext, 2)
        $graphics.ReleaseHdc($deviceContext)
        if ($printed) { $bitmap.Save($pngPath, [Drawing.Imaging.ImageFormat]::Png) }
    }
    finally {
        $graphics.Dispose(); $bitmap.Dispose()
    }
    if (-not $printed) { throw 'PrintWindow did not render the app window.' }
    $capture = [pscustomobject]@{ Path = $pngPath; Width = $bounds.Width; Height = $bounds.Height; Method = 'Win32 PrintWindow(PW_RENDERFULLCONTENT) of the verified app window'; CapturedUtc = [datetime]::UtcNow.ToString('o') }
    Write-Event "Captured window to $pngPath"
}
catch {
    $failure = $_.Exception.Message
    Write-Event "Failure: $failure"
}
finally {
    if ($null -ne $process -and -not $process.HasExited) {
        # Post to every visible titled window this process owns: the main handle
        # can change after an activation/resize.
        $script:closeHandles = New-Object System.Collections.ArrayList
        $script:closePid = $process.Id
        $closeCallback = [WhatsrustRecovery.Native+EnumProc]{
            param($handle, $value)
            [uint32]$ownerPid = 0
            [void][WhatsrustRecovery.Native]::GetWindowThreadProcessId($handle, [ref]$ownerPid)
            if ($ownerPid -eq $script:closePid -and [WhatsrustRecovery.Native]::IsWindowVisible($handle)) {
                $text = New-Object System.Text.StringBuilder 256
                [void][WhatsrustRecovery.Native]::GetWindowTextW($handle, $text, 256)
                if ($text.Length -gt 0) { [void]$script:closeHandles.Add($handle) }
            }
            return $true
        }
        [void][WhatsrustRecovery.Native]::EnumWindows($closeCallback, [IntPtr]::Zero)
        $null = $process.CloseMainWindow()
        $closeClock = [Diagnostics.Stopwatch]::StartNew()
        while (-not $process.HasExited -and $closeClock.Elapsed.TotalSeconds -lt $CloseTimeoutSeconds) {
            foreach ($handle in $script:closeHandles) {
                $null = [WhatsrustRecovery.Native]::PostMessage([IntPtr]$handle, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero)
            }
            $null = $process.WaitForExit(1000)
        }
        if (-not $process.HasExited) {
            Write-Event 'Graceful close timed out; stopping process.'
            $process.Kill()
            $null = $process.WaitForExit(5000)
        }
    }
    $exitCode = if ($null -ne $process) { $process.ExitCode } else { $null }
    Write-Event "App exit code: $exitCode"
    if ($null -ne $process) { $process.Dispose() }
    $sourceHashAfter = (Get-FileHash -LiteralPath (Join-Path $profilePath 'conversations.db') -Algorithm SHA256).Hash
    $summary = [ordered]@{
        SchemaVersion = 1
        Succeeded = ($null -eq $failure)
        Failure = $failure
        StartedUtc = $startedUtc.ToString('o')
        Executable = $executablePath
        SourceProfile = $profilePath
        SourceProfileSha256Before = $sourceHashBefore
        SourceProfileSha256After = $sourceHashAfter
        SourceProfileUntouched = ($sourceHashBefore -eq $sourceHashAfter)
        DataCopy = $dataPath
        Diagnostics = $diagnosticsPath
        HistoryAtCapture = $history
        Screenshot = $capture
        ExitCode = $exitCode
        Logs = [ordered]@{ Events = $eventPath; App = (Join-Path $dataPath 'whatsrust.log') }
        SummaryJson = $summaryPath
    }
    $summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
}
Write-Output "Summary: $summaryPath"
if ($null -ne $capture) { Write-Output "Screenshot: $pngPath" }
if ($failure) { throw $failure }
