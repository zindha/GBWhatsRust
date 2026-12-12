# Project status

## Current architecture: actual ZapFast Plus base

**2026-12-08:** the product is renamed **GBWhatsRust** with a GBWhatsApp-style green default theme; AMOLED Crimson, Dark, Light, System and Messages remain selectable. The executable is `gbwhatsrust-native`. The profile directory (`WhatsRust-Plus`) and archive keyring service (`org.whatsrust.WhatsRust`) stay unchanged because they are data-bearing; renaming them would orphan an existing encrypted archive. Verification after the rename and icon recolour: strict clippy passes; 2678 tests passed, 0 failed, 14 ignored. Release `gbwhatsrust-native.exe` (SHA-256 `591b3f54e0a9dfe4606d54b80b0ac9d78ea177ef4b7e8f266ac9796a0b72686f`) launched with the GBWhatsRust title, the green theme and a clean profile-scoped quit; evidence in `artifacts/gb-rebrand-final`. The memory gate remains unmet.


The user approved replacing the parity-reimplementation approach with the actual
ZapFast Plus v0.24.0 application source (`1f8ffe232eeca60cc1e5b53a8cbe2b04389400c7`),
retaining the product name (now GBWhatsRust) and using a separate fresh profile with no automatic
history import. See the root README for the new build, launcher and storage
contract. The previous source/build inputs are preserved under
`.migration/legacy-before-plus`; existing packages and live profiles are untouched.

All results below describe the **previous WhatsRust implementation**, not the
new Plus-based source. They do not certify the new build, Windows UI, live-account
behavior or memory acceptance. Strict memory thresholds remain unchanged.

Cutover verification: native debug build passed; 54 scoped tests passed and one
notification test was ignored. Covered helper-flag rejection/version integration,
CLI/profile selection, updates, paths, single-instance behavior, notifications
and updater UI callers. The isolated Windows window displayed WhatsRust and
profile-scoped quit exited 0. Evidence: `artifacts/plus-base-cutover/verification.log`
and `smoke.json`. Executable SHA-256:
`5c2fe46d1a2bf023b1a7fd45436976b711c3a5fb54f20cc648f2dbc9a4ea1890`.

Follow-up verification: all app-only compiler warnings are fixed. Strict clippy
across all targets passes after 37 mechanical corrections to inherited code that
Rust 1.98's clippy newly flags (no blanket allows). The full suite passes:
**2678 passed, 0 failed, 14 ignored** across lib, bin, integration and example
targets. Six earlier inherited failures were fixed as test/fixture corrections,
not product-behavior changes: `SPEEDS.last()` for out-of-range speed snapping;
the two chip tests now disable `cycle_all_voice_speeds`; the sticker fixture
enables the normal automatic-download setting the offline demo disables; the
mute-bell assertion is traversal-order independent; and the whats-new tour closes
the video viewer before opening the sticker picker. Integration tests:
presence 2, update_flags 2, packaging_macos 2 pass; macos_menu is empty on
Windows. A debug-binary gate run was invalid (console `conhost.exe` child and
debug overhead) and is not used for acceptance.

Release QR-idle measurement: `target/plus-base/release/whatsrust-native.exe`
(64,386,048 B, SHA-256 `02f35af597ef632e8c936a409cd390d2f58bd7882f3ba05e84e11485b8c9bd19`)
measured one process. Two runs (`artifacts/parity/phase4`, `phase5`) were marked
invalid by the harness for losing foreground (36 and 7 idle samples). Their idle
medians were 139.844 / 111.340 MiB and 127.227 / 103.992 MiB (WS / private). The
lower run still exceeds the strict 95.207 / 87.699 MiB limits by 32.020 / 16.293
MiB, so the **memory gate is unmet** and no stable acceptance, comparator
superiority or memory-pass claim is made.
No paired account, release promotion or memory acceptance is implied.



## 2026-12-07: message privacy and native notifications

- New source change: PLUS-14 now gates the entire conversation bubble before
  drawing quotes, attachment previews/names/paths, translations and errors.
  Hidden photos are neither decoded nor auto-downloaded by that renderer.
  Hover reveal ends on pointer exit; explicit click reveal remains persistent.
- Verification after the final code edit: format check, strict clippy,
  **66 message-UI tests**, and native debug build pass. The UI detector returns
  no findings. This is scoped verification, not a fresh full-suite claim.
- Debug captures: `artifacts/parity/message-privacy/verified-debug-capture/summary.json`.
  The synthetic fixture uses copied data only; no live account/profile or stable
  package was changed. No new release was promoted or measured.
- The earlier cap cycle added the status retention cap, not nine new workflows.
  The earlier nine-row completion statement must not be read as new delivery or
  independent end-to-end certification. Wired inventory remains 66/121.
- Native notification slice: a lazy Windows shell worker now delivers generic
  message, status, watched-contact and due-reminder alerts, with bounded
  pending state and click routing deferred while locked. No sender, avatar,
  message text, filename or path reaches the OS. PLUS-48 now includes the
  pending-reminder list, cancel and go-to-message; PLUS-114 still needs live
  subscription acceptance. PLUS-72/73 now open the exact notified status.
- Verification after the mention edits: formatting and strict clippy pass;
  **96 library + 185 application/caller tests** pass. The opt-in
  `WHATSRUST_SHELL_NOTICE_TEST` run confirms Windows accepts the notification
  icon and balloon through `Shell_NotifyIconW`.
- Current release: **14,496,256 bytes**, SHA-256
  `5c5a14e343bd6f7bf1aac12501834263516c45dca845bb117edb268ab74acbca`.
  Native capture `status-jump/release-capture/summary.json` is
  **Succeeded=true, ExitCode=0**, six captures.
- Strict gate on this release: **FAIL**. Startup WS `90.863281 MiB` (≤120) and
  private `98.832031 MiB` (≤100) pass; QR-idle WS `93.406250 MiB`
  (<95.207031) passes; QR-idle private `90.066406 MiB` **exceeds**
  `<87.699219 MiB` by `2.367188 MiB`. Run
  `20261207T173529099Z-30250359`; evidence remains in
  `artifacts/parity/phase2/gate.json`. No threshold was relaxed. An earlier
  gate run on this executable was rejected by the harness for losing foreground
  and is not substituted for this stable run.
- PLUS-59: the group composer now offers @all/@admins shortcuts and sends real
  `mentioned_jid` metadata for every matching roster member. Direct chats never
  emit group mention metadata. Live notification-set acceptance is unverified.
- Still partial: PLUS-17, 49/50, 55/56, 66/67, 91, 93–99; PLUS-03/06 and
  42/43 also lack live acceptance. PLUS-48 and 114 now have their native
  alert/reminder-list paths wired, but 114 still needs live subscription
  acceptance. PLUS-72/73 now emit native status alerts but still open only the
  status page, not the exact status. Other base/Plus gaps remain in the coverage
  audit.

## Current integration: dispatch safety

The requested full base/Plus parity objective is **not achieved**. The corrected
inventory has **43 wired rows, many partial, and 78 absent**; wiring is not
end-to-end acceptance. `parity/coverage-audit.md` lists current limitations,
including incomplete lock, DND, group, media, status, call and platform workflows.

- Shared durable admission now covers composer/batches, schedules, automatic
  replies, quick send and broadcasts. Reviewed batches are admitted all-or-none;
  staged files remain with their chat across switching/restart. Schedule records
  retain their stable send identity and are not labelled sent until confirmation.
- PLUS-37/41 matching, catch-all and per-rule controls are corrected. PLUS-88 has
  a bounded local 2 GiB streaming path but remains partial; PLUS-100 cancellation
  is wired and tested locally. Live server acceptance has not been performed.
- Verification after the final source edit: formatting and strict clippy pass;
  **16 productivity + 1 attachment + 141 application/caller tests pass**. These
  are scoped checks, not a claim that the entire library suite ran. Library tests
  retain the existing LNK4199 warning about unused DirectWrite delay loading.
- Release build exits 0. Isolated executable:
  `artifacts/parity/dispatch-safety/WhatsRust.exe`, **14,121,984 bytes**, SHA-256
  `9b95961e386b959e883343ec726453ecb5fac65156956c4a200daf08c5b80f68`.
  No `dist` package or live profile was changed.
- Native capture proof: `artifacts/parity/dispatch-safety/ui/summary.json`,
  **Succeeded=true, ExitCode=0**, six captures at **1280×800 and 360×800**.
  Conversation captures were inspected; these are unlinked synthetic fixtures,
  not authenticated send/download acceptance or a full accessibility review.
- The strict gate's expired history-fix default is restored to `baseline`.
  Atlas width is 2048, matching the largest supported texture. The native fixture
  logs 2048×32 initially and 2048×64 after rendering its chats.
- **Strict memory gate verdict on the 14,121,984-byte build: FAIL.**
  `Test-PhaseGate.ps1 -IdleThresholdProfile baseline` completed with zero
  incomplete samples and one process:
  - startup WS peak **88.715 MiB** ≤ 120 MiB: pass;
  - startup private peak **97.090 MiB** ≤ 100 MiB: pass;
  - QR-idle WS median **92.430 MiB** < 95.207 MiB: pass;
  - QR-idle private median **88.430 MiB** < 87.699 MiB: **fail by 0.730 MiB**.
  Evidence: `artifacts/parity/phase2/gate.json`. A second strict run measured
  88.633 MiB private and also failed; no failing sample was discarded.
- A later retry was **invalid and is not accepted**: diagnostics publication lost
  a rename race (`Access is denied`), the harness closed the app for lost
  readiness, and the truncated run reported 90.121 MiB private. Diagnostics now
  fall back to a bounded direct write after the atomic replace fails, so a reader
  briefly holding the file cannot end readiness.
- Remediation in the release measured next: `HeapOptimizeResources`, compaction
  at three idle points and SQLite page caches reduced to 32/64 KiB. The aged
  strict run still **failed**: startup WS **90.512** ≤120 and private **99.000**
  ≤100 pass; QR-idle WS **94.074** <95.207 passes; QR-idle private **89.809**
  ≥87.699 **fails by 2.109 MiB**. Evidence: `artifacts/parity/phase2/gate.json`.
  The earlier 88.430 and 88.633 MiB private medians also failed. No run is
  re-baselined or selected as a pass.
- **Strict memory gate on the online-alert build (14,200,320 bytes): FAIL.**
  Startup WS **91.027** ≤120 and private **99.176** ≤100 pass; QR-idle WS
  **94.133** <95.207 passes; QR-idle private **90.160** ≥87.699 **fails by
  2.461 MiB**. Evidence: `artifacts/parity/phase2/gate.json`. This is a complete,
  aged run; it is not re-baselined or discarded. Active workload remains pending
  because it requires an isolated linked account.
- The current feature release (**14,215,680 bytes**, group rename) is
  **unmeasured**; the 90.160 MiB result belongs to the preceding online-alert
  build, not to this executable.
- Earlier strict runs on prior builds also failed private bytes (88.430, 88.633,
  89.809 MiB); heap decommit and smaller SQLite caches did not close the gap.
  Further memory work needs allocation-level instrumentation rather than another
  unmeasured knob or allocator swap.
- Newly wired, partial workflows: **PLUS-03 freeze last seen** owns presence via
  SDK `PresencePolicy::Manual`, suppresses automatic online announcements, and
  disables always-online while frozen. The policy is sent immediately when
  toggled and re-read from the durable preference on every connection, so a
  Reconnect cannot restore a stale policy. Enabling it cannot retract an already
  announced online state. **PLUS-94** lets a chat be excluded from text export.
  Both have isolated local tests; live peer and bulk-export acceptance are
  unverified.

- Current feature release: **14,464,000 bytes**, SHA-256
  `f5c1e009cca82674cce0c6ecf5c178dd2b453e39143b8f2c9cf82fdd8dd46d82`.
  Full checks pass: **96 library + 175 application/caller tests**, strict clippy
  and formatting. Native capture
  `completed-partials/release-capture/summary.json` is **Succeeded=true,
  ExitCode=0**, six captures.
- Strict QR-idle gate on this executable: **FAIL**. Startup WS `90.726562 MiB`
  (≤120) and private `99.058594 MiB` (≤100) passed; QR-idle WS
  `95.945312 MiB` **exceeded** `<95.207031 MiB` by `0.738281 MiB`; QR-idle
  private `90.085938 MiB` **exceeded** `<87.699219 MiB` by `2.386719 MiB`.
  Run `20261207T142523836Z-4277d896`; evidence remains in
  `artifacts/parity/phase2/gate.json`. No threshold was relaxed.
- **PLUS-105** adds a true-black/crimson palette and makes it the default only
  when the profile database did not exist before launch. An existing profile
  receives no theme writes and keeps its current Light, Dark or AMOLED choice;
  the crimson accent can be toggled in Settings. This changes colors and
  defaults, not the fork's icon assets.
- All auto-reply hour windows now use the message's local wall-clock hour
  (including overnight wrap) rather than UTC; cooldown arithmetic still uses Unix
  seconds. Group opt-in and pause behavior are unchanged. The persisted field
  name `active_utc_hours` remains for compatibility, but matching now receives a
  local hour from the presentation clock.
- **PLUS-36** now accepts an absolute local `YYYY-MM-DD` + `HH:MM` schedule in
  addition to relative presets. It validates calendar fields, uses Windows’
  local-time conversion (DST-aware), and requires 1 minute to 365 days ahead.
  A month grid with previous/next navigation and day selection is available in
  Settings. The app must remain open and connected; cloud/closed-app scheduling
  is still not claimed.
- **PLUS-113** local pins now sort globally before unpinned chats across
  paginated results, including search/filter pages. Archived chats are excluded
  from local-pin reordering; server pin/favorite ordering still applies.
- **PLUS-07** preserves a sender-revoked status locally when “Preserve statuses
  deleted by their sender” is enabled and shows the preserved marker in the
  status viewer. When disabled, the revoked status row is removed. The status
  store is hard-capped at the newest 200 rows on every save.
- **PLUS-18** adds a direct-contact “Hide status-view receipts from this
  contact” preference. Mark viewed on that author’s status reports suppression
  locally and sends no receipt; other authors are unaffected.
- **PLUS-05/15** send chat read receipts through the SDK `mark_as_read` path.
  “Send read receipts only after replying” defers them until the first outgoing
  message; per-chat “Hide read receipts here” suppresses them entirely. Group
  chat receipts are deferred rather than guessed.
- **PLUS-12** defaults to anonymous status viewing. With anonymity disabled,
  each status row gets an explicit “Mark viewed” action; only that status sends a
  deduplicated `mark_as_read` receipt, with the sender resolved for LID-authored
  statuses. Opening the page does not mass-send receipts.
- **PLUS-60** bulk promote/demote/remove now projects per-member outcomes from the
  SDK response, listing up to eight member failures with their reasons while
  reporting the success count.
- **PLUS-17** sends composing/paused chatstate from actual composer changes,
  expires composing after five seconds without input, and stops on chat switch,
  focus loss, lock, submit, or hidden-chat preference. Updates are throttled to
  one per eight seconds. Recording indicators remain absent until a recorder
  exists.
- **PLUS-54** cleanup now has independent Text/Images/Video/Audio/Documents
  filters, a confirmation preview of affected message count and estimated bytes,
  and optional deletion of private media files only when canonicalized under the
  profile media root and no remaining row references them.
- **PLUS-65** now offers a separate caption copy for media messages and a
  selectable excerpt dialog capped at 4,000 characters, with Copy all. It does
  not change stored message text.
- **PLUS-68** publishes text status through the SDK with an explicit, reviewed
  recipient list (1–256) and no inferred all-contact audience. Photo/video
  status and audience sync remain open; PLUS-66 provides only the bounded
  text/descriptor viewer above.
- **PLUS-66/67** add a bounded local Statuses page with the newest 200 retained
  received statuses, sender/time and text or attachment descriptors. Retained
  attachments can be requested through the existing bounded download queue and
  copied to `Downloads` with sender/time-prefixed, collision-safe names.
  Photo/video playback, automatic background status downloads and select/hide
  controls remain absent. Sender-revoked statuses can show a preserved marker
  when anti-delete is enabled.
- **PLUS-72/73** emit an alert only after a received `status@broadcast`
  projection commits durably, deduplicate by status ID with a 200-entry bound,
  and filter by an author watch list limited to 50 entries **and** the 512-byte
  text-preference cap; oversized persisted lists are rewritten on load. An empty
  list means all observed senders. Presentation is the existing
  taskbar-attention/status signal, **not a native desktop notification**, and
  alert-click routing is absent. Status rows remain in the
  database for a future viewer but are excluded from the conversation inventory
  and global message search, so every author's status cannot collapse into one
  normal `status@broadcast` chat. A focused test covers retention, inventory
  exclusion and search exclusion.
- **PLUS-63** exports a passphrase-encrypted local SQLite snapshot. New exports
  use Argon2id with explicit versioned costs and AES-256-GCM with a fresh salt
  and nonce; WRBK1 exports remain readable. Recovery authenticates the file,
  validates SQLite integrity and the expected schema, removes the app-lock
  verifier (`app_lock_hash`/`app_lock_salt`), and writes a **new plaintext**
  `.db`; it never replaces an existing file and is capped at 32 MiB. Other local
  preferences remain in that plaintext archive, and the UI states this.
  In-place restore, re-keying, media inclusion and rating controls remain
  absent.
- **PLUS-56** adds a bounded static text reader: 15 s timeout, 2 MiB response,
  200k-character text, private/local address refusal, script/style stripping,
  back/forward/reload and external open. JavaScript, images and subresources are
  not loaded.
- Base parity addition: group rename and description editing now use the SDK
  subject/description APIs with bounded input; empty descriptions clear the text.
  Group photo, permissions and per-person refusal detail remain open.
- **PLUS-114** adds a bounded direct-contact watch list, SDK presence
  subscribe/unsubscribe, offline→online deduplication, and taskbar-attention plus
  in-app status presentation. It is not a native desktop notification.
- **PLUS-49/50** make text forwarding untagged by default, with a per-dispatch
  override in the review dialog. The opt-out still uses `forward_message`.
  Forwarding remains text-only; audio/Ptt and mention metadata are not covered.
- Base parity addition: **Create group** validates a 1–100 character subject and
  1–256 distinct participants, queues one bounded protocol command and selects
  the returned group only after the server result. Success now also emits the
  normal action result so its pending entry is removed. Participant/account
  refusals are reported; group photo, description and per-person refusal detail
  remain open.
- **PLUS-42/43** add an explicit Translate action and a persisted target
  selector. Only the selected text (max 4 KiB) is sent to Google's public GTX
  endpoint with a 10-second timeout and 1 MiB response bound; at most two
  translations run concurrently and the result stays in the session. This is not
  offline translation, and live service acceptance is unverified.
- **PLUS-06** now routes sender revokes through a durable marker update instead
  of ignoring the protocol carrier: the received body stays and gains a
  preserved-copy notice when enabled, or is replaced by a deletion marker with
  the attachment reference removed when disabled. The update matches the full
  `(chat, sender, id, from_me)` identity and canonicalizes the sender through the
  LID/PN alias map, so a peer revoke cannot touch a self message with the same
  stanza id and alias-authored rows still match. Unreceived content cannot be
  reconstructed.
- Base parity addition: direct-chat **Block contact / Unblock contact** now use
  the SDK blocking API with a bounded command, explicit server-result reporting
  and the existing durable error path. Group chats are refused. Live blocklist
  and server permission acceptance are unverified.
- **PLUS-14** adds an independent “reveal masked messages on hover” option. It
  only changes the reveal trigger for message text while screen masking is on;
  attachments have their own mask and the option does not claim visual blur.

Active-workload memory, Windows Plus comparator measurements, live protocol
acceptance and the remaining feature inventory are still outstanding.

The earlier records below are historical and do not certify this executable.

## Source and versioning

- Crate: `whatsrust-native` version `0.1.0` (`Cargo.toml`). Package folder
  labels such as `0.3.1-ui` or `0.2.0-hotfix-ack` name test milestones; they are
  not the crate version and they do not sort chronologically.
- This folder is not a git repository. There is no commit, branch or diff to
  cite. Build provenance is limited to file modification times and recorded
  build logs.
- The tree now also carries the 2026-12-04 UI pass (local clocks, day bands,
  inline message receipts and centred single-line fields), forty wired
  ZapFast Plus workflows (PLUS-13, 24, 25, 29–37, 39, 40, 41, 48, 54, 55, 57, 58,
  59, 60, 61, 62, 65, 91, 92, 93, 95, 96, 97, 98, 99, 105, 112, 113, 115, 116,
  117, 118; 36/38, 48, 54, 55, 59, 60, 91, 93, 95/96/97/98/99 and 113 partial) and
  a delay-loaded DirectWrite import. Its release executable was written at 18:53 on
  2026-12-05 and is packaged under `dist\WhatsRust-0.1.1-dev-windows-x64`; the older
  packaged 0.1.0 row below is superseded but retained as history.

## Builds

| Build | Built (local) | Executable bytes | SHA-256 (verified here) | State |
|---|---|---|---:|---|
| `dist\WhatsRust-0.1.0-windows-x64` | 2026-11-29 | 14,334,464 | `25D0DBBB11C23509A4571CC39E1921B0E2E53C52234DEB21AB15134E8848BA4E` | Stable package. Predates the UI pass and the ACK fix. |
| `WhatsRust-0.3.1-ui-20261202T213308Z` | 2026-12-03 03:01 | 15,879,680 | `17BE4791E44B79658A850A3A8F35D5D51385EB0D2D31D9D131E15C179015FAFC` | UI pass. Measured; **fails the memory gate**. |
| `WhatsRust-0.2.0-hotfix-ack-20261203T121334Z` | 2026-12-03 17:39 | 15,901,184 | `ABEEE69F84E30041C22350E59EFF79E7C1D0E05EFE293DCA00FC0CB0C47F2774` | Packaged LID/PN ACK fix; superseded by the 2026-12-04 release target. No live-account run. |
| `dist\WhatsRust-0.1.1-dev-windows-x64\WhatsRust` | 2026-12-05 18:53 | 14,100,992 | `39F7AE95EC7829B6FB7A135BEBE0CF2DBBD3A1BCCE052049E0512FC14368D151` | Packaged 4096-cap build with idle heap compaction: SHA256SUMS verified. ZIP SHA-256 `369E57DC…9AB8F8F`. |
| `C:\whatsrust-hotfix-target-20261203\release` | 2026-12-05 18:53 | 14,100,992 | `39F7AE95EC7829B6FB7A135BEBE0CF2DBBD3A1BCCE052049E0512FC14368D151` | 40 wired Plus rows; capped-atlas WS passes on aged runs; PB ~0.8 MiB over; heap compaction fresh-run unverified. |

Ten test packages exist under `artifacts\parity\testbuild` (2026-11-30 to
2026-12-03). Older ones are superseded; do not treat the highest folder label as
the newest code.

## What is verified

| Check | Result | Evidence |
|---|---|---|
| `cargo fmt --all -- --check` | pass (exit 0, re-run in this session) | — |
| `cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings` | pass (exit 0; re-run in this session at 19:55 with the same target directory) | `hotfix-clippy-final.log`; `build.json` `Clippy` |
| `cargo test --locked --all-targets --all-features -j 1` | 206 passed (78 library + 128 application), 0 failed | re-run in this session |
| `cargo build --locked --release -j 1` | exit 0 | `hotfix-release-build.log`; `build.json` `BuildExitCode` |
| Package `SHA256SUMS.txt` | every entry matches; executable equals the build output hash | checked in this session |
| Window captures from the packaged executable | 7 captures, exit 0, synthetic seven-chat fixture, no account keys | `artifacts\hotfix-ack-proof\capture2\summary.json` |

The 2026-12-05 build adds PLUS-41 slash quick replies, PLUS-115 bubble radius,
PLUS-116 message font scale, PLUS-112 chat tab counters, PLUS-48 message reminders
and the core of PLUS-36 scheduled messages, PLUS-40 multi-chat broadcast,
PLUS-39 quick unsaved-number send, PLUS-37 keyword auto-reply with the group scope
and UTC-window half of PLUS-38, PLUS-118 per-chat conversation wallpaper and
PLUS-113 local chat pins, plus base-parity conversation export and global message
search (scoped or all chats, durable-window jump) and persistent drafts (archive
table, restore on switch/restart), AMOLED true-black surfaces PLUS-54 local cleanup (selected chat or all unpinned chats, age filters), PLUS-55
replay barrier (cleaned identities cannot be reinserted by a backfill), custom
schedule lead times (1–10,080 minutes), per-chat image wallpapers (JPEG,
cover-cropped, dimmed), optional chat tabs, page-level pinned ordering, taskbar
attention and an unread window title, plus a salted-hash **app lock** (PIN,
password, pattern, inactivity timer and per-chat locks; local screen gate, not
encryption), group member discovery with roster CSV, message copy/excerpt actions,
per-chat media masks, a group invite link **with QR**, group admin actions and join
requests, always-online/DND presence, group mention shortcuts, text/media cleanup
filters, image auto-download toggle with a 1–512 MiB ceiling and pause (manual
download still works), 10–90 batch attachment staging, per-chat media folders,
1–8 concurrent download workers, bulk group admin, a **4096 px texture cap**
(atlas 4096×32), and passes **206 tests** (78 library + 128 application): fmt exit
0, strict clippy exit 0, test exit 0, release build exit 0. The release profile now uses
`opt-level="z"` with fat LTO; the executable is 14.1 MB. The full 121-row
disposition is in `docs\parity\coverage-audit.md`.
The packaged 0.1.1-dev folder is self-checking via `SHA256SUMS.txt` and was
launched through `Start-WhatsRust.cmd` with a temporary `%APPDATA%` (one process,
window handle present, profile tree created). The final packaged capture proof is
`artifacts\package-proof\final` (Succeeded=true). The productivity profile
is loaded from `productivity.json` beside the profile and saved atomically on
edit; numeric presentation settings reuse the `local_preferences` text column, so
no migration was needed. The latest packaged measurement is in the memory table
above; the wire count is 40 of 121 Plus rows (app-lock family, group tools,
presence, cleanup, media/batch policy included), with 36/38, 48, 54, 55, 59,
91, 93, 95/96/97/98/99 and 113 partial by design (relative presets only, no
time-of-day UI, in-app banner only, binary content filter, always-on replay
barrier, text-only mentions, no bulk admin selection, sequential rather than album
batches, always-on media routing, images-only download policy, page-level ordering);
the memory figures above belong to the latest measured build. Earlier
captures remain under `artifacts\ui-localtime\` (search field) and
`artifacts\ui-plus\` (privacy blur, monospace body, radius/text-scale, tab
counters, reminder banner). The QR-idle font atlas is logged once per process and
measures 16384×32 pixels (≈2 MiB CPU plus GPU); see
`docs\parity\memory-baseline-review.md` for the gate-floor analysis.

## What is not verified

- **No live authenticated run of the ACK fix.** `build.json` records
  `"Launch": "Recovery launcher included; not launched against the live profile"`.
  The live traffic that exposed the bug came from the older
  `0.2.0-test-20261130T215815Z` build.
- **No gate-passing measurement**: the 23:40 build measured 99.76 MiB working
  set and 90.07 MiB private — failing the strict gate — and the 00:15
  quick-reply build is unmeasured. Shipped 0.1.0 measured 95.47 MiB under the
  same procedure, already 0.26 MiB above the 95.207 MiB working-set limit.
- Light theme, 200% zoom/system text scaling, Windows Narrator, the
  pairing/QR screen, Settings and a performance profile remain unverified for
  any build.
- No claim of parity or memory superiority over ZapFast. ZapFast Plus has no
  Windows measurement.

## Memory gate

`docs/parity/quality-gates.md` defines the strict idle baseline for WhatsRust
0.1.0: working-set median < 99,831,808 B (95.207 MiB) and private-bytes median
< 91,959,296 B (87.699 MiB).

The only paired measurement with a recorded gate verdict is
`artifacts\parity\ui-build-memory-20261203T032500Z` (A = 0.1.0, B = 0.3.1-ui,
three accepted pairs, 60 idle samples each, zero incomplete, one process):

| Pair | A WS (MiB) | B WS (MiB) | ΔWS (MiB) | A private | B private | Δprivate |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 96.496 | 98.727 | +2.230 | 87.738 | 88.230 | +0.492 |
| 2 | 96.469 | 99.770 | +3.301 | 87.441 | 88.223 | +0.781 |
| 3 | 95.824 | 99.547 | +3.723 | 87.629 | 88.090 | +0.461 |

The paired harness applied: private-bytes ceiling 93,007,872 B (88.699 MiB),
mean ΔWS limit +1 MiB, worst-pair ΔWS limit +3 MiB. Result:
`GATE pass=False pairs=3 meanWSdelta=3.085 maxWSdelta=3.723 privateAll=True`.

Measured against the strict thresholds in `docs/parity/quality-gates.md`, the UI
build exceeds both medians on every pair: working set by 3.52, 4.56 and 4.34 MiB,
private bytes by 0.53, 0.52 and 0.39 MiB. Under the paired harness's own gates it
clears the +1 MiB private tolerance (ceiling 93,007,872 B) but fails both
working-set delta limits (mean +3.085 against +1; worst pair +3.723 against +3).
Either way the UI build does not meet the documented gate. Those delta limits are
not written into `docs/parity/quality-gates.md`, which carries only the absolute
idle thresholds — that gap is a documentation defect, not an acceptance
decision.

Current code was then measured twice under the foreground gate procedure (122
complete samples, 1280x800, QR idle):

| Build | Idle WS median | Idle private median | Verdict |
|---|---:|---:|---|
| current, before delay-load | 104,845,312 B (100.00 MiB) | 94,441,472 B (90.07 MiB) | fails |
| current, after delay-load | 104,603,648 B (99.76 MiB) | 94,453,760 B (90.07 MiB) | fails |
| current 00:48 build (gate verdict now reported) | 105,857,024 B (100.95 MiB) | 94,351,360 B (89.98 MiB) | fails by +5.75 / +2.28 MiB |
| 05:29 `opt-level="z"` build, **official gate** | 106,348,544 B (101.42 MiB) | 94,310,400 B (89.94 MiB) | fails +6.21 / +2.24 MiB |
| 05:51 z build with local backup, **official gate** | 104,476,672 B (99.63 MiB) | 94,228,480 B (89.86 MiB) | fails +4.43 / +2.16 MiB |
| 06:05 z build with local cleanup, **official gate** | 106,512,384 B (101.58 MiB) | 94,433,280 B (90.06 MiB) | fails +6.37 / +2.36 MiB |
| 06:19 z build with all-chat cleanup, **official gate** | 106,520,576 B (101.58 MiB) | 94,400,512 B (90.03 MiB) | fails +6.38 / +2.33 MiB |
| 06:34 z build with replay barrier, **official gate** | 106,385,408 B (101.46 MiB) | 94,068,736 B (89.71 MiB) | fails +6.25 / +2.01 MiB |
| 06:45 z build with custom scheduling, **official gate** | 106,430,464 B (101.50 MiB) | 94,257,152 B (89.89 MiB) | fails +6.29 / +2.19 MiB |
| 07:04 z build with image wallpapers, **official gate** | 105,365,504 B (100.48 MiB) | 93,851,648 B (89.50 MiB) | fails +5.28 / +1.81 MiB |
| 07:20 z build with pin ordering/optional tabs, **official gate** | 106,917,888 B (101.96 MiB) | 94,691,328 B (90.30 MiB) | fails +6.76 / +2.61 MiB |
| 07:34 z build with attention/title, **official gate** | 106,000,384 B (101.09 MiB) | 94,310,400 B (89.94 MiB) | fails +5.88 / +2.24 MiB |
| 07:57 z build with app lock, **official gate** | 106,725,376 B (101.78 MiB) | 94,527,488 B (90.15 MiB) | fails +6.57 / +2.45 MiB |
| 08:17 z build with password/auto-lock, **official gate** | 106,463,232 B (101.53 MiB) | 94,380,032 B (90.01 MiB) | fails +6.32 / +2.31 MiB |
| 08:31 z build with pattern lock, **official gate** | 105,902,080 B (101.40 MiB) | 94,384,128 B (90.01 MiB) | fails +5.79 / +2.31 MiB |
| 08:47 z build with per-chat locks, **inconclusive** | 115.3 / 115.9 MiB accepted, 105.0 MiB lost readiness | 95.7 / 96.3 MiB | no verdict — outliers; 0.1.0 measured 101.1 MiB in the same window |
| 09:17 z build with group roster, **official gate** | 106,590,208 B (101.65 MiB) | 94,605,312 B (90.22 MiB) | fails +6.45 / +2.52 MiB |
| 09:29 z build with copy actions, **official gate** | 106,688,512 B (101.75 MiB) | 94,355,456 B (90.00 MiB) | fails +6.54 / +2.29 MiB |
| 09:46 z build with media masks, **official gate** | 106,483,712 B (101.55 MiB) | 94,449,664 B (90.08 MiB) | fails +6.34 / +2.38 MiB |
| 10:00 z build with invite link, **official gate** | 106,688,512 B (101.75 MiB) | 94,302,208 B (89.93 MiB) | fails +6.54 / +2.23 MiB |
| packaged 0.1.1-dev, matched run A (10:44) | 104,058,880 B (99.24 MiB) | 92,692,480 B (88.40 MiB) | fails +4.03 / +0.70 MiB |
| packaged 0.1.1-dev, matched run B (10:46) | 103,739,392 B (98.93 MiB) | 92,606,464 B (88.32 MiB) | fails +3.72 / +0.62 MiB |
| shipped 0.1.0, matched run (10:48) | 99,930,112 B (95.30 MiB) | 91,652,096 B (87.41 MiB) | fails WS by 0.09 MiB, **passes private** |
| packaged 0.1.1-dev with mentions (10:31 build) | 104,239,104 B (99.41 MiB) | 92,454,912 B (88.17 MiB) | fails +4.20 / +0.47 MiB |
| packaged 0.1.1-dev, group/presence build (13:04) | 104,423,424 B (99.59 MiB) | 92,803,072 B (88.51 MiB) | fails +4.38 / +0.81 MiB |
| packaged 0.1.1-dev, cleanup-filter build (13:27) | 103,919,616 B (99.11 MiB) | 92,221,440 B (87.95 MiB) | fails +3.90 / +0.25 MiB |
| packaged 0.1.1-dev, download-policy build (13:42) | 103,071,744 B (98.30 MiB) | 92,086,272 B (87.82 MiB) | fails +3.09 / +0.12 MiB — closest yet |
| packaged 0.1.1-dev, per-chat policy build (13:58) | 103,776,256 B (98.97 MiB) | 91,947,008 B (87.69 MiB) | **private passes**, WS fails +3.76 MiB |
| packaged 0.1.1-dev, batch-attachment build (14:20) | 103,460,864 B (98.67 MiB) | 91,803,648 B (87.55 MiB) | **private passes**, WS fails +3.46 MiB |
| packaged 0.1.1-dev, per-chat media folders (14:40) | 104,763,392 B (99.91 MiB) | 92,602,368 B (88.31 MiB) | both fail: WS +4.70, PB +0.61 (noise) |
| packaged 0.1.1-dev, download concurrency (15:05) | 103,002,112 B (98.23 MiB) | 91,885,568 B (87.63 MiB) | **private passes**, WS fails +3.02 MiB |
| packaged 0.1.1-dev, fat LTO matched run (16:16) | 105,222,144 B (100.36 MiB) | 94,605,312 B (90.22 MiB) | both fail under noisy window |
| shipped 0.1.0, adjacent run (16:18) | 100,007,936 B (95.38 MiB) | 91,942,912 B (87.69 MiB) | reference: WS +0.17, PB at limit |
| **fresh copy of 0.1.0** (16:24) | 119,050,240 B (113.54 MiB) | 100,388,864 B (95.74 MiB) | never scanned — invalid baseline, proves the scan confound |
| **clean matched: current fat** (16:26) | 100,941,824 B (96.26 MiB) | 92,106,752 B (87.84 MiB) | WS +1.05, PB +0.14 MiB |
| **clean matched: 0.1.0** (16:29) | 99,700,736 B (95.08 MiB) | 92,200,960 B (87.93 MiB) | WS passes, PB +0.23 MiB |
| packaged bulk-admin build, hidden gate (16:47) | 100,999,168 B (96.32 MiB) | 92,127,232 B (87.86 MiB) | WS +1.11, PB +0.16 MiB |
| **4096 texture cap, first run** (18:06) | 99,315,712 B (94.72 MiB) | 95,145,984 B (90.74 MiB) | **WS passes**; PB inflated by fresh scan |
| 4096 cap, aged package (18:11) | 97,107,968 B (92.61 MiB) | 93,208,576 B (88.90 MiB) | **WS passes**; PB +1.19 |
| 0.1.0 matched, same window (18:14) | 99,725,312 B (95.11 MiB) | 91,549,696 B (87.31 MiB) | **reference passes both** |
| 4096 cap + heap trim, fresh (18:57) | 100,855,808 B (96.19 MiB) | 94,887,936 B (90.49 MiB) | fresh-scan inflated; invalid |
| packaged 0.1.1-dev, **final close-out run** (10:58) | 104,787,968 B (99.94 MiB) | 92,418,048 B (88.14 MiB) | fails +4.73 / +0.44 MiB |

**Close-out:** the objective is **not achieved**; the exact counts, evidence and
the memory decision needed are recorded in `docs\parity\close-out.md`.
| shipped 0.1.0, **same-session matched run** | 102,313,984 B (97.57 MiB) | 92,172,288 B (87.91 MiB) | fails both limits (+2.37 / +0.20 MiB) |

The 05:29 build's gate run required dismissing a foreground-stealing "Windows
Security" notification (WM_CLOSE, nothing approved). Two runs of the same `z`
profile measured 101.42 and 99.63 MiB WS, so ~1.9 MiB is run-to-run noise; the
difference between those two rows is not a code win. The 10:44–10:48 matched
triple shows the environment itself moved: unchanged 0.1.0 read 95.30 MiB here,
95.47 MiB in the morning and 97.57 MiB earlier; packaged 0.1.1-dev read 98.93 /
99.24 MiB. Matched delta is +3.8 to +4.1 MiB WS / +1.0 MiB private, and 0.1.0 is
only 0.09 MiB over the WS limit. A manual sample taken while the window was
unfocused read 93.93 MiB and is **retracted** — occluded windows do not render, so
it understated by ~7.5 MiB.
| shipped 0.1.0, same procedure | 100,106,240 B (95.47 MiB) | 91,865,088 B (87.60 MiB) | 0.26 MiB over the WS limit |

So the current build is +4.5 MiB working set and +2.5 MiB private over 0.1.0, and
0.1.0 itself no longer clears the strict WS threshold on this machine. The
remaining gap is executable-image and heap growth, not a single loaded DLL; the
DirectWrite delay removed `dwrite.dll` from the idle process but only 0.24 MiB of
the median.

## Live-profile state left by the bug

Profile: `artifacts\parity\testbuild\WhatsRust-0.2.0-test-20261130T215815Z\recovery-profile`
(the live profile used for the 2026-12-03 diagnosis; the fix work read it only).

Read-only query results at 2026-12-03 19:18:

```
outgoing rows: 20 sent, 1 unconfirmed
seq=318  chat=918015630234@s.whatsapp.net  from_me=1  body="Hello"
state=unconfirmed
error="Send completed without a correlated server ACK. Check WhatsApp before resending."
jid_aliases rows for this account (PN 918015630234 / LID 6489980809418): 0
```

The fix reconciles a *late* ACK with an existing row and learns the LID/PN pair
on future traffic. It does not repair a row whose ACK was already dropped by the
old build, so that one message keeps its misleading "Check WhatsApp" line until
it is re-sent or a one-time repair is added.

## Pending work

| # | Item | Depends on |
|---|---|---|
| 1 | Live protocol test of the ACK fix: pair, send one message to a LID-routed chat, confirm the row reaches `sent` without the uncertain banner. | The user's phone/account. Cannot be replaced by fixtures. |
| 2 | Decide the fate of the one stale `unconfirmed` row: leave it, re-send from the app, or add a one-time repair. | Item 1 (to know the fix works first). |
| 3 | Close the gate gap: current code is +4.5 MiB WS / +2.5 MiB private over 0.1.0, and 0.1.0 is already 0.26 MiB over the strict WS limit on this machine. The remaining cost is executable image and heap, so the next step is allocation-level instrumentation, not another one-off build. | A quiet desktop for foreground runs plus an allocation profile. |
| 4 | Promote one build to `dist` and refresh `dist\WhatsRust\PACKAGE-LOCATION.txt`. | Items 1–3. Today `dist` still serves 0.1.0. |
| 5 | Clean up `C:\whatsrust-hotfix-target-20261203` (2,683.8 MiB ≈ 2.62 GiB after this session's clippy re-check). C: had 6.25 GiB free and D: 11.07 GiB at 20:03. | Nothing. |
| 6 | Reconcile copy/share export (still UTC) with the now-local UI; the deferred shortcut surface or command palette remains a product decision. | Product decision. |
| 7 | Reconcile the paired memory-gate limits with `docs/parity/quality-gates.md`. | Documentation decision. |

## Reproduce the checks

```powershell
cargo fmt --all -- --check
cargo clippy --locked --all-targets --all-features -j 1 -- -D warnings
cargo test --locked --all-targets --all-features -j 1
cargo build --locked --release -j 1
```

The 2026-12-03 release build used `CARGO_TARGET_DIR=C:\whatsrust-hotfix-target-20261203`.
The newest package can be exercised without touching the stable profile:

```powershell
& '.\artifacts\parity\testbuild\WhatsRust-0.2.0-hotfix-ack-20261203T121334Z\WhatsRust.exe' `
    --data-dir 'C:\WhatsRust Profiles\hotfix-check'
```

`Start-WhatsRust.cmd` in the workspace still launches the 0.1.0 package with the
default profile; it does not launch any test build.
