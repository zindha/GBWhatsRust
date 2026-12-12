#requires -Version 5.1
<# Close the real packaged GUI mid-import; only accepts synthetic fixture profiles. #>
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Executable,
    [Parameter(Mandatory=$true)][string]$ProfileDirectory,
    [Parameter(Mandatory=$true)][string]$OutputDirectory
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not (Test-Path -LiteralPath (Join-Path $ProfileDirectory 'SYNTHETIC-FIXTURE.txt'))) { throw 'Only a marked synthetic profile is allowed.' }
if (Test-Path -LiteralPath $OutputDirectory) { throw 'Output directory already exists.' }
[void](New-Item -ItemType Directory -Path $OutputDirectory)
$helpers = New-Module -Name WhatsrustCloseResumeHelpers -ArgumentList (Join-Path $PSScriptRoot 'Measure-Memory.ps1') -ScriptBlock {
    param($Source)
    . $Source
    Export-ModuleMember -Function '*-Wr*'
}
Import-Module -ModuleInfo $helpers -Scope Local -DisableNameChecking
Initialize-WrNative
$diagnostics = Join-Path $OutputDirectory 'diagnostics.json'
$arguments = @('--data-dir', $ProfileDirectory, '--diagnostics-file', $diagnostics)
$process = $null
$tracker = $null
$failure = $null
$before = $null
$cleanup = $null
$clock = [Diagnostics.Stopwatch]::StartNew()
try {
    $process = Start-Process -FilePath $Executable -ArgumentList (ConvertTo-WrCommandLine $arguments) -PassThru
    $null = $process.Handle
    $tracker = Initialize-WrRoot -LaunchedProcess $process -AttachedId 0 -ExpectedExecutable $Executable
    while ($clock.Elapsed.TotalSeconds -lt 120) {
        if ($process.HasExited) { throw 'App exited before an import checkpoint could be observed.' }
        if (Test-Path -LiteralPath $diagnostics) {
            $current = Get-Content -LiteralPath $diagnostics -Raw | ConvertFrom-Json
            if ($current.history_sync.phase -eq 'syncing' -and $current.history_sync.messages -ge 800) {
                $before = $current
                break
            }
            if ($current.history_sync.phase -eq 'complete') { throw 'Import completed before this run could close it; interruption was not proven.' }
        }
        Start-Sleep -Milliseconds 50
    }
    if ($null -eq $before) { throw 'No partial import checkpoint was observed.' }
}
catch { $failure = $_.Exception.Message }
finally {
    if ($null -ne $process) {
        $cleanup = Close-WrTree -Tracker $tracker -LaunchedProcess $process -AllowStop $true -TimeoutSeconds 15
        $process.Dispose()
    }
    $report = [ordered]@{ Succeeded = ($null -eq $failure -and $cleanup.Status -eq 'graceful'); Failure = $failure
        BeforeClose = $before; Cleanup = $cleanup; ElapsedSeconds = $clock.Elapsed.TotalSeconds
        ProfileDirectory = $ProfileDirectory; Meaning = 'Real WM_CLOSE during a synthetic import; restart this same fixture profile to prove durable resume.' }
    $report | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Encoding UTF8
}
if (-not $report.Succeeded) { throw ('Mid-import close failed: ' + $failure) }
$report | ConvertTo-Json -Depth 12
