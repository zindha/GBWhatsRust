# Parity quality gates

These gates are release criteria for each parity phase, not claims that all
ZapFast features are already implemented. Feature completion is checked against
the phase checklist and parity matrix as well as the runtime checks below.

## 1. Memory gate

### Facts and acceptance

The product requirement is that WhatsRust use **less RAM** than WhatsRust
0.1.0, ZapFast v0.21.3, and ZapFast Plus while gaining **all their features**.
Each phase verifies its declared feature slice; final parity requires the full
verified inventory, not merely a memory pass on an incomplete client.
The available Windows facts are:

| Measurement | Whole-tree working set (WS) median | Whole-tree private-bytes median | Conditions / status |
|---|---:|---:|---|
| WhatsRust 0.1.0 | 99,831,808 B (**95.207 MiB**) | 91,959,296 B (**87.699 MiB**) | QR-idle; 60 s settle + 60 s idle at 1 Hz; foreground 1280x800; 1 process. This is the strict idle baseline. |
| ZapFast v0.21.3 | 150,065,152 B (**143.113 MiB**) | 114,851,840 B (**109.531 MiB**) | Windows build with profile-isolation patch; recorded comparator result. |
| ZapFast Plus | 157,061,120–161,185,792 B (**149.8–153.7 MiB**) | 122,687,488–132,313,088 B (**117.0–126.2 MiB**) | Windows release build from pinned v0.24.0 source (`.migration/plus-source`, exe SHA-256 `C5EF8EDEE9E9EB4D86EAAD6DDA592ED1112E4EB45FC6E8C913F75207A4D16B48`), profile isolated via APPDATA redirection; three non-foreground QR-idle runs (20 s warmup + 10 s idle), 17 December 2026. Range across runs. |

MiB means 1,048,576 bytes. WS is resident working set and can include shared
pages; private bytes are private committed memory, not resident RAM. Keep both
metrics separate.

**Historical result (informational, not an acceptance decision):** the
2026-12-03 paired run of the `0.3.1-ui`
build at `artifacts/parity/ui-build-memory-20261203T032500Z`. It returned
`GATE pass=False`: working-set deltas +2.230 / +3.301 / +3.723 MiB (mean +3.085)
against the harness's +1 MiB mean and +3 MiB worst-pair limits. Its private
medians stayed below the harness's 93,007,872 B ceiling, which is itself above
this document's strict 91,959,296 B limit, and its working-set and private
medians were above the strict 99,831,808 B / 91,959,296 B baselines on every
pair. The paired harness's delta limits are not part of the strict thresholds
below. Later builds have separate results; see [project status](../status.md)
for the build-specific record. This document defines acceptance, not a verdict
on an unmeasured executable.

**Idle acceptance is strict:** every phase's QR-idle whole-tree WS median must
be **less than 95.20703125 MiB** (99,831,808 B), and its private-bytes median
must be **less than 87.69921875 MiB** (91,959,296 B). These are the exact
baseline-byte limits behind the rounded values above. Being below ZapFast
v0.21.3 alone is insufficient. Use the lower of each comparator's value and
the WhatsRust baseline as that metric's limit. ZapFast Plus was measured on
Windows in December 2026 (non-foreground; see the table above): its values
are higher than both the 0.1.0 baseline and ZapFast v0.21.3, so the strict
limits above are unchanged. `Test-PhaseGate.ps1` accepts optional
`-ComparatorWorkingSetMiB` and `-ComparatorPrivateMiB` values for this purpose.
A foreground matched-procedure Plus run is still outstanding before the Plus
comparison can be called fully matched.

### History-fix phase tolerance

**2026-12-01 — user-cleared for this phase only:** tolerate up to +1 MiB over
the 0.1.0 baseline. For this history-fix phase only, the QR-idle whole-tree
working-set median limit is **< 96.207 MiB** and the private-bytes median limit
is **< 88.699 MiB**. This
temporary exception does not change the baseline values above or relax the
zero-incomplete-samples, foreground, or process-count requirements.

The recorded composition evidence is a fixed AMD OpenGL driver cost of about
9.0 MiB and an executable image of about 7.2 MiB inside the process; chat data
adds only 0.18–0.66 MiB. Whole-tree working set varied from 65.5 to 96.1 MiB
across identical runs. The history-fix exception has expired for later phases.
`Test-PhaseGate.ps1` defaults to `baseline` (**95.207 / 87.699 MiB**).
The `history-fix` argument remains available to record a separate historical
comparison in `HistoricalComparison`; the current exit code and `Status`
always use the strict phase limits. Do not carry its tolerance forward.
Re-check the strict gate after any large feature addition.

Also required:

- **Zero incomplete samples** in the run (including startup/warmup); incomplete
  rows are lower bounds and cannot support an acceptance result.
- **One observed process** throughout the measured tree unless the reviewer
  records a concrete, phase-specific reason for more. The script requires
  `-MultipleProcessesJustification` when the simultaneous maximum in **any**
  interval, or the total count of observed process identities, exceeds one.
  A justification must name the process, trigger, lifetime, reason it is
  necessary, and evidence that it exits; it is reviewed, not an automatic
  exception to the feature or cache checks.
- No unbounded caches or retained histories. Every cache/queue/window has a
  documented limit and an exercised eviction/idle-release path.
- No per-message heap allocation in a steady rendering path; no eager
  image/video decoders and no resident FFmpeg processes when
  media is not being viewed. Initialize media/other large subsystems lazily and
  release or drop idle caches when practical.

### Additional phase budgets

These are initial **program ceilings**, not measurements of WhatsRust or either
comparator. The gate records startup automatically; active workload is measured
in a separate linked test run.

| Scenario | Whole-tree WS limit | Whole-tree private-bytes limit | Evaluation |
|---|---:|---:|---|
| Startup and settling sampled peak | **at most 120 MiB** (125,829,120 B) | **at most 100 MiB** (104,857,600 B) | Maximum of `Startup.*.Max` and `Warmup.*.Max` from a complete QR-idle run, so deferred initialization during settling cannot escape this budget. For an active run, startup alone uses this ceiling. |
| Active-workload sampled peak | **at most 140 MiB** (146,800,640 B) | **at most 108 MiB** (113,246,208 B) | `Warmup.*.Max` during the separate 120-second active run. These limits are policy caps, not matched startup/active comparator readings. |

These are sampled whole-tree peaks, not lifetime OS high-water marks or sums
of each process's independent maximum. Preserve the harness's startup/tree
coverage caveats: a process born and exited between scans, activity before the
first snapshot, and an already-running external broker can be missed. Record
these limits with the result; do not treat 1 Hz sampling as proof of an
instantaneous maximum. Neither startup nor active superiority over the
comparators is established until those workloads are measured on them too.

If a budget is exceeded, report the actual peak/median, budget, absolute delta
in MiB, and percent over budget. Do **not** accept the regression as a new
baseline without an explicit product decision. First investigate lazy
initialization, drop idle caches, bound collections and queues, remove
per-message steady-state allocations, and ensure decoders/FFmpeg are not
resident until media is opened. Preserve the failing run and its samples.

Use `delta MiB = (actual bytes - reference bytes) / 1,048,576` and
`delta % = 100 * (actual bytes - reference bytes) / reference bytes` for **each
metric separately**, relative both to the immutable 0.1.0 baseline and to the
previous phase's accepted result (retain that result even if it was lower).
Show signed deltas; positive means regression. Equality at a strict idle limit
fails even though its delta is zero. Example: 100,880,384 B WS is 96.20703125
MiB, **+1.000 MiB / +1.050%** against the 99,831,808 B baseline and fails.
Never average away a failed run or discard an inconvenient measurement.

### Repeatable active workload

Use the same isolated, linked Windows test profile, account, display, and
fixture set for each phase. Do not send messages in the memory workload. Put
the ten chat identifiers in order (labelled C01–C10), message counts, fixed
search term and expected result, and a media item's SHA-256/dimensions/file
size in `workload-manifest.json`. Use at least 100 retained text messages per
chat and one already-downloaded 1920x1080 JPEG of at most 2 MiB in C10. Record
the actual fixture hash, not an invented one. Disable automatic downloads and
background playback for this run so opening that item is the only media
workload. Do not change the data, settings or search term between builds.

The following is the test script to execute with keyboard input or a UI
automation runner. The memory harness **does not inject these actions**. Start
the clock when diagnostics first become `connected` (or when the operator
records readiness in window mode). During the 120-second `warmup` window:

1. **0–20 s:** switch through the same ten chats in the same recorded order,
   about two seconds per chat.
2. **20–40 s:** in the final chat, scroll up through at least 50 messages and
   back to the newest message.
3. **40–60 s:** search for the recorded fixed term, open a result, clear search,
   and return to the conversation.
4. **60–90 s:** open the fixed image, leave it visible for 20 seconds, then
   close the viewer.
5. **90–120 s:** repeat the ten-chat switch in the same order and leave the app
   on the designated final chat.

Capture `summary.json` and `samples.csv`; accept only complete samples. Use the
warmup whole-tree maxima for the active peak budget. Record any action that
could not be completed and fail the workload gate rather than silently
substituting another action or fixture. Save each action's actual UTC time
and success/failure in `workload-actions.csv` (or a screen recording plus an
action log). A low-memory run with no actions is **not** a workload pass.
Keep the viewer inside the app: a system player is a different scenario and
its root/processes must be measured explicitly before making a resource claim.
After closing media, retain the 30-second trailing sample and note whether
decoders/textures and transient caches were released. Bounded retention must
plateau when the sequence is repeated; monotonically growing memory fails the
cache review even when one run remains under the ceiling.

### Run commands and evidence

Run from the repository root in Windows PowerShell 5.1, with no other build,
smoke test, or memory measurement running. Use the already-built executable;
these commands do not build it. Each run creates a unique measurement folder
and retains all evidence under `artifacts/parity/phaseN/`.

QR-idle plus startup gate (the default scenario; the script creates a fresh,
isolated QR profile and does not pair it):

```powershell
$app = (Resolve-Path -LiteralPath '.\dist\WhatsRust-0.1.0-windows-x64\WhatsRust\whatsrust-native.exe').Path
& 'D:\Projects\Whatsrust\scripts\Test-PhaseGate.ps1' -Executable $app -Phase 1
```

The path above is the existing baseline package and demonstrates the command.
For phase acceptance, set `$app` to the **candidate phase executable**, and
record its SHA-256. Measuring the unchanged 0.1.0 baseline is expected to fail
the strict less-than test if it reproduces exactly. `-Phase 1` and
`-Phase phase1` both use `artifacts/parity/phase1/`.

Run the active-workload gate against an isolated profile already linked to a
test account. Never point this at a personal profile. During the script's
120-second warmup, carry out the timed workload above:

```powershell
$testProfile = 'C:\Path\To\Isolated\LinkedTestProfile'
& .\scripts\Test-PhaseGate.ps1 `
    -Executable $app `
    -Phase phase1 `
    -Scenario active-workload `
    -ProfileDirectory $testProfile
```

The script invokes `scripts/Measure-Memory.ps1` with 60 s settle + 60 s idle
for `qr-idle`, or a 120 s warmup + 30 s trailing sample for `active-workload`,
at 1 Hz, in a foreground 1280x800 window. The active profile must write a fresh
`diagnostics.json` reporting `connected`. For the newer Plus-based application
without that CLI flag, add `-WindowReadiness`. This uses the existing harness's
verified visible/titled window check and omits `--diagnostics-file`; the
reviewer must independently confirm QR-unlinked or genuinely connected state.
Visibility alone does not prove either state.

Paths are passed as PowerShell arguments (not assembled shell text), so spaces
are supported. `-BudgetMiB <number>` supplies a common additional idle ceiling;
each metric still uses the lower of that value and its immutable baseline.
`-WorkingSetThresholdMiB`, `-PrivateThresholdMiB`, and optional comparator
parameters may also tighten the corresponding limit. None permits a higher
result to pass the strict gate. Supply **both** comparator values after
measuring Plus on Windows:

```powershell
# Set these variables from the matched Windows comparator summary first.
& .\scripts\Test-PhaseGate.ps1 -Executable $app -Phase 1 `
    -ComparatorWorkingSetMiB $plusWorkingSetMedianMiB `
    -ComparatorPrivateMiB $plusPrivateMedianMiB
```

For a direct baseline/comparator measurement using the existing harness,
choose a fresh output directory (never an existing one), a fresh isolated
profile, and the comparator's actual supported profile CLI:

```powershell
$run = [guid]::NewGuid().ToString('N')
$profile = Join-Path $env:LOCALAPPDATA ('WhatsRust-gate\' + $run)
$diagnostics = Join-Path $profile 'diagnostics.json'
$out = Join-Path (Get-Location).Path ('artifacts\parity\phase1\raw-' + $run)
& 'D:\Projects\Whatsrust\scripts\Measure-Memory.ps1' `
    -Executable $app `
    -Arguments @('--data-dir', $profile, '--diagnostics-file', $diagnostics) `
    -ReadyFile $diagnostics -State qr-unlinked `
    -WarmupSeconds 60 -SampleSeconds 60 -SampleIntervalMs 1000 `
    -RequireForeground -WindowWidthPixels 1280 -WindowHeightPixels 800 `
    -OutputDirectory $out
```

For a comparator without diagnostics, omit `--diagnostics-file`, its value,
and `-ReadyFile`; record manual QR readiness. Do not assume all executables
accept the same CLI. Pin the comparator version/patch and executable hash.

Each run retains the harness `summary.json` and `samples.csv`; the phase folder
also contains `gate.json`, with one record appended per invocation. The file
does not discard prior records: each run also writes `gate-run-<id>.json`;
updating the phase index saves `gate-previous-<id>.json`. A malformed old index
is left untouched and fails the command, while the new run's evidence remains.
An invalid/missing summary fails with a retained verdict. Exit 0 means the
numeric checks for that scenario passed; exit 1 means regression or invalid
evidence. The full phase decision is the reviewer's checklist, not exit 0.

Under `artifacts/parity/phaseN/`, retain the executable hash/version, host/OS/DPI
and display details, all run directories, workload manifest/action log,
completed `review.md` checklist, and UX evidence under `ux/`. Run sequentially
on the same host, user, driver, power mode, network and foreground size. Record
other background activity; do not minimize, trim working sets, force GC, or
delete failed runs. Repeat the protocol across phases and retain every run,
including variability. Review profile/diagnostics/account screenshots before
sharing evidence; private QR/account content needs redaction.

## 2. UX gate

Run every check in the launched Windows app at 1280x800 and again at a narrow
360x800 window, using a fixed test account and fixture chats. Mark **Pass** only
when the stated action and result are observed; screenshots/video and build
hash belong in the phase evidence. A partial implementation, inaccessible
control, or undocumented exception is a failure.

The intended bar is deliberately above a basic feature-equivalent UI: every
workflow below must be usable without a mouse, meet the specified contrast and
focus requirements, and expose its state to assistive technology. Where a
ZapFast v0.21.3 Windows build is available, repeat the same tasks and attach a
side-by-side record; WhatsRust must have no additional failed check and must
pass the keyboard, contrast, narrow-window, and announcement checks below.
ZapFast Plus comparative Windows UX acceptance is still unverified; record its
version/build and run the same checks before claiming superiority. A source
inventory or shared implementation is not a measured UX comparison.

### Visual tokens and shortcut contract

Use this semantic palette as the initial acceptance target. A branded variant
may use different hues only if its recorded token table and every contrast
and non-color cue check below pass in the launched app. AMOLED `background`
must be true black. Measure text on its actual rendered surface, including
wallpaper overlays, not just these nominal swatches.

| Token | Light | Dark | AMOLED |
|---|---|---|---|
| `background` | `#F7F8FA` | `#101820` | `#000000` |
| `surface` | `#FFFFFF` | `#19242D` | `#080808` |
| `surfaceHover` | `#E8EEF2` | `#24333F` | `#171717` |
| `text` | `#17212B` | `#EEF4F8` | `#F5F5F5` |
| `textSecondary` | `#4F5E6B` | `#B8C7D3` | `#BDBDBD` |
| `accent` / `success` | `#006B52` | `#4DD9A3` | `#56E6AB` |
| `onAccent` | `#FFFFFF` | `#07271D` | `#062B1F` |
| `warning` | `#805400` | `#FFCF70` | `#FFD680` |
| `error` | `#B11F2E` | `#FF99A8` | `#FFA1AE` |
| `focus` | `#005FAD` | `#75C5FF` | `#87CCFF` |

Windows shortcut sheet (an implementation may provide remapping, but the app's
displayed sheet must match the tested binding; no advertised action may depend
solely on a mouse). Scope selection shortcuts to the message list so they do
not override text editing. Use test conversations for the send check.

| Action | Required default binding and observed result |
|---|---|
| Chat switch | `Ctrl+K`, type chat name, `Up/Down`, `Enter`; selected chat opens and composer focus is restored. `Ctrl+Tab` / `Ctrl+Shift+Tab` move next/previous. |
| Search | `Ctrl+F` searches current chat; `Ctrl+Shift+F` searches all local chats; `Enter` opens a result; `Escape` clears/closes and restores prior focus. |
| Reply | In the focused message list, `Up/Down` moves between messages and `Ctrl+R` replies to the focused message; `Escape` cancels reply without losing the draft. |
| Send / newline | With Enter-to-send enabled, `Enter` sends and `Shift+Enter` inserts a newline; with it disabled, `Enter` inserts a newline and `Ctrl+Enter` sends. The composer hint and settings must agree. |
| Message selection | In the message list, `Space` toggles selection, `Shift+Up/Down` extends a range, `Ctrl+A` selects the documented bounded range, `Ctrl+C` copies in sender/time order, and `Escape` clears selection. |
| Focus / menus | `Tab` / `Shift+Tab` move controls, `Enter`/`Space` activate, `Shift+F10` opens actions, `Escape` closes/back. No hidden shortcut may bypass a destructive confirmation. |
| Shortcut help | `Ctrl+/` opens the same sheet reachable through Help; `Escape` closes it and restores focus. |

| # | Pass/fail check a reviewer runs in the app |
|---|---|
| UX-01 Hierarchy and density | At 1280x800/100% scaling, identify active account/chat, history, composer, unread state and primary action within 5 seconds. In the default comfortable density, at least eight two-line chat rows and six short message rows are visible; chat rows are 56–72 logical px, controls have at least 32x32 px targets with 8 px separation, and compact density preserves readable 14 px body text. No essential control or long/multiline message is clipped. |
| UX-02 Typography | Verify a consistent scale: body text 14–16 px, secondary metadata at least 12 px, chat/title text 18–24 px, and a visible hierarchy between title, body, metadata, and labels. At 125% system text scaling, no overlap or truncation of essential controls. |
| UX-03 Spacing | Inspect list, message, toolbar, and settings screens: spacing follows a documented 4 px base grid (multiples of 4 px, with 2 px optical adjustments only); aligned edges remain consistent across screens. |
| UX-04 Color tokens/themes | In light, dark, and true-black AMOLED modes, inspect semantic tokens for background/surface/text/muted text/accent/success/warning/error/focus. Switching theme changes all screens consistently, including dialogs and settings; state is not communicated by color alone. |
| UX-05 Contrast | Use a contrast checker on rendered foreground/background pairs. Normal text is at least 4.5:1; large text (24 CSS-equivalent px regular or 18.67 px bold and larger) and essential non-text controls/focus indicators are at least 3:1 (WCAG 2.2 AA). Check light, dark, AMOLED, hover, selection and error states. Disabled controls are labelled unavailable and remain legible; they are exempt from the WCAG inactive-control ratio, not from the app's clarity check. |
| UX-06 Focus | Tab through every toolbar, list, dialog, menu, settings page, and composer action. Focus is always visible with a non-color-only outline meeting 3:1 against adjacent colors; opening a dialog moves focus into it, and closing returns focus to its opener. No keyboard trap except a modal dialog, which must have an Escape route unless the action is committing. |
| UX-07 Keyboard-first core flow | With the mouse untouched, switch chats, open search, reply to a message, compose/send a test message, and select/deselect messages. Each action has an obvious focus/selection result; sending never occurs from an ambiguous focus target. Verify and record the actual shortcuts in the shortcut sheet. |
| UX-08 Shortcut sheet | Open Help > Keyboard shortcuts with Tab/Enter and again with `Ctrl+/`. It lists the complete contract above, including focus scope, Enter-to-send setting, and platform modifier equivalents where supported. Execute every displayed binding; no conflicts or stale entries, focus returns on close. |
| UX-09 Empty/loading/error states | Open an empty profile, run a no-result search, delay a load by at least 2 seconds, then disconnect and attempt a test send. Each state has a plain-language label and safe action (new chat, clear search, cancel/retry or reconnect). Waiting feedback appears within 200 ms; no duplicate send, erased draft, misleading success, indefinite unlabeled spinner or raw stack trace appears. |
| UX-10 Destructive confirmation | Trigger delete/clear/unlink and any irreversible local action. The confirmation names the affected scope and consequence, defaults focus to the safe/cancel action, supports Escape/cancel, and performs no action until explicitly confirmed. Reversible actions are clearly distinguished. |
| UX-11 Unread clarity | Create unread items in two chats, switch away/back, and mark one read/unread. Badge/count and per-chat marker agree; opening a chat does not silently clear unrelated unread items; unread state is not conveyed by color alone. |
| UX-12 Receipt clarity | Inspect queued/sent/delivered/read/failed/unknown states. Each has a distinct, localized accessible label and consistent icon/text; failed or unknown is never shown as sent/read; privacy-disabled or unavailable receipts are explained without guessing. |
| UX-13 Motion | Time transitions and play message/media animations. Ordinary transitions finish within 200 ms and never block input or flash more than three times per second. Enable Windows reduced animation preference, restart if required, and repeat: nonessential transitions and sticker/video autoplay stop; explicit playback remains usable. Message receipt does not jump the scroll position while reading older history. |
| UX-14 Narrow resize | Resize continuously from 1280 px to 360 px wide. Chat list and conversation remain reachable via an explicit back/switch action, composer/send remain visible, no horizontal page scroll or clipped essential control occurs, and keyboard focus survives the layout change. |
| UX-15 Screen reader | With Windows Narrator, navigate chat list, messages, composer, selection, search results, dialogs, and settings. Controls have unique names/roles/states; message announcements include sender, time, content summary, and receipt where available; unread and async send/error changes are announced without repeating the full conversation. |
| UX-16 Settings consistency | Visit every settings section, change and restore one non-destructive option. Labels, control types, save/apply behavior, back navigation, defaults, and unsaved-change handling are consistent; the selected theme and keyboard focus work in settings too. |
| UX-17 Comparison record | On the same Windows host, size, text scaling and test fixtures, run UX-01–UX-16 in WhatsRust and ZapFast v0.21.3. Attach check-by-check results, keyboard action counts, completion times and screenshots. Every WhatsRust check must pass; additionally demonstrate at least one measured improvement (fewer actions/time in a core task, or an accessibility/contrast/narrow-window failure corrected) with no lost task success. A tie alone does not establish “better.” |
| UX-18 Plus honesty | Record ZapFast Plus version/build and Windows availability. If no verified build is available, mark the comparison “to measure” and do not infer Plus behavior or a pass from public ZapFast behavior. When available, run UX-01–UX-17 unchanged against it. |

## 3. Phase review checklist

Copy this table into the phase review or fill it in this document's phase
evidence. A phase is accepted only when all required rows pass; pending is not
pass. Keep the raw runs, reviewer identity/date, executable hash, and rationale
for any justified multi-process result.

| Check | Result (Pass/Fail/Pending) | Actual / evidence path | Reviewer notes |
|---|---|---|---|
| QR-idle WS median < 95.20703125 MiB | | `artifacts/parity/phaseN/gate.json` | |
| QR-idle private median < 87.69921875 MiB | | `artifacts/parity/phaseN/gate.json` | |
| Startup plus QR settling sampled peak <= 120 MiB WS and <= 100 MiB private | | `artifacts/parity/phaseN/gate.json` | |
| Active-workload peak <= 140 MiB WS and <= 108 MiB private | | Active run `summary.json` and `samples.csv` under `artifacts/parity/phaseN/` | |
| Zero incomplete samples; one process or written justification | | Both run summaries and `gate.json` | |
| Matched host/DPI/foreground/timings and every run retained | | Run summaries, environment notes | |
| Ten-chat workload actions and fixed media hash verified | | `workload-manifest.json`, `workload-actions.csv` | |
| Signed per-metric MiB/% deltas vs 0.1.0 and previous accepted phase | | Regression report + raw summaries | |
| Caches/queues bounded; idle release and no eager decoders/FFmpeg verified | | Code review evidence + runtime notes | |
| UX-01–UX-17 all pass, with measured superiority evidence | | `ux/`, completed UX checklist | |
| ZapFast Plus matched Windows memory and UX comparison | Memory measured non-foreground Dec 2026 (see §1 table); foreground matched run and UX-18 pending | Comparator summary/version/hash and UX-18 | Pending items block a full all-comparator superiority claim; it is not a fabricated pass. |
| Feature parity checklist for this phase passes | | Phase implementation/evidence record | |
| Final decision / reviewer / date / executable SHA-256 | | | |
