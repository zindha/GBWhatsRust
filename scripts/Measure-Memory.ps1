#requires -Version 5.1
<#
.SYNOPSIS
Samples the live, observed Windows process tree, including startup and idle.
.DESCRIPTION
Launch with -Executable, or attach with -RootProcessId. -State is a manual
scenario label. A supplied -ReadyFile must report the corresponding JSON state;
otherwise readiness requires a visible window with a nonempty MainWindowTitle.
Dot-sourcing defines the shared helpers without launching or sampling anything.
#>
[CmdletBinding()]
param(
    [string]$Executable,
    [AllowEmptyCollection()][string[]]$Arguments = @(),
    [ValidateRange(0, 2147483647)][int]$RootProcessId = 0,
    [ValidateSet('qr-unlinked', 'linked-active')][string]$State,
    [string]$ReadyFile,
    [string]$OutputDirectory,
    [string]$WorkingDirectory,
    [ValidateRange(0, 86400)][double]$WarmupSeconds = 10,
    [ValidateRange(1, 86400)][double]$SampleSeconds = 30,
    [ValidateRange(100, 60000)][int]$SampleIntervalMs = 1000,
    [ValidateRange(1, 86400)][double]$ReadyTimeoutSeconds = 120,
    [ValidateRange(1, 300)][double]$CloseTimeoutSeconds = 10,
    [switch]$RequireForeground,
    [ValidateRange(0, 8192)][int]$WindowWidthPixels = 0,
    [ValidateRange(0, 8192)][int]$WindowHeightPixels = 0,
    [switch]$StopAttachedProcess
)

function ConvertTo-WrCommandLine {
    param([AllowEmptyCollection()][string[]]$Values)
    # Start-Process joins ArgumentList with spaces. Supply one correctly escaped
    # Windows command line, preserving empty values, embedded quotes and slashes.
    $quoted = foreach ($value in $Values) {
        $builder = New-Object System.Text.StringBuilder
        [void]$builder.Append('"')
        $slashes = 0
        foreach ($character in ([string]$value).ToCharArray()) {
            if ($character -eq '\') { $slashes++; continue }
            if ($character -eq '"') {
                [void]$builder.Append(('\' * (2 * $slashes + 1)))
            }
            elseif ($slashes) { [void]$builder.Append(('\' * $slashes)) }
            [void]$builder.Append($character)
            $slashes = 0
        }
        if ($slashes) { [void]$builder.Append(('\' * (2 * $slashes))) }
        [void]$builder.Append('"')
        $builder.ToString()
    }
    return ($quoted -join ' ')
}

function Resolve-WrExecutable {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { throw 'Specify -Executable or -RootProcessId.' }
    $command = Get-Command -Name $Path -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).ProviderPath
    }
    elseif ($null -ne $command) { $resolved = $command.Source }
    else { throw "Executable not found: $Path" }
    if ([IO.Path]::GetExtension($resolved) -ine '.exe') { throw 'Executable must be a Windows .exe file.' }
    return $resolved
}

function New-WrOutputDirectory {
    param([string]$Path, [string]$Kind)
    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = Join-Path (Split-Path -Parent $PSScriptRoot) ('artifacts\' + $Kind + '-' + [datetime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    }
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    # Never overwrite a run, diagnostics file, or user data directory.
    if (Test-Path -LiteralPath $full) { throw "Output directory must not already exist: $full" }
    [void](New-Item -ItemType Directory -Path $full -ErrorAction Stop)
    return $full
}

function Initialize-WrNative {
    if ($null -ne ('Whatsrust.ScriptNative' -as [type])) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace Whatsrust {
    public static class ScriptNative {
        [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr window);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out RECT rectangle);
        [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int command);
        [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr window);
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr insertAfter, int x, int y, int width, int height, uint flags);
        [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint first, uint second, bool attach);
        [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, out uint processId);
        [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    }
}
'@
}

function Set-WrForegroundWindow {
    param([IntPtr]$Handle)
    if ([Whatsrust.ScriptNative]::IsIconic($Handle)) { $null = [Whatsrust.ScriptNative]::ShowWindow($Handle, 9) }
    $null = [Whatsrust.ScriptNative]::SetForegroundWindow($Handle)
    if ([Whatsrust.ScriptNative]::GetForegroundWindow() -eq $Handle) { return $true }
    # A background PowerShell thread may need to join the current foreground
    # input queue briefly to perform real Win32 activation. Detach immediately;
    # capture/measurement still verifies actual foreground ownership afterward.
    $foreground = [Whatsrust.ScriptNative]::GetForegroundWindow()
    [uint32]$owner = 0
    $foregroundThread = [Whatsrust.ScriptNative]::GetWindowThreadProcessId($foreground, [ref]$owner)
    $currentThread = [Whatsrust.ScriptNative]::GetCurrentThreadId()
    $attached = $foregroundThread -ne 0 -and $foregroundThread -ne $currentThread -and
        [Whatsrust.ScriptNative]::AttachThreadInput($currentThread, $foregroundThread, $true)
    try {
        $null = [Whatsrust.ScriptNative]::BringWindowToTop($Handle)
        $null = [Whatsrust.ScriptNative]::SetForegroundWindow($Handle)
    }
    finally {
        if ($attached) { $null = [Whatsrust.ScriptNative]::AttachThreadInput($currentThread, $foregroundThread, $false) }
    }
    return [Whatsrust.ScriptNative]::GetForegroundWindow() -eq $Handle
}

function Set-WrWindowSize {
    param([IntPtr]$Handle, [int]$Width, [int]$Height)
    if ($Width -le 0 -or $Height -le 0) { throw 'Supply both positive physical window dimensions.' }
    if ([Whatsrust.ScriptNative]::IsIconic($Handle)) { $null = [Whatsrust.ScriptNative]::ShowWindow($Handle, 9) }
    # Real window positioning, not an image crop: retain z-order and activation.
    if (-not [Whatsrust.ScriptNative]::SetWindowPos($Handle, [IntPtr]::Zero, 20, 20, $Width, $Height, 0x14)) {
        throw 'Windows did not apply the requested measurement window size.'
    }
}

function New-WrIdentity {
    param($ProcessRecord)
    if ($null -eq $ProcessRecord.CreationDate) { return $null }
    $created = ([datetime]$ProcessRecord.CreationDate).ToUniversalTime()
    $created = $created.AddTicks(-($created.Ticks % 10))
    return [pscustomobject][ordered]@{
        Key = ('{0}:{1}' -f $ProcessRecord.ProcessId, $created.Ticks)
        ProcessId = [int]$ProcessRecord.ProcessId
        ParentProcessId = [int]$ProcessRecord.ParentProcessId
        Name = [string]$ProcessRecord.Name
        ExecutablePath = [string]$ProcessRecord.ExecutablePath
        CreationTimeUtc = $created
        IdentitySource = 'Win32_Process'
        ParentKey = $null
        Depth = 0
        FirstObservedUtc = $null
        LastObservedUtc = $null
        ExitTimeUtc = $null
    }
}

function ConvertTo-WrIdentityReport {
    param($Identity)
    if ($null -eq $Identity) { return $null }
    return [pscustomobject][ordered]@{
        Key = $Identity.Key; ProcessId = $Identity.ProcessId
        ParentProcessId = $Identity.ParentProcessId; ParentKey = $Identity.ParentKey
        Name = $Identity.Name; ExecutablePath = $Identity.ExecutablePath
        CreationTimeUtc = $Identity.CreationTimeUtc.ToString('o')
        IdentitySource = $Identity.IdentitySource; Depth = $Identity.Depth
        FirstObservedUtc = if ($null -ne $Identity.FirstObservedUtc) { $Identity.FirstObservedUtc.ToString('o') } else { $null }
        LastObservedUtc = if ($null -ne $Identity.LastObservedUtc) { $Identity.LastObservedUtc.ToString('o') } else { $null }
        ExitTimeUtc = if ($null -ne $Identity.ExitTimeUtc) { $Identity.ExitTimeUtc.ToString('o') } else { $null }
    }
}

function Get-WrSnapshot {
    # Do not query or persist command lines: they may contain credentials.
    $scanStartedUtc = [datetime]::UtcNow
    foreach ($record in (Get-CimInstance -ClassName Win32_Process -Property ProcessId, ParentProcessId, Name, ExecutablePath, CreationDate -OperationTimeoutSec 10 -ErrorAction Stop)) {
        if ($null -ne $record.CreationDate) {
            $identity = New-WrIdentity $record
            # Lower bound on an observed lifetime, not scan completion time:
            # the process could exit and its PID be reused during a slow scan.
            $identity.LastObservedUtc = if ($identity.CreationTimeUtc -gt $scanStartedUtc) { $identity.CreationTimeUtc } else { $scanStartedUtc }
            $identity
        }
    }
}

function New-WrTracker {
    param($Root)
    $now = [datetime]::UtcNow
    $Root.FirstObservedUtc = $now
    if ($null -eq $Root.LastObservedUtc) { $Root.LastObservedUtc = $Root.CreationTimeUtc }
    return [pscustomobject]@{ Root = $Root; Known = @{ $Root.Key = $Root }; OwnedProcess = $null }
}

function Update-WrTree {
    param($Tracker, [AllowEmptyCollection()][object[]]$Snapshot, [datetime]$ObservedUtc)
    $ObservedUtc = $ObservedUtc.ToUniversalTime()
    $current = @{}
    foreach ($identity in $Snapshot) { $current[$identity.ProcessId] = $identity }
    if ($null -ne $Tracker.OwnedProcess) {
        try {
            if ($Tracker.OwnedProcess.HasExited) {
                $Tracker.Root.ExitTimeUtc = $Tracker.OwnedProcess.ExitTime.ToUniversalTime()
                $Tracker.Root.LastObservedUtc = $Tracker.Root.ExitTimeUtc
            }
        }
        catch { } # The previous proven lifetime bound remains safe.
    }
    # Existing identities survive root/parent exit. A different creation time
    # never inherits membership, even when its PID matches a former member.
    do {
        $added = $false
        foreach ($identity in $Snapshot) {
            if ($Tracker.Known.ContainsKey($identity.Key)) { continue }
            $parent = $current[$identity.ParentProcessId]
            if ($null -eq $parent -or -not $Tracker.Known.ContainsKey($parent.Key) -or $identity.CreationTimeUtc -lt $parent.CreationTimeUtc) {
                # A departed parent is usable only inside its proven lifetime.
                # This also disambiguates old orphans from a reused parent PID.
                $parent = $Tracker.Known.Values | Where-Object {
                    $_.ProcessId -eq $identity.ParentProcessId -and
                    $identity.CreationTimeUtc -ge $_.CreationTimeUtc -and
                    $identity.CreationTimeUtc -le $_.LastObservedUtc
                } | Sort-Object CreationTimeUtc -Descending | Select-Object -First 1
            }
            if ($null -ne $parent -and $Tracker.Known.ContainsKey($parent.Key)) {
                $identity.ParentKey = $parent.Key
                $identity.Depth = $Tracker.Known[$parent.Key].Depth + 1
                $identity.FirstObservedUtc = $ObservedUtc
                $Tracker.Known[$identity.Key] = $identity
                $added = $true
            }
        }
    } while ($added)
    foreach ($identity in $Snapshot) {
        if ($Tracker.Known.ContainsKey($identity.Key)) {
            $known = $Tracker.Known[$identity.Key]
            $bound = if ($null -ne $identity.LastObservedUtc) { $identity.LastObservedUtc } else { $ObservedUtc }
            if ($bound -gt $known.LastObservedUtc) { $known.LastObservedUtc = $bound }
            if (-not $known.ExecutablePath -and $identity.ExecutablePath) { $known.ExecutablePath = $identity.ExecutablePath }
            $known
        }
    }
}

function Get-WrVerifiedProcess {
    param($Identity)
    $process = $null
    try {
        $process = Get-Process -Id $Identity.ProcessId -ErrorAction Stop
        # Open and retain a handle before validating creation time and using the
        # process. Never terminate an unverified numeric PID via Stop-Process.
        $null = $process.Handle
        $start = $process.StartTime.ToUniversalTime()
        # CIM datetime has microsecond precision; GetProcessTimes has 100 ns.
        $difference = [math]::Abs(($start - $Identity.CreationTimeUtc).Ticks)
        if ($difference -ge 10 -or $process.HasExited) { $process.Dispose(); return $null }
        return $process
    }
    catch {
        if ($null -ne $process) { $process.Dispose() }
        return $null
    }
}

function Read-WrReadiness {
    param([string]$Path, [string]$ExpectedState, [Nullable[datetime]]$NotBeforeUtc = $null)
    $result = [ordered]@{
        Source = 'diagnostics-file'; Ready = $false; Exists = $false
        ValidJson = $false; State = $null; LastWriteTimeUtc = $null
        Fresh = $false; ExpectedState = $ExpectedState; Issue = 'not-created'
    }
    try {
        $file = Get-Item -LiteralPath $Path -ErrorAction Stop
        $result.Exists = $true
        $result.LastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
        $result.Fresh = ($null -eq $NotBeforeUtc -or $file.LastWriteTimeUtc -ge $NotBeforeUtc)
        if (-not $result.Fresh) { $result.Issue = 'stale-before-launch'; return [pscustomobject]$result }
        if ($file.PSIsContainer -or $file.Length -gt 1048576) { $result.Issue = 'not-a-small-json-file'; return [pscustomobject]$result }
        $data = [IO.File]::ReadAllText($file.FullName) | ConvertFrom-Json -ErrorAction Stop
        $result.ValidJson = $true
        $stateProperty = if ($null -ne $data) { $data.PSObject.Properties['state'] } else { $null }
        # An allowlist is deliberate: no unknown state strings, QR data, account
        # IDs, or other JSON fields are ever copied into the report.
        if ($null -ne $stateProperty -and $stateProperty.Value -is [string] -and
            @('awaiting_qr', 'connected') -ccontains $stateProperty.Value) {
            $result.State = $stateProperty.Value
            $result.Ready = ([string]::IsNullOrEmpty($ExpectedState) -or $result.State -ceq $ExpectedState)
            $result.Issue = if ($result.Ready) { $null } else { 'state-does-not-match-manual-label' }
        }
        else { $result.Issue = 'not-a-recognized-ready-state' }
    }
    catch { $result.Issue = if ($result.Exists) { 'unreadable-or-incomplete-json' } else { 'not-created-or-unreadable' } }
    return [pscustomobject]$result
}

function Get-WrWindow {
    param([AllowEmptyCollection()][object[]]$Identities)
    foreach ($identity in ($Identities | Sort-Object Depth, ProcessId)) {
        $process = Get-WrVerifiedProcess $identity
        if ($null -eq $process) { continue }
        try {
            $process.Refresh()
            $handle = $process.MainWindowHandle
            if ($handle -ne [IntPtr]::Zero -and -not [string]::IsNullOrWhiteSpace($process.MainWindowTitle) -and
                [Whatsrust.ScriptNative]::IsWindowVisible($handle)) {
                [uint32]$ownerId = 0
                $null = [Whatsrust.ScriptNative]::GetWindowThreadProcessId($handle, [ref]$ownerId)
                if ($ownerId -eq $identity.ProcessId) {
                    # Do not persist a potentially account-specific window title.
                    return [pscustomobject]@{ Handle = $handle.ToInt64(); ProcessKey = $identity.Key; ProcessId = $identity.ProcessId; HasNonemptyTitle = $true; Visible = $true }
                }
            }
        }
        finally { $process.Dispose() }
    }
    return $null
}

function Get-WrStatistics {
    param([AllowEmptyCollection()][double[]]$Values)
    $sorted = @($Values | Sort-Object)
    $count = $sorted.Count
    if (-not $count) { return [pscustomobject]@{ Count = 0; Min = $null; Median = $null; P95 = $null; Max = $null } }
    $middle = [int][math]::Floor($count / 2)
    $median = if ($count % 2) { $sorted[$middle] } else { ($sorted[$middle - 1] + $sorted[$middle]) / 2 }
    return [pscustomobject]@{
        Count = $count; Min = $sorted[0]; Median = $median
        P95 = $sorted[[int][math]::Ceiling(0.95 * $count) - 1]; Max = $sorted[$count - 1]
    }
}

function Get-WrMetricSummary {
    param([AllowEmptyCollection()][object[]]$Rows)
    return [pscustomobject]@{
        SampleCount = $Rows.Count
        WorkingSetBytes = Get-WrStatistics @($Rows | ForEach-Object { [double]$_.WorkingSetBytes })
        PrivateBytes = Get-WrStatistics @($Rows | ForEach-Object { [double]$_.PrivateBytes })
        ProcessCount = Get-WrStatistics @($Rows | ForEach-Object { [double]$_.MeasuredProcessCount })
        WorkingSetPeakSample = $Rows | Sort-Object WorkingSetBytes -Descending | Select-Object -First 1
        PrivateBytesPeakSample = $Rows | Sort-Object PrivateBytes -Descending | Select-Object -First 1
    }
}

function Get-WrMachine {
    $os = Get-CimInstance -ClassName Win32_OperatingSystem -OperationTimeoutSec 10 -ErrorAction Stop
    return [pscustomobject]@{
        ComputerName = [Environment]::MachineName
        OsCaption = $os.Caption; OsVersion = $os.Version; OsBuildNumber = $os.BuildNumber
        OsArchitecture = $os.OSArchitecture
        TotalVisibleMemoryBytes = [long]$os.TotalVisibleMemorySize * 1024
        LogicalProcessorCount = [Environment]::ProcessorCount
        PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        Is64BitObserver = [Environment]::Is64BitProcess
    }
}

function Initialize-WrRoot {
    param($LaunchedProcess, [int]$AttachedId, [string]$ExpectedExecutable, $OwnedTracker = $null)
    if ($null -ne $LaunchedProcess) {
        $number = $LaunchedProcess.Id
        $start = $LaunchedProcess.StartTime.ToUniversalTime()
    }
    else { $number = $AttachedId; $start = $null }
    $snapshot = @(Get-WrSnapshot)
    $root = $snapshot | Where-Object { $_.ProcessId -eq $number } | Select-Object -First 1
    if ($null -eq $root -and $null -ne $OwnedTracker) {
        $live = @(Update-WrTree $OwnedTracker $snapshot ([datetime]::UtcNow))
        if ($live.Count) { return $OwnedTracker }
    }
    if ($null -eq $root) { throw 'Root process exited or its CIM creation identity could not be read; no owned descendant could be proven.' }
    if ($null -ne $start -and [math]::Abs(($root.CreationTimeUtc - $start).Ticks) -ge 10) { throw 'Root PID was reused before identity capture.' }
    if ($ExpectedExecutable -and (-not $root.ExecutablePath -or $root.ExecutablePath -ine $ExpectedExecutable)) {
        throw 'Root executable path does not match -Executable, or its path is inaccessible.'
    }
    $verified = Get-WrVerifiedProcess $root
    if ($null -eq $verified -and $null -eq $LaunchedProcess) { throw 'Root identity cannot be verified against a live process handle.' }
    if ($null -ne $verified) { $verified.Dispose() }
    $tracker = New-WrTracker $root
    $tracker.OwnedProcess = $LaunchedProcess
    $live = @(Update-WrTree $tracker $snapshot ([datetime]::UtcNow))
    if (-not $live.Count) { throw 'No live process in the initialized tree.' }
    return $tracker
}

function Close-WrTree {
    param($Tracker, $LaunchedProcess, [bool]$AllowStop, [double]$TimeoutSeconds)
    $result = [ordered]@{
        Status = 'not-requested'; Authorized = $AllowStop; CloseRequested = @()
        Forced = @(); Remaining = @(); Unverifiable = @(); DiscoveryErrors = 0; RootExitCode = $null
    }
    if (-not $AllowStop) { return [pscustomobject]$result }
    # Even if initial CIM discovery failed, retain the exact Start-Process
    # instance for cleanup. This fallback never targets an attached process.
    if ($null -eq $Tracker -and $null -ne $LaunchedProcess) {
        try {
            if (-not $LaunchedProcess.HasExited) {
                $fallback = New-WrIdentity ([pscustomobject]@{
                    ProcessId = $LaunchedProcess.Id; ParentProcessId = 0
                    Name = $LaunchedProcess.ProcessName; ExecutablePath = $null
                    CreationDate = $LaunchedProcess.StartTime
                })
                $fallback.IdentitySource = 'Start-Process-handle-fallback'
                $Tracker = New-WrTracker $fallback
                $Tracker.OwnedProcess = $LaunchedProcess
            }
        }
        catch { $result.DiscoveryErrors++ }
    }
    if ($null -eq $Tracker) {
        $result.Status = if ($result.DiscoveryErrors) { 'cleanup-unverified' } else { 'already-exited' }
        return [pscustomobject]$result
    }
    $sent = @{}
    $forced = @{}
    $unverifiable = @{}
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $forceStarted = $null
    $everLive = $false
    do {
        $current = $null
        try {
            $snapshot = @(Get-WrSnapshot)
            $current = @{}
            foreach ($identity in $snapshot) { $current[$identity.Key] = $identity }
            $null = @(Update-WrTree $Tracker $snapshot ([datetime]::UtcNow))
        }
        catch { $result.DiscoveryErrors++ }
        $remaining = New-Object 'System.Collections.Generic.List[string]'
        $force = $timer.Elapsed.TotalSeconds -ge $TimeoutSeconds
        if ($force -and $null -eq $forceStarted) { $forceStarted = $timer.Elapsed.TotalSeconds }
        foreach ($identity in @($Tracker.Known.Values | Sort-Object Depth -Descending)) {
            if ($null -ne $current -and -not $current.ContainsKey($identity.Key)) { $unverifiable.Remove($identity.Key); continue }
            $process = Get-WrVerifiedProcess $identity
            if ($null -eq $process) {
                $unverifiable[$identity.Key] = $true
                [void]$remaining.Add($identity.Key)
                continue
            }
            $unverifiable.Remove($identity.Key)
            try {
                $everLive = $true
                [void]$remaining.Add($identity.Key)
                if (-not $force -and -not $sent.ContainsKey($identity.Key)) {
                    $process.Refresh()
                    if ($process.CloseMainWindow()) { $sent[$identity.Key] = $true }
                }
                if ($force) { $process.Kill(); $forced[$identity.Key] = $true }
            }
            catch { } # The next identity-verified snapshot distinguishes races from survivors.
            finally { $process.Dispose() }
        }
        $result.Remaining = @($remaining.ToArray())
        if (-not $remaining.Count) { break }
        if ($null -ne $forceStarted -and ($timer.Elapsed.TotalSeconds - $forceStarted) -ge 5) { break }
        Start-Sleep -Milliseconds 200
    } while ($true)
    $result.CloseRequested = @($sent.Keys | Sort-Object)
    $result.Forced = @($forced.Keys | Sort-Object)
    $result.Unverifiable = @($unverifiable.Keys | Sort-Object)
    $result.Status = if ($result.Remaining.Count) { 'cleanup-incomplete' }
        elseif ($forced.Count) { 'forced' }
        elseif ($everLive -and $sent.Count) { 'graceful' }
        else { 'already-exited' }
    if ($null -ne $LaunchedProcess) {
        try { if ($LaunchedProcess.WaitForExit(0)) { $result.RootExitCode = $LaunchedProcess.ExitCode } } catch { }
    }
    return [pscustomobject]$result
}

# Smoke-App.ps1 shares identity, readiness, argument quoting, and cleanup rules.
if ($MyInvocation.InvocationName -eq '.') { return }

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
if (-not $State) { throw 'Supply a manual -State label: qr-unlinked or linked-active.' }
if ($PSBoundParameters.ContainsKey('RootProcessId') -and $RootProcessId -lt 1) { throw '-RootProcessId must be a positive process ID.' }
if ($RootProcessId -and $Arguments.Count) { throw '-Arguments is only valid when launching -Executable.' }
if ($StopAttachedProcess -and -not $RootProcessId) { throw '-StopAttachedProcess requires -RootProcessId.' }
if (($WindowWidthPixels -gt 0) -ne ($WindowHeightPixels -gt 0)) { throw 'Supply both -WindowWidthPixels and -WindowHeightPixels.' }
if ($WindowWidthPixels -and -not $RequireForeground) { throw 'Explicit window dimensions require -RequireForeground.' }
if (-not $RootProcessId -or $Executable) { $Executable = Resolve-WrExecutable $Executable }
if ($WorkingDirectory) { $WorkingDirectory = (Resolve-Path -LiteralPath $WorkingDirectory -ErrorAction Stop).ProviderPath }
elseif ($Executable) { $WorkingDirectory = Split-Path -Parent $Executable }
if ($ReadyFile) { $ReadyFile = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ReadyFile) }
Initialize-WrNative
$dpiAware = [Whatsrust.ScriptNative]::SetProcessDPIAware()
$machine = Get-WrMachine
$output = New-WrOutputDirectory -Path $OutputDirectory -Kind 'memory'
$csvPath = Join-Path $output 'samples.csv'
$summaryPath = Join-Path $output 'summary.json'
$rows = New-Object 'System.Collections.Generic.List[object]'
$tracker = $null
$launched = $null
$failure = $null
$cleanup = $null
$ready = $null
$lastReady = $null
$readyAt = $null
$idleAt = $null
$measurementWindow = $null
$runStartUtc = [datetime]::UtcNow
$notBefore = if ($RootProcessId) { $null } else { $runStartUtc }
$clock = [Diagnostics.Stopwatch]::StartNew()
$expectedState = if ($State -eq 'qr-unlinked') { 'awaiting_qr' } else { 'connected' }
$criterion = if ($ReadyFile) { 'JSON state equals ' + $expectedState + '; launched runs require a fresh write; only allowlisted state metadata is retained.' }
    else { 'A verified tree member has a nonzero MainWindowHandle, IsWindowVisible=true, and nonempty MainWindowTitle. This proves UI visibility only; scenario/authentication is labeled manually.' }

try {
    if (-not $RootProcessId) {
        $launchOptions = @{ FilePath = $Executable; PassThru = $true; WorkingDirectory = $WorkingDirectory; ErrorAction = 'Stop' }
        if ($Arguments.Count) { $launchOptions.ArgumentList = ConvertTo-WrCommandLine $Arguments }
        $launched = Start-Process @launchOptions
        # Preserve an owned fallback before CIM initialization can fail.
        $null = $launched.Handle
        $fallbackRoot = New-WrIdentity ([pscustomobject]@{
            ProcessId = $launched.Id; ParentProcessId = 0; Name = $launched.ProcessName
            ExecutablePath = $Executable; CreationDate = $launched.StartTime
        })
        $fallbackRoot.IdentitySource = 'Start-Process-handle-fallback'
        $tracker = New-WrTracker $fallbackRoot
        $tracker.OwnedProcess = $launched
    }
    $tracker = Initialize-WrRoot -LaunchedProcess $launched -AttachedId $RootProcessId -ExpectedExecutable $Executable -OwnedTracker $tracker
    if (-not $Executable) { $Executable = $tracker.Root.ExecutablePath }
    $nextTick = $clock.Elapsed.TotalSeconds
    while ($true) {
        if ($null -ne $idleAt -and $clock.Elapsed.TotalSeconds -ge ($idleAt + $SampleSeconds)) { break }
        $sampleStarted = $clock.Elapsed.TotalSeconds
        $timestamp = [datetime]::UtcNow
        $phase = if ($null -eq $readyAt) { 'startup' } elseif ($sampleStarted -lt $idleAt) { 'warmup' } else { 'idle' }
        $live = @(Update-WrTree $tracker @(Get-WrSnapshot) ([datetime]::UtcNow))
        if (-not $live.Count) { throw 'The entire observed process tree exited before the measurement finished.' }
        [long]$workingSet = 0
        [long]$privateBytes = 0
        [long]$nativePeakWorkingSet = 0
        [long]$nativePeakCommit = 0
        $measured = New-Object 'System.Collections.Generic.List[string]'
        foreach ($identity in $live) {
            $process = Get-WrVerifiedProcess $identity
            if ($null -eq $process) { continue }
            try {
                $process.Refresh()
                $ws = $process.WorkingSet64
                $pb = $process.PrivateMemorySize64
                $peakWs = $process.PeakWorkingSet64
                $peakCommit = $process.PeakPagedMemorySize64
                if (-not $process.HasExited) {
                    $workingSet += $ws; $privateBytes += $pb
                    $nativePeakWorkingSet += $peakWs; $nativePeakCommit += $peakCommit
                    [void]$measured.Add($identity.Key)
                }
            }
            catch { } # Explicitly counted as incomplete, never silently a zero-byte process.
            finally { $process.Dispose() }
        }
        $row = [pscustomobject][ordered]@{
            Sample = $rows.Count; TimestampUtc = $timestamp.ToString('o')
            ElapsedSeconds = [math]::Round($sampleStarted, 6); Phase = $phase
            WorkingSetBytes = $workingSet; PrivateBytes = $privateBytes
            NativePeakWorkingSetSumBytes = $nativePeakWorkingSet
            NativePeakCommitSumBytes = $nativePeakCommit
            LiveProcessCount = $live.Count; MeasuredProcessCount = $measured.Count
            MissingProcessCount = $live.Count - $measured.Count
            Complete = ($live.Count -eq $measured.Count)
            AcquisitionMilliseconds = [math]::Round(($clock.Elapsed.TotalSeconds - $sampleStarted) * 1000, 3)
            ProcessKeys = ($measured.ToArray() -join ';')
            ReadinessSatisfied = $false
            WindowForeground = $null
            WindowWidthPixels = $null
            WindowHeightPixels = $null
        }
        if ($ReadyFile) {
            $lastReady = Read-WrReadiness -Path $ReadyFile -ExpectedState $expectedState -NotBeforeUtc $notBefore
        }
        else {
            $window = Get-WrWindow $live
            $lastReady = [pscustomobject]@{ Source = 'visible-titled-window'; Ready = ($null -ne $window); State = $null; Window = $window }
        }
        $row.ReadinessSatisfied = $lastReady.Ready
        if ($RequireForeground -and $lastReady.Ready) {
            $window = Get-WrWindow $live
            if ($null -eq $window) { throw 'Foreground measurement requires a verified visible app window.' }
            $handle = [IntPtr]$window.Handle
            if ($null -eq $measurementWindow) {
                if ($WindowWidthPixels) { Set-WrWindowSize $handle $WindowWidthPixels $WindowHeightPixels }
                $null = Set-WrForegroundWindow $handle
                Start-Sleep -Milliseconds 250
            }
            $rectangle = New-Object Whatsrust.ScriptNative+RECT
            if (-not [Whatsrust.ScriptNative]::GetWindowRect($handle, [ref]$rectangle)) { throw 'Could not read measurement window dimensions.' }
            $row.WindowWidthPixels = $rectangle.Right - $rectangle.Left
            $row.WindowHeightPixels = $rectangle.Bottom - $rectangle.Top
            $row.WindowForeground = ([Whatsrust.ScriptNative]::GetForegroundWindow() -eq $handle -and -not [Whatsrust.ScriptNative]::IsIconic($handle))
            if (-not $row.WindowForeground) { throw 'The app lost foreground during the measurement; the run is not a stable foreground scenario.' }
            if ($null -eq $measurementWindow) {
                $measurementWindow = [pscustomobject]@{ Handle = $window.Handle; WidthPixels = $row.WindowWidthPixels; HeightPixels = $row.WindowHeightPixels; FirstVerifiedUtc = [datetime]::UtcNow.ToString('o') }
            }
            elseif ($row.WindowWidthPixels -ne $measurementWindow.WidthPixels -or $row.WindowHeightPixels -ne $measurementWindow.HeightPixels) {
                throw 'The app window dimensions changed during the measurement.'
            }
        }
        [void]$rows.Add($row)
        # Flush each row so an interrupted run retains startup observations.
        $row | Export-Csv -LiteralPath $csvPath -Append -NoTypeInformation -Encoding UTF8
        if ($null -eq $readyAt -and $lastReady.Ready) {
            $readyAt = $clock.Elapsed.TotalSeconds
            $idleAt = $readyAt + $WarmupSeconds
            $ready = $lastReady
        }
        elseif ($null -ne $readyAt -and -not $lastReady.Ready) {
            throw 'Readiness was lost after the settle period began; the run cannot represent a stable labeled state.'
        }
        if ($null -eq $readyAt -and $clock.Elapsed.TotalSeconds -ge $ReadyTimeoutSeconds) { throw 'Readiness timed out; see LastReadiness in summary.json.' }
        $nextTick += $SampleIntervalMs / 1000.0
        # Do not produce catch-up bursts after a slow CIM scan.
        if ($nextTick -lt $clock.Elapsed.TotalSeconds) { $nextTick = $clock.Elapsed.TotalSeconds }
        $delay = [int][math]::Ceiling(($nextTick - $clock.Elapsed.TotalSeconds) * 1000)
        if ($delay -gt 0) { Start-Sleep -Milliseconds $delay }
    }
    $idleRows = @($rows | Where-Object { $_.Phase -eq 'idle' -and $_.Complete -and $_.ReadinessSatisfied })
    if (-not $idleRows.Count) { throw 'No complete idle samples were captured.' }
}
catch { $failure = $_.Exception.Message }
finally {
    try { $cleanup = Close-WrTree -Tracker $tracker -LaunchedProcess $launched -AllowStop ((-not $RootProcessId) -or $StopAttachedProcess.IsPresent) -TimeoutSeconds $CloseTimeoutSeconds }
    catch { $cleanup = [pscustomobject]@{ Status = 'cleanup-error'; Error = $_.Exception.Message } }
    if ($null -ne $launched) { $launched.Dispose() }
    if ($cleanup.Status -in @('cleanup-incomplete', 'cleanup-error', 'cleanup-unverified') -and -not $failure) { $failure = 'Process cleanup could not be verified.' }
    $complete = @($rows | Where-Object { $_.Complete })
    $idleRows = @($complete | Where-Object { $_.Phase -eq 'idle' -and $_.ReadinessSatisfied })
    $summary = [ordered]@{
        SchemaVersion = 1; Succeeded = ($null -eq $failure); Failure = $failure
        StartedUtc = $runStartUtc.ToString('o'); FinishedUtc = [datetime]::UtcNow.ToString('o')
        ScenarioLabel = $State; LaunchedByScript = (-not $RootProcessId)
        Root = if ($null -ne $tracker) { ConvertTo-WrIdentityReport $tracker.Root } else { $null }
        Executable = $Executable; ArgumentCount = $Arguments.Count; WorkingDirectory = $WorkingDirectory
        Machine = $machine
        Configuration = [ordered]@{ WarmupSeconds = $WarmupSeconds; SampleSeconds = $SampleSeconds; SampleIntervalMs = $SampleIntervalMs; ReadyTimeoutSeconds = $ReadyTimeoutSeconds; CloseTimeoutSeconds = $CloseTimeoutSeconds; CimOperationTimeoutSeconds = 10; RequireForeground = $RequireForeground.IsPresent; WindowWidthPixels = $WindowWidthPixels; WindowHeightPixels = $WindowHeightPixels; DpiAwarenessRequested = $dpiAware }
        MeasurementWindow = $measurementWindow
        ReadinessCriterion = $criterion; ReadyFile = $ReadyFile; Readiness = $ready; LastReadiness = $lastReady
        ReadinessCorrelation = if ($RootProcessId -and $ReadyFile) { 'Attached mode accepts the existing file; the caller must associate it with the selected process.' } elseif ($ReadyFile) { 'File must have been updated at or after launch; the caller must supply the path used by this app.' } else { 'Window ownership is checked against a verified tree identity.' }
        ReadyElapsedSeconds = $readyAt; IdleStartsElapsedSeconds = $idleAt
        PercentileMethod = 'Nearest rank: sorted[ceiling(0.95 * n) - 1]; median averages the two middle values for even n.'
        Units = 'bytes; 1 MiB = 1048576 bytes'
        StartupCoverage = if ($RootProcessId) { 'Attached run: startup before attachment is unavailable.' } else { 'Observed from the first post-launch CIM/memory snapshot; peaks before that snapshot may be missed.' }
        SamplingMethod = 'Each row sums live tree WorkingSet64 and PrivateMemorySize64 in one acquisition window, not sums of individual process peaks. Sequential OS reads are not atomic. Working set may double-count shared resident pages; private bytes are not resident memory.'
        TreeCoverage = 'CIM PID+CreationDate identities; known descendants remain tracked after parent exit. Processes and intermediate parents born/exited entirely between snapshots, and delegation to pre-existing brokers, cannot be discovered reliably.'
        CompleteSamples = $complete.Count; IncompleteSamples = $rows.Count - $complete.Count
        ObservedPeakIncludingPartialSamples = Get-WrMetricSummary ($rows.ToArray())
        PartialSamplePolicy = 'Partial row totals are lower bounds, retained in CSV and observed peaks. Idle/complete summaries exclude incomplete rows; inspect coverage before comparing runs.'
        CompleteSamplesOverall = Get-WrMetricSummary $complete
        NativeHighWatermarks = [ordered]@{
            WorkingSetSumBytes = $($complete | Measure-Object NativePeakWorkingSetSumBytes -Maximum | Select-Object -ExpandProperty Maximum)
            CommitSumBytes = $($complete | Measure-Object NativePeakCommitSumBytes -Maximum | Select-Object -ExpandProperty Maximum)
            Meaning = 'Windows per-process lifetime high-water marks (PeakWorkingSetSize and PeakPagefileUsage). Exact tree high-water marks only when the observed tree contains one process throughout; sums across multiple processes are conservative and are not simultaneous whole-tree peaks.'
        }
        Startup = Get-WrMetricSummary @($complete | Where-Object { $_.Phase -eq 'startup' })
        Warmup = Get-WrMetricSummary @($complete | Where-Object { $_.Phase -eq 'warmup' })
        Idle = Get-WrMetricSummary $idleRows
        Processes = if ($null -ne $tracker) { @($tracker.Known.Values | Sort-Object CreationTimeUtc, ProcessId | ForEach-Object { ConvertTo-WrIdentityReport $_ }) } else { @() }
        Cleanup = $cleanup; SamplesCsv = $csvPath; SummaryJson = $summaryPath
    }
    $summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
}
Write-Output "Summary: $summaryPath"
Write-Output "Samples: $csvPath"
if ($failure) { throw $failure }
