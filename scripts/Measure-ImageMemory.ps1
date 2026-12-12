#requires -Version 5.1
<#
.SYNOPSIS
Interleaved paired memory runs: font-fallback package versus this image build.

Empty and seven-chat synthetic fixtures, QR-unlinked, 60 s settle plus 60 s idle
at 1 Hz, foreground 1280x800. Baseline and candidate alternate so shared machine
load affects both. Each run gets its own copied profile.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$BaselineExecutable,
    [Parameter(Mandatory = $true)][string]$CandidateExecutable,
    [string]$SevenChatFixture = (Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts\image-fixture'),
    [string]$OutputDirectory,
    [ValidateRange(1, 10)][int]$Repeats = 2,
    [ValidateRange(1, 86400)][double]$WarmupSeconds = 60,
    [ValidateRange(1, 86400)][double]$SampleSeconds = 60,
    [switch]$RequireForeground
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$measure = Join-Path $PSScriptRoot 'Measure-Memory.ps1'
$baseline = (Resolve-Path -LiteralPath $BaselineExecutable).Path
$candidate = (Resolve-Path -LiteralPath $CandidateExecutable).Path
$fixture = (Resolve-Path -LiteralPath $SevenChatFixture).Path
foreach ($required in 'conversations.db', 'SYNTHETIC-FIXTURE.txt') {
    if (-not (Test-Path -LiteralPath (Join-Path $fixture $required))) {
        throw "Seven-chat fixture is missing $required"
    }
}
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $root ('artifacts\image-memory-' + [datetime]::UtcNow.ToString('yyyyMMddTHHmmssZ'))
}
if (Test-Path -LiteralPath $OutputDirectory) { throw "Output directory already exists: $OutputDirectory" }
[void](New-Item -ItemType Directory -Path $OutputDirectory)
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path

$scenarios = @(
    [pscustomobject]@{ Name = 'empty'; Fixture = $null },
    [pscustomobject]@{ Name = 'seven-chats'; Fixture = $fixture }
)
$candidates = @(
    [pscustomobject]@{ Name = 'font-fallback'; Executable = $baseline },
    [pscustomobject]@{ Name = 'image-inline'; Executable = $candidate }
)

$order = @()
for ($repeat = 1; $repeat -le $Repeats; $repeat++) {
    foreach ($scenario in $scenarios) {
        foreach ($candidate in $candidates) {
            $order += [pscustomobject]@{ Repeat = $repeat; Scenario = $scenario; Candidate = $candidate }
        }
    }
}
# Alternate candidate/baseline inside each scenario instead of always running
# the same executable first.
$order = @($order | Sort-Object @{ Expression = { $_.Repeat } }, @{ Expression = { $_.Scenario.Name } }, @{ Expression = { if ($_.Candidate.Name -eq 'image-inline') { 0 } else { 1 } } })

# The harness fails a run if another desktop window takes focus during the
# settle/idle window. This keeper re-asserts the app window every 300 ms so the
# measured scenario stays the intended stable foreground one. It is a separate
# process and is not part of the measured tree.
$stopFile = Join-Path $OutputDirectory 'stop-foreground-keeper'
$keeper = $null
if ($RequireForeground) {
if (Test-Path -LiteralPath $stopFile) { Remove-Item -LiteralPath $stopFile -Force }
$keeper = Start-Job -ArgumentList $stopFile -ScriptBlock {
    param($StopFile)
    Add-Type -Namespace WhatsrustKeep -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetForegroundWindow(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern System.IntPtr GetForegroundWindow();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(System.IntPtr hWnd, out uint pid);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool AttachThreadInput(uint attach, uint attachTo, bool doAttach);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr hWnd, int command);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool BringWindowToTop(System.IntPtr hWnd);
[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
'@
    while (-not (Test-Path -LiteralPath $StopFile)) {
        foreach ($name in @('whatsrust-native', 'WhatsRust')) {
            $apps = @(Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero })
            foreach ($app in $apps) {
                $handle = $app.MainWindowHandle
                if ([WhatsrustKeep.Native]::GetForegroundWindow() -eq $handle) { continue }
                [uint32]$owner = 0
                $foreground = [WhatsrustKeep.Native]::GetForegroundWindow()
                $foregroundThread = [WhatsrustKeep.Native]::GetWindowThreadProcessId($foreground, [ref]$owner)
                $currentThread = [WhatsrustKeep.Native]::GetCurrentThreadId()
                $attached = $foregroundThread -ne 0 -and $foregroundThread -ne $currentThread -and
                    [WhatsrustKeep.Native]::AttachThreadInput($currentThread, $foregroundThread, $true)
                try {
                    $null = [WhatsrustKeep.Native]::ShowWindow($handle, 9)
                    $null = [WhatsrustKeep.Native]::BringWindowToTop($handle)
                    $null = [WhatsrustKeep.Native]::SetForegroundWindow($handle)
                }
                finally {
                    if ($attached) { $null = [WhatsrustKeep.Native]::AttachThreadInput($currentThread, $foregroundThread, $false) }
                }
            }
        }
        Start-Sleep -Milliseconds 300
    }
}
}

$results = @()
try {
foreach ($run in $order) {
    $name = '{0}__{1}__run{2}' -f $run.Candidate.Name, $run.Scenario.Name, $run.Repeat
    $runDirectory = Join-Path $OutputDirectory $name
    $data = Join-Path $runDirectory 'profile'
    [void](New-Item -ItemType Directory -Path $data)
    if ($null -ne $run.Scenario.Fixture) {
        Copy-Item -LiteralPath (Join-Path $run.Scenario.Fixture 'conversations.db') -Destination (Join-Path $data 'conversations.db')
        Copy-Item -LiteralPath (Join-Path $run.Scenario.Fixture 'SYNTHETIC-FIXTURE.txt') -Destination (Join-Path $data 'SYNTHETIC-FIXTURE.txt')
    }
    $diagnostics = Join-Path $data 'diagnostics.json'
    $measureLog = Join-Path $runDirectory 'measure.log'
    $measureOutput = Join-Path $runDirectory 'measure'
    Write-Host "Starting $name"
    $measureParameters = @{
        Executable = $run.Candidate.Executable
        Arguments = @('--data-dir', $data, '--diagnostics-file', $diagnostics)
        ReadyFile = $diagnostics
        State = 'qr-unlinked'
        OutputDirectory = $measureOutput
        WarmupSeconds = $WarmupSeconds
        SampleSeconds = $SampleSeconds
        SampleIntervalMs = 1000
    }
    if ($RequireForeground) {
        $measureParameters.RequireForeground = $true
        $measureParameters.WindowWidthPixels = 1280
        $measureParameters.WindowHeightPixels = 800
    }
    & $measure @measureParameters *> $measureLog
    $summaryPath = Join-Path $measureOutput 'summary.json'
    if (-not (Test-Path -LiteralPath $summaryPath)) { throw "Measurement did not produce $summaryPath" }
    $summary = Get-Content -LiteralPath $summaryPath -Raw | ConvertFrom-Json
    $results += [pscustomobject]@{
        Name = $name
        Candidate = $run.Candidate.Name
        Scenario = $run.Scenario.Name
        Repeat = $run.Repeat
        Succeeded = $summary.Succeeded
        Failure = $summary.Failure
        CompleteSamples = $summary.CompleteSamples
        IncompleteSamples = $summary.IncompleteSamples
        PrivateMedian = $summary.Idle.PrivateBytes.Median
        PrivateP95 = $summary.Idle.PrivateBytes.P95
        WorkingMedian = $summary.Idle.WorkingSetBytes.Median
        WorkingP95 = $summary.Idle.WorkingSetBytes.P95
        ProcessMax = $summary.Idle.ProcessCount.Max
        StartupPrivateMax = $summary.Startup.PrivateBytes.Max
        StartupWorkingMax = $summary.Startup.WorkingSetBytes.Max
        Directory = $runDirectory
    }
    $results | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'runs.partial.json') -Encoding UTF8
}
}
finally {
    if ($null -ne $keeper) {
        Set-Content -LiteralPath $stopFile -Value 'stop' -Encoding ASCII
        Stop-Job -Job $keeper -ErrorAction SilentlyContinue
        Remove-Job -Job $keeper -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $stopFile -Force -ErrorAction SilentlyContinue
    }
}
$results | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'runs.json') -Encoding UTF8
$results | Select-Object Name, Succeeded, CompleteSamples, PrivateMedian, WorkingMedian | Format-Table -AutoSize
Write-Output $OutputDirectory
