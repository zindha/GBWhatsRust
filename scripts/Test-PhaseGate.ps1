#requires -Version 5.1
<#
.SYNOPSIS
Runs one parity memory scenario and evaluates its recorded phase budgets.
.DESCRIPTION
qr-idle runs an isolated QR profile with the documented idle and startup gate.
active-workload measures a pre-linked isolated profile; perform the documented
workload during the visible 120-second warmup window. Evidence is retained.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$Executable,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^(phase)?[1-9][0-9]*$')]
    [string]$Phase,

    [ValidateRange(0.001, 8192)]
    [double]$BudgetMiB,

    [ValidateSet('baseline', 'history-fix')]
    [string]$IdleThresholdProfile = 'baseline',

    [ValidateRange(0.001, 8192)]
    [double]$WorkingSetThresholdMiB,

    [ValidateRange(0.001, 8192)]
    [double]$PrivateThresholdMiB,

    [ValidateSet('qr-idle', 'active-workload')]
    [string]$Scenario = 'qr-idle',

    # The Plus-based client has no --diagnostics-file; readiness is then the
    # visible titled window the sampling harness already supports.
    [switch]$WindowReadiness,

    [string]$ProfileDirectory,

    [ValidateRange(0.001, 8192)]
    [double]$ComparatorWorkingSetMiB,

    [ValidateRange(0.001, 8192)]
    [double]$ComparatorPrivateMiB,

    [string]$MultipleProcessesJustification
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Get-RequiredNumber {
    param(
        [Parameter(Mandatory = $true)]$Object,
        [Parameter(Mandatory = $true)][string]$Path
    )
    $value = $Object
    foreach ($part in $Path.Split('.')) {
        if ($null -eq $value) { throw "summary.json is missing numeric field '$Path'." }
        $property = $value.PSObject.Properties[$part]
        if ($null -eq $property) { throw "summary.json is missing numeric field '$Path'." }
        $value = $property.Value
    }
    $number = 0.0
    if ($null -eq $value -or $value -is [bool] -or -not ($value -is [ValueType]) -or
        -not [double]::TryParse([string]$value, [Globalization.NumberStyles]::Float,
            [Globalization.CultureInfo]::InvariantCulture, [ref]$number)) {
        throw "summary.json field '$Path' is not a finite number."
    }
    if ([double]::IsNaN($number) -or [double]::IsInfinity($number) -or $number -lt 0) {
        throw "summary.json field '$Path' must be finite and non-negative."
    }
    return [double]$number
}

function New-Check {
    param(
        [string]$Name,
        [double]$Actual,
        [double]$Limit,
        [string]$Unit,
        [bool]$Pass,
        [string]$Operator
    )
    $delta = $Actual - $Limit
    $percent = if ($Limit -ne 0) { ($delta / $Limit) * 100.0 } else { $null }
    return [pscustomobject][ordered]@{
        Name = $Name
        Actual = $Actual
        Limit = $Limit
        Unit = $Unit
        Operator = $Operator
        Delta = [math]::Round($delta, 6)
        DeltaPercent = if ($null -ne $percent) { [math]::Round($percent, 4) } else { $null }
        Status = if ($Pass) { 'PASS' } else { 'FAIL' }
    }
}

$bytesPerMiB = 1048576.0
$baselineWorkingSetMiB = 95.20703125 # 95.207 MiB; 99,831,808 B
$baselinePrivateMiB = 87.69921875 # 87.699 MiB; 91,959,296 B
$idleThresholdProfiles = @{
    baseline = [pscustomobject]@{ WorkingSet = $baselineWorkingSetMiB; Private = $baselinePrivateMiB }
    'history-fix' = [pscustomobject]@{ WorkingSet = 96.207; Private = 88.699 }
}
$defaultIdleThresholds = $idleThresholdProfiles[$IdleThresholdProfile]
$defaultWorkingSetThresholdMiB = if ($PSBoundParameters.ContainsKey('WorkingSetThresholdMiB')) { $WorkingSetThresholdMiB } else { $defaultIdleThresholds.WorkingSet }
$defaultPrivateThresholdMiB = if ($PSBoundParameters.ContainsKey('PrivateThresholdMiB')) { $PrivateThresholdMiB } else { $defaultIdleThresholds.Private }
$startupWorkingSetBudgetMiB = 120.0
$startupPrivateBudgetMiB = 100.0
$activeWorkingSetBudgetMiB = 140.0
$activePrivateBudgetMiB = 108.0

# Optional numbers may tighten the program gate, never silently re-baseline it.
# Keep the expired history-fix profile for a separately labelled comparison.
$wsLimit = [math]::Min($baselineWorkingSetMiB, $defaultWorkingSetThresholdMiB)
$privateLimit = [math]::Min($baselinePrivateMiB, $defaultPrivateThresholdMiB)
if ($PSBoundParameters.ContainsKey('BudgetMiB')) {
    $wsLimit = [math]::Min($wsLimit, $BudgetMiB)
    $privateLimit = [math]::Min($privateLimit, $BudgetMiB)
}
if ($PSBoundParameters.ContainsKey('ComparatorWorkingSetMiB')) {
    $wsLimit = [math]::Min($wsLimit, $ComparatorWorkingSetMiB)
}
if ($PSBoundParameters.ContainsKey('ComparatorPrivateMiB')) {
    $privateLimit = [math]::Min($privateLimit, $ComparatorPrivateMiB)
}
$Phase = $Phase.ToLowerInvariant()
if (-not $Phase.StartsWith('phase')) { $Phase = 'phase' + $Phase }

if ($Scenario -eq 'active-workload' -and [string]::IsNullOrWhiteSpace($ProfileDirectory)) {
    throw "-Scenario active-workload requires -ProfileDirectory for an isolated, already-linked test profile."
}
if ($Scenario -eq 'qr-idle' -and -not [string]::IsNullOrWhiteSpace($ProfileDirectory)) {
    throw "-ProfileDirectory is only valid with -Scenario active-workload."
}
if ($Scenario -eq 'active-workload' -and -not (Test-Path -LiteralPath $ProfileDirectory -PathType Container)) {
    throw "Linked test profile directory does not exist: $ProfileDirectory"
}

$resolvedExecutable = (Resolve-Path -LiteralPath $Executable -ErrorAction Stop).ProviderPath
if ([IO.Path]::GetExtension($resolvedExecutable) -ine '.exe') {
    throw '-Executable must identify a Windows .exe file.'
}
if (-not (Test-Path -LiteralPath $resolvedExecutable -PathType Leaf)) {
    throw '-Executable must identify a file, not a directory.'
}
$repoRoot = Split-Path -Parent $PSScriptRoot
$harness = Join-Path $PSScriptRoot 'Measure-Memory.ps1'
if (-not (Test-Path -LiteralPath $harness -PathType Leaf)) {
    throw "Existing memory harness was not found: $harness"
}

$phaseDirectory = Join-Path (Join-Path $repoRoot 'artifacts\parity') $Phase
if (-not (Test-Path -LiteralPath $phaseDirectory -PathType Container)) {
    [void](New-Item -ItemType Directory -Path $phaseDirectory -Force -ErrorAction Stop)
}
$runId = [datetime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$measurementDirectory = Join-Path $phaseDirectory ($Scenario + '-' + $runId)
$summaryPath = Join-Path $measurementDirectory 'summary.json'
$samplesPath = Join-Path $measurementDirectory 'samples.csv'
$gatePath = Join-Path $phaseDirectory 'gate.json'

$arguments = @()
$readyFile = $null
$state = 'qr-unlinked'
$warmupSeconds = 60
$sampleSeconds = 60
if ($Scenario -eq 'qr-idle') {
    $dataDirectory = Join-Path $phaseDirectory ('qr-profile-' + $runId)
    if ($WindowReadiness) {
        $arguments = @('--data-dir', $dataDirectory)
    }
    else {
        $readyFile = Join-Path $dataDirectory 'diagnostics.json'
        $arguments = @('--data-dir', $dataDirectory, '--diagnostics-file', $readyFile)
    }
}
else {
    $dataDirectory = (Resolve-Path -LiteralPath $ProfileDirectory -ErrorAction Stop).ProviderPath
    if ($WindowReadiness) {
        $arguments = @('--data-dir', $dataDirectory)
    }
    else {
        $readyFile = Join-Path $dataDirectory 'diagnostics.json'
        $arguments = @('--data-dir', $dataDirectory, '--diagnostics-file', $readyFile)
    }
    $state = 'linked-active'
    $warmupSeconds = 120
    $sampleSeconds = 30
}

$startedUtc = [datetime]::UtcNow
$harnessFailure = $null
try {
    $harnessArguments = @{
        Executable = $resolvedExecutable
        Arguments = $arguments
        ReadyFile = $readyFile
        State = $state
        WarmupSeconds = $warmupSeconds
        SampleSeconds = $sampleSeconds
        SampleIntervalMs = 1000
        OutputDirectory = $measurementDirectory
        RequireForeground = $true
        WindowWidthPixels = 1280
        WindowHeightPixels = 800
    }
    & $harness @harnessArguments | Out-Null
}
catch {
    $harnessFailure = $_.Exception.Message
}

$checks = New-Object 'System.Collections.Generic.List[object]'
$failures = New-Object 'System.Collections.Generic.List[string]'
$summary = $null
$startup = $null
$scenarioMetrics = $null
$incompleteSamples = $null
$idleProcessMaximum = $null
$observedProcessCount = $null
$historicalComparison = $null
$activeWorkloadStatus = if ($Scenario -eq 'active-workload') { 'not-evaluated' } else { 'separate active-workload run required' }

if (-not (Test-Path -LiteralPath $summaryPath -PathType Leaf)) {
    if ($harnessFailure) { [void]$failures.Add("Memory harness failed: $harnessFailure") }
    else { [void]$failures.Add('Memory harness did not produce summary.json.') }
}
else {
    try {
        $summary = [IO.File]::ReadAllText($summaryPath) | ConvertFrom-Json -ErrorAction Stop
        if ($null -eq $summary -or $summary -isnot [pscustomobject]) {
            throw 'Expected a non-null JSON object from the memory harness.'
        }
    }
    catch {
        [void]$failures.Add("Could not parse harness summary.json: $($_.Exception.Message)")
    }
}

if ($null -ne $summary) {
    try {
        if ((Get-RequiredNumber $summary 'SchemaVersion') -ne 1) { throw 'Unsupported summary.json schema.' }
        $successProperty = $summary.PSObject.Properties['Succeeded']
        if ($null -eq $successProperty -or $successProperty.Value -isnot [bool]) {
            throw "summary.json must contain a boolean 'Succeeded' field."
        }
        if (-not $summary.Succeeded) {
            $failureProperty = $summary.PSObject.Properties['Failure']
            $reason = if ($null -ne $failureProperty -and $failureProperty.Value) { [string]$failureProperty.Value } else { 'summary marks the run unsuccessful' }
            [void]$failures.Add("Memory harness failed: $reason")
        }
        if ($harnessFailure) { [void]$failures.Add("Memory harness returned an error: $harnessFailure") }
        if ($summary.ScenarioLabel -ne $state) {
            [void]$failures.Add("Expected scenario '$state' but summary reports '$($summary.ScenarioLabel)'.")
        }
        if ($summary.LaunchedByScript -isnot [bool] -or -not $summary.LaunchedByScript) {
            throw 'Startup evidence must come from a launched run, not attachment.'
        }
        if (-not (Test-Path -LiteralPath $samplesPath -PathType Leaf)) {
            throw 'Memory harness did not retain samples.csv.'
        }
        foreach ($setting in @(
            @{ Name = 'WarmupSeconds'; Expected = $warmupSeconds },
            @{ Name = 'SampleSeconds'; Expected = $sampleSeconds },
            @{ Name = 'SampleIntervalMs'; Expected = 1000 },
            @{ Name = 'WindowWidthPixels'; Expected = 1280 },
            @{ Name = 'WindowHeightPixels'; Expected = 800 }
        )) {
            if ((Get-RequiredNumber $summary ('Configuration.' + $setting.Name)) -ne $setting.Expected) {
                throw "Harness configuration '$($setting.Name)' does not match the gate procedure."
            }
        }
        if ($summary.Configuration.RequireForeground -isnot [bool] -or -not $summary.Configuration.RequireForeground -or
            (Get-RequiredNumber $summary 'MeasurementWindow.WidthPixels') -ne 1280 -or
            (Get-RequiredNumber $summary 'MeasurementWindow.HeightPixels') -ne 800) {
            throw 'A verified foreground 1280x800 measurement window is required.'
        }
        $incompleteSamples = Get-RequiredNumber $summary 'IncompleteSamples'
        if ($incompleteSamples -ne 0) {
            [void]$failures.Add("Found $incompleteSamples incomplete sample(s); zero are allowed.")
        }
        $startupCount = Get-RequiredNumber $summary 'Startup.SampleCount'
        if ($startupCount -lt 1) { throw 'No complete startup samples were recorded.' }
        $startup = [pscustomobject]@{
            WorkingSetPeakMiB = (Get-RequiredNumber $summary 'Startup.WorkingSetBytes.Max') / $bytesPerMiB
            PrivateBytesPeakMiB = (Get-RequiredNumber $summary 'Startup.PrivateBytes.Max') / $bytesPerMiB
        }
        $idleCount = Get-RequiredNumber $summary 'Idle.SampleCount'
        if ($idleCount -lt 1) { throw 'No complete idle samples were recorded.' }
        $warmupCount = Get-RequiredNumber $summary 'Warmup.SampleCount'
        if ($warmupCount -lt 1) { throw 'No complete warmup samples were recorded.' }
        if ($Scenario -eq 'qr-idle') {
            # Readiness may precede deferred allocations. Include the complete
            # 60-second settle interval in the QR startup resource ceiling.
            $startup.WorkingSetPeakMiB = [math]::Max($startup.WorkingSetPeakMiB, ((Get-RequiredNumber $summary 'Warmup.WorkingSetBytes.Max') / $bytesPerMiB))
            $startup.PrivateBytesPeakMiB = [math]::Max($startup.PrivateBytesPeakMiB, ((Get-RequiredNumber $summary 'Warmup.PrivateBytes.Max') / $bytesPerMiB))
        }
        $idleProcessMaximum = Get-RequiredNumber $summary 'CompleteSamplesOverall.ProcessCount.Max'
        if ($idleProcessMaximum -lt 1) { throw 'The measured process count must be positive.' }
        $observedProcessCount = @($summary.Processes).Count
        if ($observedProcessCount -lt 1) { throw 'The observed process identities are missing.' }
        if (($idleProcessMaximum -gt 1 -or $observedProcessCount -gt 1) -and
            [string]::IsNullOrWhiteSpace($MultipleProcessesJustification)) {
            [void]$failures.Add("Observed $observedProcessCount process identities; simultaneous maximum $idleProcessMaximum. One process is required unless -MultipleProcessesJustification is recorded.")
        }
        $startupWsPass = $startup.WorkingSetPeakMiB -le $startupWorkingSetBudgetMiB
        $startupPrivatePass = $startup.PrivateBytesPeakMiB -le $startupPrivateBudgetMiB
        [void]$checks.Add((New-Check 'Startup whole-tree WS sampled peak' $startup.WorkingSetPeakMiB $startupWorkingSetBudgetMiB 'MiB' $startupWsPass '<='))
        [void]$checks.Add((New-Check 'Startup whole-tree private sampled peak' $startup.PrivateBytesPeakMiB $startupPrivateBudgetMiB 'MiB' $startupPrivatePass '<='))
        if (-not $startupWsPass) {
            [void]$failures.Add(('Startup WS peak regressed by {0:N3} MiB ({1:N2}% over the {2:N0} MiB budget).' -f
                ($startup.WorkingSetPeakMiB - $startupWorkingSetBudgetMiB),
                (($startup.WorkingSetPeakMiB - $startupWorkingSetBudgetMiB) / $startupWorkingSetBudgetMiB * 100),
                $startupWorkingSetBudgetMiB))
        }
        if (-not $startupPrivatePass) {
            [void]$failures.Add(('Startup private peak regressed by {0:N3} MiB ({1:N2}% over the {2:N0} MiB budget).' -f
                ($startup.PrivateBytesPeakMiB - $startupPrivateBudgetMiB),
                (($startup.PrivateBytesPeakMiB - $startupPrivateBudgetMiB) / $startupPrivateBudgetMiB * 100),
                $startupPrivateBudgetMiB))
        }

        if ($Scenario -eq 'qr-idle') {
            $idleWsMiB = (Get-RequiredNumber $summary 'Idle.WorkingSetBytes.Median') / $bytesPerMiB
            $idlePrivateMiB = (Get-RequiredNumber $summary 'Idle.PrivateBytes.Median') / $bytesPerMiB
            $wsPass = $idleWsMiB -lt $wsLimit
            $privatePass = $idlePrivateMiB -lt $privateLimit
            [void]$checks.Add((New-Check 'QR-idle whole-tree WS median' $idleWsMiB $wsLimit 'MiB' $wsPass '<'))
            [void]$checks.Add((New-Check 'QR-idle whole-tree private median' $idlePrivateMiB $privateLimit 'MiB' $privatePass '<'))
            if (-not $wsPass) {
                [void]$failures.Add(('QR-idle WS median regressed by {0:N3} MiB ({1:N2}% over the {2:N3} MiB limit).' -f
                    ($idleWsMiB - $wsLimit), (($idleWsMiB - $wsLimit) / $wsLimit * 100), $wsLimit))
            }
            if (-not $privatePass) {
                [void]$failures.Add(('QR-idle private median regressed by {0:N3} MiB ({1:N2}% over the {2:N3} MiB limit).' -f
                    ($idlePrivateMiB - $privateLimit), (($idlePrivateMiB - $privateLimit) / $privateLimit * 100), $privateLimit))
            }
            if ($IdleThresholdProfile -eq 'history-fix') {
                $historicalComparison = [pscustomobject]@{
                    Purpose = 'Expired history-fix tolerance comparison only; does not relax the strict phase gate.'
                    WorkingSetLimitMiB = $defaultIdleThresholds.WorkingSet
                    PrivateLimitMiB = $defaultIdleThresholds.Private
                    WithinHistoricalTolerance = ($idleWsMiB -lt $defaultIdleThresholds.WorkingSet -and $idlePrivateMiB -lt $defaultIdleThresholds.Private)
                }
            }
        }
        else {
            $scenarioMetrics = [pscustomobject]@{
                WorkingSetPeakMiB = (Get-RequiredNumber $summary 'Warmup.WorkingSetBytes.Max') / $bytesPerMiB
                PrivateBytesPeakMiB = (Get-RequiredNumber $summary 'Warmup.PrivateBytes.Max') / $bytesPerMiB
            }
            $activeWsPass = $scenarioMetrics.WorkingSetPeakMiB -le $activeWorkingSetBudgetMiB
            $activePrivatePass = $scenarioMetrics.PrivateBytesPeakMiB -le $activePrivateBudgetMiB
            [void]$checks.Add((New-Check 'Active-workload whole-tree WS sampled peak' $scenarioMetrics.WorkingSetPeakMiB $activeWorkingSetBudgetMiB 'MiB' $activeWsPass '<='))
            [void]$checks.Add((New-Check 'Active-workload whole-tree private sampled peak' $scenarioMetrics.PrivateBytesPeakMiB $activePrivateBudgetMiB 'MiB' $activePrivatePass '<='))
            if (-not $activeWsPass) {
                [void]$failures.Add(('Active-workload WS peak regressed by {0:N3} MiB ({1:N2}% over the {2:N0} MiB budget).' -f
                    ($scenarioMetrics.WorkingSetPeakMiB - $activeWorkingSetBudgetMiB),
                    (($scenarioMetrics.WorkingSetPeakMiB - $activeWorkingSetBudgetMiB) / $activeWorkingSetBudgetMiB * 100),
                    $activeWorkingSetBudgetMiB))
            }
            if (-not $activePrivatePass) {
                [void]$failures.Add(('Active-workload private peak regressed by {0:N3} MiB ({1:N2}% over the {2:N0} MiB budget).' -f
                    ($scenarioMetrics.PrivateBytesPeakMiB - $activePrivateBudgetMiB),
                    (($scenarioMetrics.PrivateBytesPeakMiB - $activePrivateBudgetMiB) / $activePrivateBudgetMiB * 100),
                    $activePrivateBudgetMiB))
            }
            $activeWorkloadStatus = 'reviewer must confirm timed workload actions were performed'
        }
    }
    catch {
        [void]$failures.Add("Invalid or insufficient harness metrics: $($_.Exception.Message)")
    }
}

$passed = ($failures.Count -eq 0)
$record = [pscustomobject][ordered]@{
    RunId = $runId
    StartedUtc = $startedUtc.ToString('o')
    FinishedUtc = [datetime]::UtcNow.ToString('o')
    Phase = $Phase
    Scenario = $Scenario
    Status = if ($passed) { 'PASS' } else { 'FAIL' }
    Scope = 'Resource checks for this scenario only; not full memory, UX, feature or comparator acceptance.'
    Executable = $resolvedExecutable
    ExecutableSHA256 = (Get-FileHash -LiteralPath $resolvedExecutable -Algorithm SHA256).Hash
    SummaryJson = $summaryPath
    SamplesCsv = $samplesPath
    SampleCompleteness = [pscustomobject]@{ IncompleteSamples = $incompleteSamples; Required = 0 }
    StartupBudgetsMiB = [pscustomobject]@{ WorkingSetPeak = $startupWorkingSetBudgetMiB; PrivateBytesPeak = $startupPrivateBudgetMiB }
    StartupPeaksMiB = $startup
    IdleBudgetsMiB = [pscustomobject]@{
        WorkingSetMedian = if ($Scenario -eq 'qr-idle') { $wsLimit } else { $null }
        PrivateBytesMedian = if ($Scenario -eq 'qr-idle') { $privateLimit } else { $null }
    }
    IdleThresholdProfile = $IdleThresholdProfile
    HistoricalComparison = $historicalComparison
    ComparatorBudgetsMiB = [pscustomobject]@{
        WorkingSetMedian = if ($PSBoundParameters.ContainsKey('ComparatorWorkingSetMiB')) { $ComparatorWorkingSetMiB } else { $null }
        PrivateBytesMedian = if ($PSBoundParameters.ContainsKey('ComparatorPrivateMiB')) { $ComparatorPrivateMiB } else { $null }
    }
        PlusComparison = 'To measure on Windows; supplied comparator numbers require reviewer evidence.'
    ActiveWorkloadBudgetsMiB = [pscustomobject]@{ WorkingSetPeak = $activeWorkingSetBudgetMiB; PrivateBytesPeak = $activePrivateBudgetMiB }
    ActiveWorkloadPeaksMiB = $scenarioMetrics
    ActiveWorkloadStatus = $activeWorkloadStatus
    ProcessCountMaximum = $idleProcessMaximum
    ObservedProcessCount = $observedProcessCount
    MultipleProcessesJustification = $MultipleProcessesJustification
    Checks = @($checks.ToArray())
    Failures = @($failures.ToArray())
}

# Retain a self-contained verdict even if a damaged phase index cannot be
# appended. This does not overwrite the harness summary or any earlier run.
$runGatePath = Join-Path $phaseDirectory ('gate-run-' + $runId + '.json')
$record | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $runGatePath -Encoding UTF8

$existingRuns = @()
if (Test-Path -LiteralPath $gatePath -PathType Leaf) {
    try {
        $prior = [IO.File]::ReadAllText($gatePath) | ConvertFrom-Json -ErrorAction Stop
        if ($prior.SchemaVersion -ne 1 -or $prior.Phase -ne $Phase -or $null -eq $prior.Runs) {
            throw 'Existing gate.json has an unknown schema; it was left untouched.'
        }
        $existingRuns = @($prior.Runs)
    }
    catch {
        throw "Cannot append without replacing existing evidence at '$gatePath': $($_.Exception.Message)"
    }
}
$gateDocument = [pscustomobject][ordered]@{
    SchemaVersion = 1
    Phase = $Phase
    UpdatedUtc = [datetime]::UtcNow.ToString('o')
    Runs = @($existingRuns) + @($record)
}
$temporaryGatePath = Join-Path $phaseDirectory ('.gate-' + $runId + '.tmp')
$json = $gateDocument | ConvertTo-Json -Depth 10
[IO.File]::WriteAllText($temporaryGatePath, $json, (New-Object System.Text.UTF8Encoding($false)))
if (Test-Path -LiteralPath $gatePath -PathType Leaf) {
    $backupPath = Join-Path $phaseDirectory ('gate-previous-' + $runId + '.json')
    [IO.File]::Replace($temporaryGatePath, $gatePath, $backupPath)
}
else {
    [IO.File]::Move($temporaryGatePath, $gatePath)
}

Write-Output ("Phase gate {0}: {1} ({2})" -f $Phase, $record.Status, $Scenario)
Write-Output ("Evidence: {0}" -f $gatePath)
foreach ($check in $checks) {
    Write-Output ("{0} {1}: {2:N6} {3}; required {4} {5:N6} {3}; delta {6:+0.000000;-0.000000;0} {3} ({7:+0.00;-0.00;0}%)." -f $check.Status, $check.Name, $check.Actual, $check.Unit, $check.Operator, $check.Limit, $check.Delta, $check.DeltaPercent)
}
if (-not $passed) {
    foreach ($failure in $failures) { Write-Error -Message $failure -ErrorAction Continue }
    exit 1
}
if ($Scenario -eq 'qr-idle') {
    Write-Warning 'QR-idle/startup checks passed; the separate active-workload run and manual cache/UX reviews remain required for phase acceptance.'
}
elseif ($activeWorkloadStatus -ne 'not-evaluated') {
    Write-Warning 'Resource checks passed; reviewer confirmation that the timed workload was performed remains required.'
}
