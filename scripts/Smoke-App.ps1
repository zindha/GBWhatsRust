#requires -Version 5.1
<#
.SYNOPSIS
Launches the release GUI with isolated storage, captures its real window, closes it.
.DESCRIPTION
Requires an interactive unlocked Windows desktop. Never fabricates a GUI or
authentication. summary.json contains allowlisted diagnostics only. The PNG can
contain a real QR code and must be treated as sensitive.
#>
[CmdletBinding()]
param(
    [string]$Executable = (Join-Path $PSScriptRoot '..\target\release\whatsrust-native.exe'),
    [AllowEmptyCollection()][string[]]$Arguments = @(),
    [ValidateSet('qr-unlinked', 'linked-active')][string]$State = 'qr-unlinked',
    [string]$OutputDirectory,
    [string]$FixtureProfile,
    [ValidateRange(1, 86400)][double]$ReadyTimeoutSeconds = 120,
    [ValidateRange(0, 10000)][int]$CaptureDelayMs = 500,
    [ValidateRange(0, 8192)][int]$WindowWidthPixels = 0,
    [ValidateRange(0, 8192)][int]$WindowHeightPixels = 0,
    [ValidateRange(1, 300)][double]$CloseTimeoutSeconds = 10
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# Load the shared functions in their own scope: dot-sourcing the parameterized
# measurement script here would overwrite this script's parameter values.
$helpers = New-Module -Name WhatsrustScriptHelpers -ArgumentList (Join-Path $PSScriptRoot 'Measure-Memory.ps1') -ScriptBlock {
    param($Source)
    . $Source
    Export-ModuleMember -Function '*-Wr*'
}
Import-Module -ModuleInfo $helpers -Scope Local -DisableNameChecking
if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
if (($WindowWidthPixels -gt 0) -ne ($WindowHeightPixels -gt 0)) { throw 'Supply both -WindowWidthPixels and -WindowHeightPixels.' }
$Executable = Resolve-WrExecutable $Executable
foreach ($argument in $Arguments) {
    if ($argument -match '^--(data-dir|diagnostics-file)(=|$)') { throw 'Smoke-App owns --data-dir and --diagnostics-file to ensure isolation.' }
}
Initialize-WrNative
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
# Coordinates and pixels must use the same desktop DPI convention.
$dpiAware = [Whatsrust.ScriptNative]::SetProcessDPIAware()
$machine = Get-WrMachine
$output = New-WrOutputDirectory -Path $OutputDirectory -Kind 'smoke'
$dataPath = Join-Path $output 'data'
$diagnosticsPath = Join-Path $output 'diagnostics.json'
$stdoutPath = Join-Path $output 'stdout.log'
$stderrPath = Join-Path $output 'stderr.log'
$eventPath = Join-Path $output 'smoke.log'
$pngPath = Join-Path $output 'window.png'
$summaryPath = Join-Path $output 'summary.json'
[void](New-Item -ItemType Directory -Path $dataPath)
if ($FixtureProfile) {
    if (-not (Test-Path -LiteralPath (Join-Path $FixtureProfile 'SYNTHETIC-FIXTURE.txt'))) { throw 'FixtureProfile must identify a marked synthetic profile.' }
    if (Test-Path -LiteralPath (Join-Path $FixtureProfile 'session.db')) { throw 'Synthetic smoke input must not contain session keys.' }
    Copy-Item -LiteralPath (Join-Path $FixtureProfile 'conversations.db') -Destination (Join-Path $dataPath 'conversations.db')
    Copy-Item -LiteralPath (Join-Path $FixtureProfile 'SYNTHETIC-FIXTURE.txt') -Destination (Join-Path $dataPath 'SYNTHETIC-FIXTURE.txt')
}
$launchArguments = @('--data-dir', $dataPath, '--diagnostics-file', $diagnosticsPath) + $Arguments
$startedUtc = [datetime]::UtcNow
$clock = [Diagnostics.Stopwatch]::StartNew()
$expectedState = if ($State -eq 'qr-unlinked') { 'awaiting_qr' } else { 'connected' }
$tracker = $null
$launched = $null
$failure = $null
$cleanup = $null
$window = $null
$readiness = $null
$readinessAtCapture = $null
$readyReached = $false
$readinessTimedOut = $false
$capture = $null
function Write-WrSmokeEvent([string]$Message) {
    ('{0} {1}' -f [datetime]::UtcNow.ToString('o'), $Message) | Add-Content -LiteralPath $eventPath -Encoding UTF8
}

try {
    Write-WrSmokeEvent $(if ($FixtureProfile) { 'Launching GUI with an isolated synthetic history profile and no account/session keys.' } else { 'Launching GUI with an empty isolated data directory.' })
    $launched = Start-Process -FilePath $Executable -ArgumentList (ConvertTo-WrCommandLine $launchArguments) -WorkingDirectory (Split-Path -Parent $Executable) -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath -ErrorAction Stop
    $null = $launched.Handle
    $fallbackRoot = New-WrIdentity ([pscustomobject]@{
        ProcessId = $launched.Id; ParentProcessId = 0; Name = $launched.ProcessName
        ExecutablePath = $Executable; CreationDate = $launched.StartTime
    })
    $fallbackRoot.IdentitySource = 'Start-Process-handle-fallback'
    $tracker = New-WrTracker $fallbackRoot
    $tracker.OwnedProcess = $launched
    $tracker = Initialize-WrRoot -LaunchedProcess $launched -AttachedId 0 -ExpectedExecutable $Executable -OwnedTracker $tracker
    Write-WrSmokeEvent ('Root identity: ' + $tracker.Root.Key)
    while ($true) {
        $live = @(Update-WrTree $tracker @(Get-WrSnapshot) ([datetime]::UtcNow))
        if (-not $live.Count) { throw 'GUI tree exited before capture; inspect stdout.log and stderr.log.' }
        $window = Get-WrWindow $live
        $readiness = Read-WrReadiness -Path $diagnosticsPath -ExpectedState $expectedState -NotBeforeUtc $startedUtc
        if ($null -ne $window -and $readiness.Ready) { $readyReached = $true; break }
        if ($clock.Elapsed.TotalSeconds -ge $ReadyTimeoutSeconds) { $readinessTimedOut = $true; break }
        Start-Sleep -Milliseconds 250
    }
    if ($null -eq $window) { throw 'No visible, titled app window appeared before timeout; no PNG was fabricated.' }
    # A timeout still captures the actual window for diagnosis, but cannot pass.
    if ($CaptureDelayMs) { Start-Sleep -Milliseconds $CaptureDelayMs }
    $identity = $tracker.Known[$window.ProcessKey]
    $process = Get-WrVerifiedProcess $identity
    if ($null -eq $process) { throw 'Window owner exited or its PID was reused before capture.' }
    $bitmap = $null
    $graphics = $null
    try {
        $handle = [IntPtr]$window.Handle
        [uint32]$ownerId = 0
        $null = [Whatsrust.ScriptNative]::GetWindowThreadProcessId($handle, [ref]$ownerId)
        if ($ownerId -ne $identity.ProcessId -or -not [Whatsrust.ScriptNative]::IsWindowVisible($handle)) { throw 'The app window disappeared or changed ownership before capture.' }
        if ($WindowWidthPixels) { Set-WrWindowSize $handle $WindowWidthPixels $WindowHeightPixels }
        $null = Set-WrForegroundWindow $handle
        Start-Sleep -Milliseconds 250
        if ([Whatsrust.ScriptNative]::GetForegroundWindow() -ne $handle) { throw 'Windows did not foreground the app; refusing to label an occluding window as the app screenshot.' }
        $rectangle = New-Object Whatsrust.ScriptNative+RECT
        if (-not [Whatsrust.ScriptNative]::GetWindowRect($handle, [ref]$rectangle)) { throw 'GetWindowRect failed.' }
        $bounds = New-Object Drawing.Rectangle($rectangle.Left, $rectangle.Top, ($rectangle.Right - $rectangle.Left), ($rectangle.Bottom - $rectangle.Top))
        $desktop = [Windows.Forms.SystemInformation]::VirtualScreen
        $visibleBounds = [Drawing.Rectangle]::Intersect($bounds, $desktop)
        if ($bounds.Width -le 0 -or $bounds.Height -le 0 -or $visibleBounds.Width -le 0 -or $visibleBounds.Height -le 0) { throw 'The app window has no capturable on-screen area.' }
        if ($visibleBounds -ne $bounds) { throw 'The app window is partially off-screen; move it fully on-screen and rerun.' }
        $bitmap = New-Object Drawing.Bitmap($bounds.Width, $bounds.Height)
        $graphics = [Drawing.Graphics]::FromImage($bitmap)
        $graphics.CopyFromScreen($bounds.Left, $bounds.Top, 0, 0, $bounds.Size, [Drawing.CopyPixelOperation]::SourceCopy)
        # Catch an obvious desktop switch or close during CopyFromScreen.
        if ($process.HasExited -or [Whatsrust.ScriptNative]::GetForegroundWindow() -ne $handle) { throw 'The window lost foreground or exited during capture.' }
        $bitmap.Save($pngPath, [Drawing.Imaging.ImageFormat]::Png)
        $capture = [pscustomobject]@{
            Path = $pngPath; CapturedUtc = [datetime]::UtcNow.ToString('o')
            Method = 'System.Drawing.Graphics.CopyFromScreen of the foreground Win32 GetWindowRect'
            Window = $window; Left = $bounds.Left; Top = $bounds.Top
            Width = $bounds.Width; Height = $bounds.Height; DpiAwarenessRequested = $dpiAware
        }
    }
    finally {
        if ($null -ne $graphics) { $graphics.Dispose() }
        if ($null -ne $bitmap) { $bitmap.Dispose() }
        $process.Dispose()
    }
    Write-WrSmokeEvent 'Captured the actual foreground GUI window to window.png (may contain sensitive QR/account data).'
    $readinessAtCapture = Read-WrReadiness -Path $diagnosticsPath -ExpectedState $expectedState -NotBeforeUtc $startedUtc
    if (-not $readyReached) { throw 'Readiness timed out; captured the actual window for diagnosis but this smoke run failed.' }
    if (-not $readinessAtCapture.Ready) { throw 'Readiness changed before capture completed; inspect the actual window.png.' }
}
catch {
    $failure = $_.Exception.Message
    Write-WrSmokeEvent ('Failure: ' + $failure)
}
finally {
    try { $cleanup = Close-WrTree -Tracker $tracker -LaunchedProcess $launched -AllowStop $true -TimeoutSeconds $CloseTimeoutSeconds }
    catch { $cleanup = [pscustomobject]@{ Status = 'cleanup-error'; Error = $_.Exception.Message } }
    if ($null -ne $launched) { $launched.Dispose() }
    Write-WrSmokeEvent ('Shutdown: ' + $cleanup.Status)
    if ($cleanup.Status -ne 'graceful' -and -not $failure) { $failure = 'Smoke requires a graceful close after WM_CLOSE; see Cleanup.' }
    if ($null -ne $cleanup.PSObject.Properties['RootExitCode'] -and $null -ne $cleanup.RootExitCode -and $cleanup.RootExitCode -ne 0 -and -not $failure) { $failure = 'The app returned a nonzero exit code.' }
    $summary = [ordered]@{
        SchemaVersion = 1; Succeeded = ($null -eq $failure); Failure = $failure
        StartedUtc = $startedUtc.ToString('o'); FinishedUtc = [datetime]::UtcNow.ToString('o')
        Executable = $Executable; ScenarioLabel = $State; Machine = $machine
        Root = if ($null -ne $tracker) { ConvertTo-WrIdentityReport $tracker.Root } else { $null }
        Processes = if ($null -ne $tracker) { @($tracker.Known.Values | Sort-Object CreationTimeUtc, ProcessId | ForEach-Object { ConvertTo-WrIdentityReport $_ }) } else { @() }
        DataDirectory = $dataPath; DiagnosticsFile = $diagnosticsPath
        ReadinessCriterion = ('A verified visible titled app window AND diagnostics JSON state equals ' + $expectedState + '.')
        Readiness = $readiness; ReadinessAtCapture = $readinessAtCapture; ReadyReached = $readyReached; ReadinessTimedOut = $readinessTimedOut
        ReadyTimeoutSeconds = $ReadyTimeoutSeconds; CaptureDelayMs = $CaptureDelayMs
        RequestedWindowSize = @{ WidthPixels = $WindowWidthPixels; HeightPixels = $WindowHeightPixels }
        Screenshot = $capture; Cleanup = $cleanup
        Logs = [ordered]@{ Events = $eventPath; Stdout = $stdoutPath; Stderr = $stderrPath }
        Privacy = 'Readiness copies only allowlisted state metadata. Screenshot, raw app-owned diagnostics, stdout/stderr, and isolated account storage may be sensitive; review before sharing.'
        SummaryJson = $summaryPath
    }
    $summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
}
Write-Output "Summary: $summaryPath"
if ($null -ne $capture) { Write-Output "Screenshot: $pngPath" }
Write-Output "Logs: $eventPath; $stdoutPath; $stderrPath"
if ($failure) { throw $failure }
