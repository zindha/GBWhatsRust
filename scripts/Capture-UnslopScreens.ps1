#requires -Version 5.1
<#
.SYNOPSIS
Captures the two screens a WhatsRust user lives in, at desktop and narrow widths.
Uses an isolated synthetic 7-chat fixture. Clears only this machine's dead proxy
endpoint in its own process. One app process is used for every capture so the
before and after sets differ only by the executable.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Executable,
    [Parameter(Mandatory = $true)][string]$FixtureProfile,
    [Parameter(Mandatory = $true)][string]$OutputDirectory,
    [ValidateRange(1, 8192)][int]$DesktopWidth = 1280,
    [ValidateRange(1, 8192)][int]$DesktopHeight = 800,
    [ValidateRange(1, 8192)][int]$NarrowWidth = 480,
    [ValidateRange(1, 8192)][int]$NarrowHeight = 800,
    [ValidateRange(1, 600)][double]$ReadyTimeoutSeconds = 120,
    [ValidateRange(1, 300)][double]$CloseTimeoutSeconds = 20
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
$helpers = New-Module -Name WhatsrustUnslopCaptureHelpers -ArgumentList (Join-Path $PSScriptRoot 'Measure-Memory.ps1') -ScriptBlock {
    param($Source)
    . $Source
    Export-ModuleMember -Function '*-Wr*'
}
Import-Module -ModuleInfo $helpers -Scope Local -DisableNameChecking
Add-Type -AssemblyName System.Drawing
Initialize-WrNative
Add-Type -Namespace WhatsrustUnslop -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, int data, System.UIntPtr extra);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr hWnd, out RECT rect);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetClientRect(System.IntPtr hWnd, out RECT rect);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool ClientToScreen(System.IntPtr hWnd, ref POINT point);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool IsWindowVisible(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool RedrawWindow(System.IntPtr hWnd, System.IntPtr rect, System.IntPtr region, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void keybd_event(byte virtualKey, byte scanCode, uint flags, System.UIntPtr extra);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr hWnd, out uint processId);
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern int GetWindowText(System.IntPtr hWnd, System.Text.StringBuilder text, int count);
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern System.IntPtr FindWindow(string className, string windowName);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetDpiForWindow(System.IntPtr hWnd);
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)] public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)] public struct POINT { public int X; public int Y; }
'@
$Executable = (Resolve-Path -LiteralPath $Executable).Path
$FixtureProfile = (Resolve-Path -LiteralPath $FixtureProfile).Path
if (-not (Test-Path -LiteralPath (Join-Path $FixtureProfile 'SYNTHETIC-FIXTURE.txt'))) {
    throw 'FixtureProfile must contain SYNTHETIC-FIXTURE.txt.'
}
if (Test-Path -LiteralPath $OutputDirectory) { throw "Output directory already exists: $OutputDirectory" }
[void](New-Item -ItemType Directory -Path $OutputDirectory)
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$data = Join-Path $OutputDirectory 'data'
[void](New-Item -ItemType Directory -Path $data)
Copy-Item -LiteralPath (Join-Path $FixtureProfile 'conversations.db') -Destination (Join-Path $data 'conversations.db')
Copy-Item -LiteralPath (Join-Path $FixtureProfile 'SYNTHETIC-FIXTURE.txt') -Destination (Join-Path $data 'SYNTHETIC-FIXTURE.txt')
$diagnostics = Join-Path $OutputDirectory 'diagnostics.json'
$log = Join-Path $OutputDirectory 'capture.log'
$summaryPath = Join-Path $OutputDirectory 'summary.json'
function Write-Event([string]$Message) {
    ('{0} {1}' -f [datetime]::UtcNow.ToString('o'), $Message) | Add-Content -LiteralPath $log -Encoding UTF8
}
function Read-State {
    try { return Get-Content -LiteralPath $diagnostics -Raw | ConvertFrom-Json } catch { return $null }
}
function Set-WindowFrame([int]$Width, [int]$Height) {
    $applied = [Whatsrust.ScriptNative]::SetWindowPos($window, [IntPtr](-1), 20, 20, $Width, $Height, 0x0040)
    Start-Sleep -Milliseconds 700
    if (-not $applied) { throw 'Windows did not apply the requested review window frame.' }
}
function Assert-Foreground {
    for ($attempt = 0; $attempt -lt 6; $attempt++) {
        $null = [Whatsrust.ScriptNative]::ShowWindow($window, 9)
        $focused = Set-WrForegroundWindow -Handle $window
        Start-Sleep -Milliseconds 300
        if ([WhatsrustUnslop.Native]::GetForegroundWindow() -eq $window) { return }
        Write-Event "Foreground attempt $attempt focused=$focused foreground=$([WhatsrustUnslop.Native]::GetForegroundWindow())"
    }
    throw 'The app window is not foreground; refusing to capture another window.'
}
function Get-WindowTitle([IntPtr]$Handle) {
    $text = New-Object System.Text.StringBuilder 256
    $null = [WhatsrustUnslop.Native]::GetWindowText($Handle, $text, $text.Capacity)
    return $text.ToString()
}
function Capture-Window([string]$Name) {
    Assert-Foreground
    $null = [WhatsrustUnslop.Native]::RedrawWindow($window, [IntPtr]::Zero, [IntPtr]::Zero, 0x0585)
    Start-Sleep -Milliseconds 500
    $client = New-Object WhatsrustUnslop.Native+RECT
    if (-not [WhatsrustUnslop.Native]::GetClientRect($window, [ref]$client)) { throw 'GetClientRect failed.' }
    $origin = New-Object WhatsrustUnslop.Native+POINT
    if (-not [WhatsrustUnslop.Native]::ClientToScreen($window, [ref]$origin)) { throw 'ClientToScreen failed.' }
    $bounds = New-Object Drawing.Rectangle($origin.X, $origin.Y, ($client.Right - $client.Left), ($client.Bottom - $client.Top))
    $owner = [uint32]0
    $null = [WhatsrustUnslop.Native]::GetWindowThreadProcessId($window, [ref]$owner)
    Write-Event "Capture $Name handle=$window title='$(Get-WindowTitle $window)' ownerPid=$owner foreground=$([WhatsrustUnslop.Native]::GetForegroundWindow()) bounds=$bounds"
    $bitmap = New-Object Drawing.Bitmap($bounds.Width, $bounds.Height)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.CopyFromScreen($bounds.Left, $bounds.Top, 0, 0, $bounds.Size)
        $path = Join-Path $OutputDirectory $Name
        $bitmap.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    }
    finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
    Write-Event "Captured $Name client area ($($bounds.Width)x$($bounds.Height))"
    return $path
}
function Click-Window([int]$X, [int]$Y) {
    Assert-Foreground
    $rect = New-Object WhatsrustUnslop.Native+RECT
    if (-not [WhatsrustUnslop.Native]::GetWindowRect($window, [ref]$rect)) { throw 'GetWindowRect failed.' }
    foreach ($attempt in 0..2) {
        $null = [WhatsrustUnslop.Native]::SetCursorPos(($rect.Left + $X), ($rect.Top + $Y))
        Start-Sleep -Milliseconds 200
        [WhatsrustUnslop.Native]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 80
        [WhatsrustUnslop.Native]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
        Start-Sleep -Milliseconds 900
        $state = Read-State
        if ($null -ne $state -and [int]$state.retained_messages -gt 0) { return $true }
    }
    return $false
}
function Send-Escape {
    Assert-Foreground
    [WhatsrustUnslop.Native]::keybd_event(0x1B, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [WhatsrustUnslop.Native]::keybd_event(0x1B, 0, 2, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 900
}
function Send-CtrlKey([byte]$VirtualKey) {
    Assert-Foreground
    [WhatsrustUnslop.Native]::keybd_event(0x11, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [WhatsrustUnslop.Native]::keybd_event($VirtualKey, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [WhatsrustUnslop.Native]::keybd_event($VirtualKey, 0, 2, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [WhatsrustUnslop.Native]::keybd_event(0x11, 0, 2, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 700
}
$process = $null
$window = [IntPtr]::Zero
$captures = [ordered]@{}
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
        $candidate = $process.MainWindowHandle
        if ($candidate -ne [IntPtr]::Zero -and
            [WhatsrustUnslop.Native]::IsWindowVisible($candidate) -and
            (Get-WindowTitle $candidate).Length -gt 0) {
            $window = $candidate
            break
        }
        Start-Sleep -Milliseconds 200
    }
    if ($window -eq [IntPtr]::Zero) { throw 'No visible window appeared.' }
    Write-Event "Window handle $window for pid $($process.Id); foreground $([WhatsrustUnslop.Native]::GetForegroundWindow())"
    while ($clock.Elapsed.TotalSeconds -lt $ReadyTimeoutSeconds) {
        $state = Read-State
        if ($null -ne $state -and $state.state -eq 'awaiting_qr') { break }
        Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 1200

    Set-WindowFrame $DesktopWidth $DesktopHeight
    Assert-Foreground
    $captures.desktop_initial = Capture-Window 'desktop-initial.png'
    $opened = $false
    foreach ($y in @(360, 330, 390, 300, 420, 260, 450)) {
        if (Click-Window 180 $y) { $opened = $true; break }
    }
    if (-not $opened) { throw 'No chat row opened in the desktop layout.' }
    Start-Sleep -Milliseconds 700
    $captures.desktop_conversation = Capture-Window 'desktop-conversation.png'

    Set-WindowFrame $NarrowWidth $NarrowHeight
    Start-Sleep -Milliseconds 500
    $captures.narrow_conversation = Capture-Window 'narrow-conversation.png'

    Send-Escape
    $captures.narrow_chat_list = Capture-Window 'narrow-chat-list.png'
    Send-CtrlKey 0x4B
    $captures.narrow_focus = Capture-Window 'narrow-focus.png'

    $opened = $false
    foreach ($y in @(360, 330, 390, 300, 420, 260, 450)) {
        if (Click-Window 100 $y) { $opened = $true; break }
    }
    if (-not $opened) { throw 'No chat row opened in the narrow layout.' }
    Start-Sleep -Milliseconds 700
    $captures.narrow_conversation_after_back = Capture-Window 'narrow-conversation-2.png'
}
catch {
    $failure = $_.Exception.Message
    Write-Event "Failure: $failure"
    if ($window -ne [IntPtr]::Zero) {
        try { $captures.failure = Capture-Window 'failure.png' } catch { Write-Event "Could not capture failure: $($_.Exception.Message)" }
    }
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
    $state = Read-State
    $dpi = if ($window -ne [IntPtr]::Zero) { [WhatsrustUnslop.Native]::GetDpiForWindow($window) } else { 0 }
    $summary = [ordered]@{
        Succeeded = ($null -eq $failure)
        Failure = $failure
        Executable = $Executable
        Fixture = $FixtureProfile
        DataCopy = $data
        Sizes = [ordered]@{ Desktop = "$DesktopWidth x $DesktopHeight"; Narrow = "$NarrowWidth x $NarrowHeight" }
        Dpi = $dpi
        Captures = $captures
        RetainedMessages = if ($null -ne $state) { [int]$state.retained_messages } else { $null }
        ExitCode = $exitCode
        Log = $log
    }
    $summary | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
    if ($null -ne $process) { $process.Dispose() }
}
if ($failure) { throw $failure }
$summaryPath
