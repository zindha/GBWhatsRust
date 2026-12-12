# Windows measurement and GUI smoke scripts

Run from an interactive Windows desktop using Windows PowerShell 5.1 or newer.
The scripts do not build the application. The smoke default executable is
`target\release\whatsrust-native.exe`; build it separately first. `Smoke-App.ps1`
loads shared helpers from `Measure-Memory.ps1`, so keep both files together.

Run **one measurement at a time**. Do not overlap smoke, comparator, build, or
other benchmark activity with a measurement. Use the same machine, account,
display, network conditions, app workload, and timings for sequential comparisons.
Keep the selected scenario stable during the settle and idle periods. Do not
minimize the app, trim its working set, or induce GC between samples. Repeat runs
and retain every run's artifacts rather than selecting a favorable result.

## Memory measurement

`-State` is a required, manually chosen scenario label:

- `qr-unlinked`: an unlinked app showing its QR screen; diagnostic state
  must be `awaiting_qr` when `-ReadyFile` is supplied.
- `linked-active`: a genuinely linked, connected app in the chosen workload;
  diagnostic state must be `connected` when `-ReadyFile` is supplied. The
  default measurement is otherwise an idle sample; the label does not generate
  traffic or prove any particular chat workload.

For the native app, supply the same diagnostics path to its CLI and to
`-ReadyFile`. This example intentionally creates a new data directory rather
than accessing a personal session:

```powershell
$run = [guid]::NewGuid().ToString('N')
$data = Join-Path $env:LOCALAPPDATA "Whatsrust-measure\$run"
New-Item -ItemType Directory -Path $data | Out-Null
$diagnostics = Join-Path $data 'diagnostics.json'
& .\scripts\Measure-Memory.ps1 `
    -Executable .\target\release\whatsrust-native.exe `
    -Arguments @('--data-dir', $data, '--diagnostics-file', $diagnostics) `
    -ReadyFile $diagnostics -State qr-unlinked
```

To launch an arbitrary comparator without the native diagnostics interface:

```powershell
& .\scripts\Measure-Memory.ps1 `
    -Executable 'C:\Apps\Comparator\Comparator.exe' `
    -Arguments @('--profile', 'C:\Benchmark Profiles\comparator') `
    -State linked-active
```

Comparator arguments are examples; use the actual comparator's documented CLI.
Pass an array of individual, **unquoted** argument values from PowerShell; the
script handles Windows command-line quoting, including empty values and trailing
backslashes. It does not use a command shell. Executables with a nonstandard
argument parser may require their own argument conventions. Use `-WorkingDirectory`
when needed; launch defaults to the executable's directory.

Attach to the real existing comparator root by PID (find it in Task Manager's
Details view). This does not launch or close that app:

```powershell
& .\scripts\Measure-Memory.ps1 -RootProcessId 1234 -State linked-active
```

Replace `1234` with the actual PID. Optionally supply `-Executable` too: its
resolved path becomes an identity assertion on the attached process. `-Arguments`
is rejected in attached mode. `-StopAttachedProcess` explicitly authorizes
WM_CLOSE followed by forced cleanup of that attached observed tree; omit it to
leave all attached processes running. Attached runs cannot measure prior startup.

Readiness with `-ReadyFile` requires a complete small JSON object with the
matching top-level `state` string. Launched runs reject files last written before
launch. Attached runs may use an existing file; the caller is responsible for
associating that file with the selected process. Only recognized `state` values
and file/readiness metadata are copied to the summary: no QR payload or other
JSON properties. Unknown states and partially written JSON are retried.

Without `-ReadyFile`, the explicit readiness criterion is: an identity-verified
member of the observed tree has a nonzero `MainWindowHandle`,
`IsWindowVisible(handle)` is true, and `MainWindowTitle` is nonempty. This is UI
visibility only. It does not verify connection, authentication, or a rendered QR;
the operator must establish the manually labeled scenario. Window titles and
process command lines are not persisted. Headless comparators need `-ReadyFile`.
Readiness loss after the settle period starts fails the run.

Defaults are 120 seconds to become ready, **10 seconds settling after readiness**,
then **30 seconds idle sampling**, at a requested 1,000 ms interval:

```powershell
& .\scripts\Measure-Memory.ps1 -Executable 'C:\Apps\Comparator\Comparator.exe' `
    -State qr-unlinked -WarmupSeconds 10 -SampleSeconds 30 `
    -SampleIntervalMs 1000 -ReadyTimeoutSeconds 120 -CloseTimeoutSeconds 10
```

For a final foreground comparison, use
`-WarmupSeconds 60 -SampleSeconds 60 -SampleIntervalMs 1000 -RequireForeground`.
The optional `-RequireForeground`
foregrounds the verified window once at readiness, then fails if the window loses
foreground, is minimized, or changes dimensions. CSV rows record foreground state
and physical outer-window dimensions; `MeasurementWindow` records the initial
size. Match that size in the comparator before its settle period. Keep the desktop
unobstructed and do not interact with another window until sampling finishes.
Optionally add `-WindowWidthPixels 1280 -WindowHeightPixels 800` to position the
real window at (20,20) with that physical outer size before settling. Windows may
enforce an app's minimum size; the report records the actual result. Both scripts
accept these size flags, and memory sampling requires `-RequireForeground` with
them. This is useful when desktop DPI scaling makes an app's default window extend
beyond the screen. The smoke still checks that the entire real window is visible.

Sampling starts before readiness, so startup observations are retained. Every row
sums `Get-Process.WorkingSet64` and `PrivateMemorySize64` for the live discovered
tree **at that sampling interval**. Peaks are maxima of these tree totals, never
sums of individual processes' lifetime peaks. Reads are sequential rather than an
atomic OS-wide snapshot; CSV acquisition duration makes the sampling window
visible. Working set can double-count shared resident pages; private bytes are
private committed allocation, not resident RAM. These are different metrics.

Topology and executable identity come from `Get-CimInstance Win32_Process`
(`ProcessId`, `ParentProcessId`, `CreationDate`, `ExecutablePath`). PID plus UTC
creation time identifies a process; reads and shutdown verify a retained live
process handle's `StartTime`. Previously discovered descendants stay tracked
after root/parent exit. PID reuse does not grant a new process tree membership.
An orphan first seen after its parent departs is admitted only when its creation
time falls inside that parent's proven lifetime; an owned launcher's retained
handle can supply its exact exit time for this check. Unprovable handoffs fail
rather than including an unrelated process with a recycled PID.
Processes or intermediary parents that exist only between scans can be missed;
startup before the first post-launch scan can be missed too. Apps that delegate
to an already running broker may require attaching to the actual root instead.
This is an observed tree sampler, not a Job Object, ETW trace, or shared-page
deduplication measurement. Use an account that can read all target processes.

Each fresh output directory contains:

- `samples.csv`: startup/warmup/idle phase, timestamp, elapsed time, tree bytes,
  discovered/measured/missing process counts, completeness, acquisition duration,
  measured identity keys, and readiness status. Rows flush after each sample.
- `summary.json`: scenario label, root identity/path/creation time, observed
  processes, machine/OS/PowerShell details, UTC run times, settings, readiness,
  startup/warmup/overall peaks, idle median/p95/max, process-count statistics,
  peak rows, sample coverage, and shutdown outcome. P95 uses nearest rank;
  an even-sized median averages the two middle samples. Byte values are exact
  stored units; divide by 1,048,576 for MiB.

Partial samples are explicitly lower bounds and remain in CSV and observed peaks.
Idle and complete-sample statistics exclude incomplete rows; inspect missing
counts and sample coverage before comparing results. A run without a complete
idle sample fails. The default directory is a unique `artifacts\memory-*` under
the repository; `-OutputDirectory` may select a new directory, which must not
already exist. Invalid inputs fail before creating artifacts. Once a run starts,
failures still write a summary when possible, then throw so `powershell.exe -File`
returns a nonzero status. An early failure may have no CSV rows/file.

Cleanup runs in `finally`. For a launched tree, it sends `CloseMainWindow()`
(WM_CLOSE), waits up to `-CloseTimeoutSeconds`, then kills only surviving
identity-verified members of that owned observed tree, deepest first. It checks
for new descendants during cleanup. Outcomes include `graceful`, `forced`,
`already-exited`, `not-requested` (attached default), and `cleanup-incomplete`.
Unverified identities are never killed. Cleanup failures/survivors are reported;
hard termination of PowerShell or the machine can prevent `finally` from running.

## Actual GUI smoke capture

```powershell
& .\scripts\Smoke-App.ps1 `
    -Executable .\target\release\whatsrust-native.exe `
    -State qr-unlinked -ReadyTimeoutSeconds 120
```

The default creates a fresh `artifacts\smoke-*` directory with a fresh `data`
subdirectory and launches exactly that executable via `Start-Process` with
`--data-dir <absolute path> --diagnostics-file <absolute path>`. Neither CLI flag
may be overridden through `-Arguments`. No existing account storage is copied,
and no credentials or authentication state are fabricated. A `linked-active`
run requires the operator to link this fresh instance for real before timeout.

Smoke waits for both a verified visible titled window and the matching JSON
readiness state, then allows `-CaptureDelayMs` (default 500 ms) for rendering. It
foregrounds that actual window, uses Win32 `GetWindowRect`, and captures its screen
pixels with `System.Drawing.Graphics.CopyFromScreen` into `window.png`. On
readiness timeout, it still captures an existing actual window for diagnosis and
marks the run failed. If no window appears, no PNG is invented. A locked or
noninteractive desktop, failed foreground activation, or a partially off-screen
window fails capture. Keep the desktop unobstructed; screen capture is not proof
that every GPU-rendered pixel has finished rendering.

Smoke sends WM_CLOSE, waits, and reports the same safe forced fallback if needed.
Success requires the real readiness criterion, a captured PNG, graceful shutdown,
and a zero root exit code when available. A forced close fails smoke. Inspect
`summary.json`, `smoke.log`, `stdout.log`, `stderr.log`, and the actual PNG. Raw app
logs, app-owned `diagnostics.json`, isolated account data, and especially a PNG
showing a real QR/account are potentially sensitive: do not publish them without
review. Sanitizing the summary does not redact those app artifacts.

No live memory run, GUI capture, or authentication is implied by syntax/unit
validation. Validate the integrated release executable separately after its CLI
and diagnostic implementation exist, and coordinate exclusive benchmark time.

## Parity phase gate

Use `Test-PhaseGate.ps1` for each phase. It reuses `Measure-Memory.ps1`, saves
all harness output under `artifacts\parity\phaseN\`, and appends each result to
`gate.json` without discarding earlier runs. The QR-idle scenario checks the
strict WhatsRust 0.1.0 whole-tree WS/private median limits and startup peak
ceilings. The `active-workload` scenario uses an isolated, already-linked test
profile and checks the active warmup peaks; perform the documented timed UI
actions while the visible app is in its 120-second warmup. Both require complete
samples. See [the phase gate standard](../docs/parity/quality-gates.md) for the
exact budgets, optional comparator values, workload, UX checks, and reviewer
sign-off. A passing script run is not by itself phase acceptance: active-workload
and cache/UX/feature checks must also pass.

```powershell
& .\scripts\Test-PhaseGate.ps1 `
    -Executable (Resolve-Path -LiteralPath '.\dist\WhatsRust-0.1.0-windows-x64\WhatsRust\whatsrust-native.exe').Path `
    -Phase phase1
```

Replace the example baseline executable with the phase candidate before an
acceptance run. `-Phase 1` and `-Phase phase1` both write `phase1/`.
For the active scenario, add `-Scenario active-workload` and
`-ProfileDirectory 'C:\Path\To\Isolated\LinkedTestProfile'`. The profile must be
a test account. With a Plus-based executable lacking diagnostics support, add
`-WindowReadiness` and independently verify the labeled scenario.
`-BudgetMiB` adds a common idle ceiling and can only tighten the separate
baseline limits; `-ComparatorWorkingSetMiB` and `-ComparatorPrivateMiB` accept
later matched Windows comparator measurements. The historical `history-fix`
profile is recorded separately and cannot relax the current strict gate.
Exit 0 covers resource checks for the selected scenario; invalid evidence or
regression exits 1. The script does not build or delete evidence.
