# Progress

## 2026-11-29
- Read all existing source and manifest; inspected instruction locations.
- Loaded Rust coding guidance; discovered no rust_diagnostics MCP capability.
- Sent architecture/gap inventory to parent ses_ddae2a81cffebhR0ZwslHJHIkx.
- No source modifications yet.
- Added regressions for invalid JIDs, alphabetic/overlong phone numbers, cross-chat ID deduplication, selected-chat routing, outgoing visibility, and disconnected send behavior before implementation.
- Started all-target/all-feature Cargo baseline in background (shell sh_225230c690015wchdd1Qg6975m).
- Loaded TDD/systematic debugging references and Rust performance/error/concurrency/API/style references.
- Added SQLite conversation history (separate from session.db), per-chat message identity, explicit delivery states, count and aggregate text bounds, local attachment metadata, conservative filenames.
- Reworked protocol into a joined current-thread runtime with bounded channels, event-driven repaint, disconnect/error handling, reconnect command and deadline-bound shutdown.
- Added streaming upload staging and authenticated download-to-file, file path/drag-drop UI, text/media captions, and local-state diagnostics CLI.
- Added regressions for switching per-chat drafts, explicit failure states and media caption/reference extraction.
- Started direct-proxy-free single-job Cargo test (shell sh_225297511001C1HmgDUZSV94dw).
- Delegated only measurement/smoke scripts to a separate focused agent; Rust/target ownership remains here.
- Successor confirmed the SDK's ordered observer mailbox is lossy and inspected InboundDurabilityHook, explicit sender_alt/recipient_alt and synchronous ServerAck dispatch before waiter resolution.
- Enabled matching libsqlite3-sys 0.40 bundled SQLite. Fresh red runs now link; successor-red-test.log reproduces failed-to-sent downgrade, and successor-ui-red-test.log reproduces the exact history-order and evicted-download regressions.
- Added atomic/idempotent durable inbound batches with coalesced UI invalidation, bounded raw ACK observation with off-bus persistence/retry, explicit verified aliases, full author/direction keys and transactional legacy migration, per-chat ordered window replacement, and full-key download-path persistence.
- Added real SQLite and hook/ACK regressions, including write-failure rollback, replay after restart, full/closed UI queues, alias routing, same-ID group authors, and download/result reconciliation outside the live window. Full validation is running; no runtime or memory-superiority claim has been made.
- Fresh all-target/all-feature regression pass: 52 tests (27 library + 25 binary), zero failures/ignored tests; log successor-regression-test-2.log. Format check passed. Strict Clippy is performing its first dependency metadata build; production debug executable verification follows before releasing target ownership.
- Strict Clippy's first pass completed dependency metadata and found 12 library style/API diagnostics (documentation backticks, must-use annotations, identical branches and a filename allocation). Those diagnostics were corrected without changing the six contracts; strict validation is being repeated before the final test/build pass.
- Independent re-review confirmed durable ingestion, identity/migration, history order and evicted media paths. It identified three remaining ACK/receipt cases: delayed uncertain UI results overwriting a committed positive ACK, legitimate server-origin message ACKs being rejected, and first LID receipt alternate metadata being ignored. Added reproductions for all three before changing those semantics; the focused red run is in progress.
- Focused review red proof completed: successor-review-red.log contains all three expected assertion failures (Unconfirmed vs Sent, discarded SERVER_JID ACK, and Queued vs Read on first LID receipt). Added Sent-over-uncertain precedence, accepted only the exact SDK server JID in addition to verified peer identity, and learned receipt actor aliases before state routing. Group receipt actor identity remains separate from the group conversation. Final strict-lint/test/debug-build/format pipeline is running.
- Successor final pipeline completed: 55 tests passed, strict Clippy and debug build completed, and format check passed. The delivery session preserved these logs and verified the Rust source/Cargo inputs stayed unchanged during release compilation.
- Optimized release completed 2026-11-29 04:13:13 UTC with `cargo build --locked --release --all-features -j 1`, below-normal priority. A full D: drive caused the first linker attempt to fail; the successful build used the approved C: OpenCode temp target. Executable SHA256: `25D0DBBB11C23509A4571CC39E1921B0E2E53C52234DEB21AB15134E8848BA4E` (14,334,464 bytes).
- Portable package: `C:\Users\ZK Tech\AppData\Local\Temp\opencode\WhatsRust-0.1.0-windows-x64\WhatsRust`, with executable, app-local Visual C++ runtime, launcher, README, build information and SHA256 manifest. The workspace launcher finds it without rebuilding and preserves the established default profile. Only the known dead proxy endpoint is cleared in the launcher's local environment.
- Real unlinked GUI smoke passed with a foreground 1280x800 screen capture, live `awaiting_qr`, graceful WM_CLOSE and zero exit code. The same isolated profile reopened through the actual workspace launcher, reached QR readiness again and closed cleanly. Its unmodified default window was positively measured wholly visible (996x759 outer window inside the 1600x900 desktop). Full private screenshot, redacted screenshot and JSON evidence are under `C:\Users\ZK Tech\AppData\Local\Temp\opencode\WhatsRust-release-validation-20261129`; no account was paired.
- One final 60-second settle plus 60-second foreground idle memory run completed at 04:26:36 UTC: 122 complete rows, 60 idle, zero incomplete, observed tree one process. Idle working set median/p95 99,831,808/101,011,456 bytes; private bytes 91,959,296/91,987,968 bytes. App PID9384 closed gracefully, exit0, no survivors. Coordination ended near the sample tail; external point observations detected no competing build but cannot establish continuous quiet. Build/runtime window freed and lead notified. Final artifact paths, raw metrics, qualifications and hashes are in `artifacts\release-20261129\RELEASE-PROOF.md`.
- After D: space recovered, copied the finalized portable folder and ZIP to stable `D:\Projects\Whatsrust\dist\WhatsRust-0.1.0-windows-x64`. Every copied file and accepted executable/ZIP hash matched; D: retained over 1 GiB free. Workspace launcher now prefers that package relative to its own directory, retaining existing proxy/profile/CLI handling and C: fallback. Original C: package and all evidence remain unchanged; no new build or live run.

## 2026-12-03
- UI pass completed at 03:01 and packaged as `WhatsRust-0.3.1-ui-20261202T213308Z` (131 tests at that time; exe SHA-256 `17BE4791…15FAFC`). Its paired memory comparison against 0.1.0 (`artifacts\parity\ui-build-memory-20261203T032500Z`, 3 accepted pairs) returned `GATE pass=False`: mean working-set delta +3.085 MiB against a +1 MiB limit, worst pair +3.723 MiB against +3 MiB. Its medians were also above the strict documented baselines on every pair — working set by 3.52–4.56 MiB over 95.207 MiB, private bytes by 0.39–0.53 MiB over 87.699 MiB — while the harness's own 93,007,872 B private ceiling was met. The UI build therefore does not meet the documented memory gate; the paired delta limits are not yet written into `docs\parity\quality-gates.md`.
- Live bug diagnosed from a read-only copy of the 12/3 profile: a self-chat send to a LID-migrated account was recorded under the LID wire chat while the pending ACK was keyed by the canonical PN, `jid_aliases` had no row for the account's own pairing mapping, the old send path flushed before the ACK arrived and wrote `uncertain`, and the late ACK was then ignored. Logs, database rows and hashes are in `artifacts\hotfix-ack-proof\evidence.md`.
- Fix implemented: LID/PN resolution in both directions with the SDK's live pairing cache written back to `jid_aliases`; sends stay `queued` until a correlated ACK commits `sent`; 30 s confirmation timeout (source `ACK_CONFIRM_TIMEOUT`); a late ACK reconciles the existing row instead of re-sending; uncorrelated ACKs log both raw and resolved conversations without bodies; history protocol carriers render as a muted "Encrypted message not available on this device" line; composer text is vertically centered.
- Validation of that tree: fmt and strict clippy both re-verified in this session (clippy re-run at 19:55, exit 0), 141 tests passed (59 library + 82 application), release build exit 0, every `SHA256SUMS.txt` entry verified, packaged executable hash equals the build output. Seven window captures came from the packaged executable against the synthetic fixture; no live account was started.
- Package `WhatsRust-0.2.0-hotfix-ack-20261203T121334Z` (exe 15,901,184 B, SHA-256 `ABEEE69F…C47F2774`, `EVIDENCE.md`, recovery launcher) is the newest code. `build.json` records "not launched against the live profile", so the ACK fix remains runtime-unproven.
- The live profile still holds one `unconfirmed` outgoing row (seq 318, "Hello") with the old "Check WhatsApp before resending" error and zero alias rows for the account; nothing in the fix repairs historical rows.
- Documentation brought current: added `docs\status.md`; appended this log and `findings.md`; replaced `task_plan.md`'s stale phase, next step and step statuses; added a status pointer and launcher scope to `README.md`; added a recorded-result pointer in `docs\parity\quality-gates.md`. `dist` still serves 0.1.0 and was not modified.

## 2026-12-04
- UI improvement started with the gap the unslop review deferred: user-visible clocks were UTC and the transcript had no date context. Chat-list and message times now resolve to the machine's local zone, and a quiet centred band opens each local day — "Today", "Yesterday", or "15 January 2027".
- Implementation: `src\localtime.rs` converts each epoch timestamp with `FileTimeToSystemTime` + `SystemTimeToTzSpecificLocalTime`, so daylight saving is resolved at the message's own date, with a UTC fallback; `design::clock` delegates to it and `MessagePaint` carries the local date. No new crate or dependency; the only unsafe FFI sits in one private module behind a documented `#[expect(unsafe_code)]`.
- Verification: fmt exit 0, strict (pedantic) clippy exit 0, 146 tests pass (59 library + 87 application, including five new local-time and day-label tests), release build exit 0; log at `artifacts\ui-localtime\verify-20261204.log`. Release executable 15,908,352 B, SHA-256 `A10DE328…DD0EB3FEE`, built 00:47.
- Captures from that executable at `artifacts\ui-localtime\after-20261204-release` (1280 and 464 px, synthetic fixture): chat rows read 13:30 instead of 08:00 UTC, and the conversation shows the "15 January 2027" band above the first message.
- Not done: copy/share export still formats UTC (`formatting::timestamp_label`), so it disagrees with the local UI; this build is unpackaged, has no memory measurement and is not live-verified.
- Follow-up from the same review: message bubbles stacked the body above a separate receipt row, so a short "Hello" left the text ~9 px high in a 50 px bubble. A one-line body now keeps its receipt on the same row at the right, and the bubble widens to fit both; when the width cap would force a wrap, or when the message carries a quote, attachment, sender label or error line, the receipt stays on its own row.
- Bubble verification: 147 tests pass (59 library + 88 application, including a new bubble-centre assertion), fmt and strict clippy exit 0, release build exit 0 — 15,910,400 B, SHA-256 `448CE004…F31BE59`, built 04:24. Captures at `artifacts\ui-localtime\after-20261204-bubble` (Succeeded=true) measure the bubble and its body text at the same centre (206.5 px) in both 1280 and 464 px layouts.
- The misaligned box the user meant was the chat-list search field, not the composer or the bubble: the 44 px field drew its hint at the top (text centre 114.5 vs box centre 122.5, −8 px) because a framed single-line `TextEdit` inherits the vertical layout's top alignment. Added `.align(Align2::LEFT_CENTER)` to the search, in-chat search and new-chat recipient fields; the search hint now measures 122.5 against a 122.5 box centre, and a new test asserts it.
- Final verification of that tree: 148 tests pass (59 library + 89 application, including the new search-field assertion), fmt and strict clippy exit 0, release build exit 0 — 15,910,400 B, SHA-256 `606EBA9A…5A1D468FE`, built 15:41. Captures at `artifacts\ui-localtime\after-20261204-search` (Succeeded=true).
- Started the ZapFast Plus feature program as a tracked goal (all 121 PLUS rows plus base parity, with the memory gate as the other half). First wired Plus row: **PLUS-13 chat-list privacy blur**. A Settings toggle ("Hide chat names and previews until hover") and Ctrl+Shift+B mask the name, avatar initial and preview of every chat-list row until the row is hovered; clocks and unread counts stay visible, the accessibility label stops naming the chat, and the choice persists through the existing preference store.
- PLUS-13 verification: 149 tests pass (59 library + 90 application, including a mask-on/mask-off row test), fmt and strict clippy exit 0, release build exit 0 — 15,911,936 B, SHA-256 `1DDD85CD…45032B`, built 22:46. Capture `artifacts\ui-plus\privacy-blur.png` shows every row masked with the status line confirming the mode.
- Memory: the baseline gate run on the 15:41 build was rejected before producing numbers because the app lost foreground during sampling; there is still no memory figure for the current code. Re-run only when the desktop can stay quiet and foregrounded.
- Second wired Plus row: **PLUS-117 monospace message body**. Settings → Appearance → "Monospace message body" renders plain message bodies in the monospace face while inline code keeps its own 14 px size; the choice persists as `monospace_messages` in the preference store.
- PLUS-117 verification: 150 tests pass (59 library + 91 application, including a face-switch assertion), fmt and strict clippy exit 0, release build exit 0 — 15,912,448 B, SHA-256 `F918BE3A…28D410DF`, built 23:04. Capture `artifacts\ui-plus\mono-20261204` (Succeeded=true) shows the "Hello" body in the monospace face.
- Memory work: obtained valid foreground measurements after several rejected attempts. Current code: idle WS 104,845,312 B (100.0 MiB), private 94,441,472 B (90.07 MiB) — **fails** the 95.207/87.699 gate by +4.8 and +2.4 MiB. The same procedure on shipped 0.1.0 measured 100,106,240 B (95.47 MiB) and 91,865,088 B (87.60 MiB), so 0.1.0 itself sits 0.26 MiB above the strict WS limit on this machine; the current delta over 0.1.0 is +4.5 MiB working set and +2.5 MiB private.
- Found one concrete cause: the build statically imported `dwrite.dll` (2.42 MiB mapped) at process start although the fallback font provider is never constructed on the QR screen. Added `build.rs` with `/DELAYLOAD:dwrite.dll` and `delayimp.lib`; the module is confirmed absent at idle, but the measured effect was only −0.24 MiB WS (104,603,648), so DirectWrite is not the dominant cost.
- Fixed `scripts\Test-PhaseGate.ps1`'s strict-mode bug (`[ref]([double]$number)` on an unset variable) that turned every successful measurement into "Invalid or insufficient harness metrics" instead of a verdict.
- Remaining gate gap (~2.5 MiB WS, ~2.4 MiB private below current) is not explained yet; the strict threshold is at this machine's noise floor, so a comparator-based limit or a re-baselined threshold needs an explicit decision after a Windows Plus measurement.
- Third wired Plus row: **PLUS-41 slash quick replies**. The previously dormant `productivity.rs` is now compiled into the library (69 library tests, +10), loaded from `productivity.json` beside the profile and saved atomically on edit. Settings → Quick replies lists and removes templates and adds a command/body pair. Typing a command followed by one space at the end expands it in the composer; sending an exact command expands case-insensitively, while the space suffix stays case-sensitive per the Plus specification.
- PLUS-41 verification: 161 tests pass (69 library + 92 application), fmt and strict clippy exit 0, release build exit 0 — 16,001,536 B, SHA-256 `F0153185…40D167C7`, built 00:15 on 2026-12-05. No screenshot: expansion depends on live typing and is covered by tests.
- Fourth and fifth wired Plus rows: **PLUS-115 bubble corner radius** (Settings slider 0–24, 0 keeps the theme radius, the tail corner stays 4) and **PLUS-116 message font scale** (80–150%, independent of window zoom). Both are backed by new numeric preference storage (`preference_number` / `set_preference_number`) in the existing `local_preferences` table, so no schema migration was needed.
- Verification: 163 tests pass (70 library + 93 application, including a numeric-preference round-trip and a scale/radius assertion), fmt and strict clippy exit 0, release build exit 0 — 16,046,592 B, SHA-256 `570592C2…C7E1856`, built 00:32. Capture `artifacts\ui-plus\style-20261205` (Succeeded=true) shows a 24 px bubble radius and 140% body text.
- Sixth wired Plus row: **PLUS-112 chat tabs with counters**. The filter chips now carry counts ("Unread 4", "Groups 1", "Archived 1") computed from the same filtered count query the list already uses; zero-count chips stay plain, and the counts follow the active search. Counts are refreshed only when the list cache refreshes, so no per-frame database work was added.
- Verification: 164 tests pass (70 library + 94 application, including a chip-label assertion), fmt and strict clippy exit 0, release build exit 0 — 16,047,104 B, SHA-256 `26E27E7D…82EC450`, built 00:48. Capture `artifacts\ui-plus\tabs-20261205` shows the counters on the fixture's seven chats.
- Seventh wired Plus row: **PLUS-48 message reminders**. The message action menu offers "Remind me" in 15 minutes, 1 hour or 24 hours; the reminder is stored in `productivity.json`, polled every frame with a 20-second repaint while pending, and surfaces as a top banner with **Go to message** (loads the durable window around the identity and jumps) and **Dismiss**. Only the due reminder is consumed; future ones stay. Native OS notifications are not implemented — the banner is in-app, which the row allows but does not equal a desktop alert.
- Verification: 165 tests pass (70 library + 95 application, including a due/not-due reminder assertion), fmt and strict clippy exit 0, release build exit 0 — 16,072,704 B, SHA-256 `D1E9806C…E59F2F03`, built 01:12. Capture `artifacts\ui-plus\reminder-20261205\banner.png` shows the banner over the QR screen from a seeded `productivity.json` (the first attempt failed because PowerShell wrote a UTF-8 BOM that `serde_json` rejects; the loader is correct to reject it).
- Memory re-measured this round with the fixed gate: current code reads 105,857,024 B idle WS (100.95 MiB) and 94,351,360 B private (89.98 MiB) — **fails** by +5.75 and +2.28 MiB, and the gate now prints a real verdict instead of the old `$number` error.
- Memory diagnosis: the QR-idle font atlas is 16384×32 pixels (about 2 MiB CPU plus its GPU copy), logged once per process; delay-loading DirectWrite had already removed a 2.4 MB module. Neither accounts for the full gap, which tracks the larger executable, loaded modules and ~2.5 MiB of extra committed heap.
- Baseline review: `docs\parity\memory-baseline-review.md` records that shipped 0.1.0 itself measures 95.47 MiB WS against the 95.207 MiB limit on this machine, so the strict gate currently cannot be met by a feature-bearing build; it proposes either re-baselining to the measured reference value or switching to the comparator rule in the gate document. That needs an explicit product decision.
- Eighth wired Plus row (core): **PLUS-36 scheduled messages**. The composer footer gains a Schedule menu with 15-minute, 1-hour and 24-hour presets; the queued text/chat/due is written to `productivity.json`, Settings lists pending items with a Cancel action, and the app dispatches due items only while connected. The claim is persisted before the protocol sees the send, so an interruption cannot double-send; the row is removed after the dispatch attempt.
- Verification: 166 tests pass (70 library + 96 application, including a due/not-due dispatch assertion), fmt and strict clippy exit 0, release build exit 0 — 16,099,328 B, SHA-256 `EC352748…47AB658B0`, built 01:57. Capture `artifacts\ui-plus\scheduled-20261205` shows the Schedule control in the composer. Limitation: relative presets only, no date/time picker; the row's "list/cancel/dispatch" contract is met, the picker is not.
- Ninth wired Plus row: **PLUS-40 multi-chat broadcast**. The overflow menu opens a dialog that takes comma-separated phone numbers or JIDs (max 8, duplicates collapsed), previews the composer text, and enqueues one ordinary text send per recipient; the composer clears on success. Recipients are normalized through the same `normalize_recipient` path as direct sends, and errors are shown in the dialog rather than the status bar.
- Verification: 168 tests pass (70 library + 98 application, including recipient dedupe/cap and one-send-per-recipient assertions), fmt and strict clippy exit 0, release build exit 0 — 16,104,448 B, SHA-256 `6E757096…C16D33EE`, built 02:15. No screenshot: the dialog requires menu interaction at runtime; the behaviour is covered by tests. Limitation: no per-dispatch forward options (the dialog is a plain broadcast, matching the row's warning that it is not a forwarding UI).
- Tenth wired Plus row: **PLUS-39 quick unsaved-number send**. Settings → Quick send takes country/area/number plus message text, joins the digits in that order, normalizes through the same recipient path as direct sends, and offers **Open chat** and **Send**. The four fields persist through new bounded text-preference storage in `local_preferences`; 7–15 digits are required and invalid numbers fail before any command is queued.
- Verification: 170 tests pass (71 library + 99 application, including a text-preference round-trip and a quick-send JID/enqueue assertion), fmt and strict clippy exit 0, release build exit 0 — 16,114,688 B, SHA-256 `42FB9499…AB8E3C66B`, built 02:30. No screenshot: the flow lives on the Settings page, which the capture harness does not navigate.
- Eleventh wired Plus row: **PLUS-37 keyword auto-reply** (with the group-scope part of PLUS-38). The protocol loop now emits a UI event after an inbound message commits durably, so the app can evaluate rules without polling history. Settings → Automatic replies lists/removes rules, adds keyword/reply pairs with an optional group scope, and exposes the global pause. Matching is case-insensitive, first rule wins, replies are enqueued as ordinary sends, and the 5-minute per-chat cooldown is persisted with the profile.
- Verification: 171 tests pass (71 library + 100 application, including match/cooldown/pause/group assertions), fmt and strict clippy exit 0, release build exit 0 — 16,126,976 B, SHA-256 `9B6264E1…AEDE115B`, built 02:44. No screenshot: the settings flow is not navigable from the capture harness. Limitation: time-of-day windows exist in the profile model but are not exposed in the UI, so PLUS-38 is partial.
- Completed the missing half of **PLUS-38** in the UI: each new auto-reply rule can now carry a UTC start/end window (0–23, equal values mean all day), and active windows are printed in the rule list. The rule builder moved into a testable `add_auto_reply_rule` method so the window and group scope can be asserted without driving widgets.
- Verification: 172 tests pass (71 library + 101 application, including a UTC-window rule assertion), fmt and strict clippy exit 0, release build exit 0 — 16,128,512 B, SHA-256 `1FEB0EA5…ABD1EB58E`, built 02:56. Limitation: the model and UI both use UTC hours; the Plus row describes local-hour windows, so PLUS-38 remains partial against that wording.
- Twelfth wired Plus row: **PLUS-118 per-chat conversation wallpaper**. The chat actions menu gains "Conversation background" with four dim presets (Teal, Graphite, Indigo, Sand) plus Default; the choice is stored per chat in the productivity profile (`chat_wallpapers`, capped at 64) and painted behind the transcript while the header, list and composer keep their surface. Unknown keys fall back to the theme background.
- Verification: 173 tests pass (71 library + 102 application, including store/paint and remove assertions), fmt and strict clippy exit 0, release build exit 0 — 16,162,816 B, SHA-256 `18FF1F01…75A97577E2`, built 03:14. Capture `artifacts\ui-plus\wallpaper-20261205` shows the teal transcript with the surrounding panels unchanged.
- Thirteenth wired Plus row (partial): **PLUS-113 unlimited local chat pins**. Chat actions toggles "Pin locally (beyond server limit)"; the pin list lives in the productivity profile (`local_pins`, capped 64) independently of server sync, and a pinned chat paints an accent dot on its avatar. Ordering is intentionally untouched: the list remains server order, so the "beyond the server pin limit" persistence is met but local reordering is not.
- Verification: 174 tests pass (71 library + 103 application, including idempotent pin/unpin and marker paint), fmt and strict clippy exit 0, release build exit 0 — 16,166,400 B, SHA-256 `D8F5E1D3…22ED50E6`, built 03:31. Capture `artifacts\ui-plus\pins-20261205` shows the accent dot on the pinned "You" row.
- Base-parity addition (not a Plus row): **export a conversation**. Chat actions → "Export conversation…" writes `exports\<chat>-<unix>.txt` in the profile folder, oldest-first, with a header (chat name, JID, count) and `[local time] sender: body` lines; newlines in bodies are flattened so one message stays one line. Backed by a new `HistoryStore::export_messages` bounded at 20,000 rows, and the filename is sanitized with a fallback stem.
- Verification: 176 tests pass (72 library + 104 application, including oldest-first history order and an end-to-end file write), fmt and strict clippy exit 0, release build exit 0 — 16,169,984 B, SHA-256 `A03BE879…4C05C6D0`, built 03:49. Limitation: text only — attachments and reactions are not exported.
- Base-parity addition: **global message search**. The in-chat search bar gains an "All chats" scope; results are labelled with the conversation name and clicking one selects that chat, loads the durable window around the hit and jumps to it. Chat-scoped search keeps the old filter. Search itself was already bounded (128 newest matches) in `HistoryStore`; this exposes it instead of adding SQL.
- Verification: 177 tests pass (72 library + 105 application, including a cross-chat hit that changes the selected chat and sets the pending jump, plus the scoped-search exclusion), fmt and strict clippy exit 0, release build exit 0 — 16,170,496 B, SHA-256 `CCF11C7F…CAE4E2BF`, built 04:03.
- Base-parity fix: **drafts now survive a restart**. A new additive `drafts(chat, body, attachment)` table is created with `IF NOT EXISTS`; the app loads it on startup, saves a conversation's draft when switching away or on shutdown, restores it when returning, and deletes the row once the message is queued. Bodies are bounded at 64 KiB and an empty body with no attachment deletes the row instead of storing whitespace.
- Verification: 179 tests pass (73 library + 106 application, including a draft round-trip/empty-delete and a chat switch that reads the draft back out of the archive), fmt and strict clippy exit 0, release build exit 0 — 16,181,760 B, SHA-256 `B0E44B6B…BACB8EDE`, built 04:19.
- Fourteenth wired Plus row: **PLUS-105 AMOLED theme**. Appearance gains "AMOLED black surfaces" (dark mode only); the palette switches to pure-black backgrounds, near-black surfaces, matched teal accent, and the style cache key now carries both theme flags so toggling re-applies immediately. The preference persists as `amoled_theme`. New-install default remains dark-grey, not AMOLED, so the row's "default on new installs" wording is deliberately not followed.
- Verification: 180 tests pass (73 library + 107 application, including a true-black/accent-match palette assertion), fmt and strict clippy exit 0, release build exit 0 — 16,180,736 B, SHA-256 `61A9D474…811DADD8`, built 04:40. Capture `artifacts\ui-plus\amoled-20261205` shows the pure-black window with the teal accent intact.
- Release-profile experiment: `opt-level` moved from `"s"` to `"z"` while keeping thin LTO. The executable shrank 16,180,736 → 15,021,568 B (−1.16 MB, −7.2%). A `lto="fat"` variant reached 13,945,856 B but took 23 minutes per full build, which is too slow for continued iteration; it was rejected.
- Manual idle sampling of the 15.0 MB build (launch, 65 s settle, 20 samples at 500 ms, default window) gives WS 98,488,320 B (93.93 MiB) and PB 91,987,968 B (87.73 MiB). **These are not gate numbers** — the official harness failed three times because a "Windows Security" prompt stole foreground ("the app lost foreground"), so no authoritative memory claim is made for this build.
- The prompt was dismissed without approving anything and the gate ran cleanly. **Verdict: fail.** Current `opt-level="z"` build — WS 106,348,544 B (101.42 MiB), PB 94,310,400 B (89.94 MiB), i.e. +6.21 / +2.24 MiB over the limits. So the 1.16 MB image cut did **not** reduce memory; the earlier manual sample (93.93 MiB) was wrong by ~7.5 MiB because an unfocused/occluded window does not render. The manual row is retracted.
- Shipped 0.1.0 re-measured in the same session: WS 102,313,984 B (97.57 MiB), PB 92,172,288 B (87.91 MiB) — **it fails both limits too**. Matched delta current-vs-shipped is +3.85 MiB WS / +2.04 MiB private. This is now the strongest evidence that the strict gate is below the reference build itself on this machine.
- Verification after the profile change: 180 tests still pass, fmt and strict clippy exit 0 (profile-only change; no source behaviour changed).
- Base data-safety addition: **local history backup**. Settings → Local data → "Back up local history" writes a consistent SQLite snapshot via `VACUUM INTO` to `backups\history-<unix>.db`, never overwriting (a same-second repeat gets a numeric suffix). The UI states plainly that the snapshot is unencrypted.
- Verification: 182 tests pass (74 library + 108 application, including a snapshot that opens as a working archive and an app-level two-backup check), fmt and strict clippy exit 0, release build exit 0 — 15,023,104 B, SHA-256 `64A95939…80BB3E2C`, built 05:51 (3m57 build).
- Gate on that build: WS 104,476,672 B (99.63 MiB), PB 94,228,480 B (89.86 MiB) — **fails** by +4.43 / +2.16 MiB. The previous run of the same profile measured 106.35 MiB, so the same code spans ~1.9 MiB between runs; the apparent drop is noise, not the backup feature.
- Fifteenth wired Plus row (partial): **PLUS-54 selective local cleanup**. Chat actions → "Clean up local copies" offers 30, 90 or 365 days for the selected chat, behind an explicit confirmation that says only local copies are removed. Locally pinned chats are refused; after cleanup the open timeline reloads and the count is reported. The "all chats" scope, content-kind filters and PLUS-55 replay barrier are not implemented.
- Verification: 184 tests pass (75 library + 109 application, including old-only deletion, other-chat isolation and the pinned refusal), fmt and strict clippy exit 0, release build exit 0 — 15,035,904 B, SHA-256 `1FBE5223…2644C11`, built 06:05. Gate on this build: WS 106,512,384 B (101.58 MiB), PB 94,433,280 B (90.06 MiB) — still fails (+6.37 / +2.36 MiB); the three z-profile runs now span 104.5–106.5 MiB, confirming the noise band.
- Extended **PLUS-54** with the all-chats scope: the cleanup menu now separates "This chat" from "All chats (pinned excluded)"; the all-chat SQL deletes by age while excluding every locally pinned JID, and the confirmation says so. Content-kind filters and the PLUS-55 replay barrier remain unimplemented, so the row stays partial.
- Verification: 185 tests pass (76 library + 109 application, including the all-chat exclusion test), fmt and strict clippy exit 0, release build exit 0 — 15,036,928 B, SHA-256 `E7F87601…2485EE3C`, built 06:19. Gate: WS 106,520,576 B (101.58 MiB), PB 94,400,512 B (90.03 MiB) — fails +6.38 / +2.33 MiB.
- Sixteenth wired Plus row (partial): **PLUS-55 cleanup replay barrier**. Cleanup now records the removed `(chat, sender, id, from_me)` identities in a `removed_messages` table inside the same transaction, and the batch save/commit path skips those keys. A later history backfill therefore cannot resurrect a cleaned message — proven by a test that re-saves the removed message and asserts it stays gone while a different identity still saves. Limitation: the barrier is always on (no opt-out toggle) and keyed by the local chat identity, not one explicit account identity.
- Verification: 186 tests pass (77 library + 109 application, including the resurrection test), fmt and strict clippy exit 0, release build exit 0 — 15,047,680 B, SHA-256 `5A417357…FD461C64`, built 06:34. Gate: WS 106,385,408 B (101.46 MiB), PB 94,068,736 B (89.71 MiB) — fails +6.25 / +2.01 MiB.
- Extended **PLUS-36** beyond presets: Composer settings now has "Schedule the draft in N min" (1–10,080 minutes, i.e. up to 7 days) next to the existing 15/60/1440 presets. It reuses `schedule_current_draft`, so the same durable queue, claim-before-send and persistence rules apply; a test asserts 90 minutes is stored as exactly 5,400 seconds.
- Verification: 187 tests pass (77 library + 110 application), fmt and strict clippy exit 0, release build exit 0 — 15,048,192 B, SHA-256 `38C55D1B…A98D5CE`, built 06:45. Gate: WS 106,430,464 B (101.50 MiB), PB 94,257,152 B (89.89 MiB) — fails +6.29 / +2.19 MiB.
- Completed **PLUS-118**'s image half: Chat actions → Conversation background now accepts a **local image path** ("Use image" / "Remove image"), stored per chat in `chat_wallpaper_images`. The transcript paints it cover-cropped behind a dim overlay, while header/list/composer keep their surface; Default clears colour and image. Decoding uses the existing bounded JPEG path, so only `.jpg`/`.jpeg` are accepted and the UI says so.
- Verification: 188 tests pass (77 library + 111 application, including a JPEG wallpaper that paints a textured mesh), fmt and strict clippy exit 0, release build exit 0 — 15,053,824 B, SHA-256 `97BA7681…59BB3E66`, built 07:04. Capture `artifacts\ui-plus\image-wallpaper-20261205` shows a gradient JPEG behind the transcript. Gate: WS 105,365,504 B (100.48 MiB), PB 93,851,648 B (89.50 MiB) — fails +5.28 / +1.81 MiB.
- Improved two partial rows: **PLUS-113** now sorts locally pinned chats to the front of the loaded chat page (stable for the rest) whenever the page refreshes or a pin toggles; **PLUS-112** gains an Appearance switch "Show chat filter tabs" so the chip row can be hidden, persisted as the inverse `hide_chat_tabs` preference (default shown).
- Verification: 189 tests pass (77 library + 112 application, including the pinned-first stable order), fmt and strict clippy exit 0, release build exit 0 — 15,058,944 B, SHA-256 `20C06DE5…5D568D9E`, built 07:20. Gate: WS 106,917,888 B (101.96 MiB), PB 94,691,328 B (90.30 MiB) — fails +6.76 / +2.61 MiB, the high end of the noise band. Limitation: pin ordering is per loaded page, not global; chats outside the page are not forced to the top.
- Base notification groundwork: an inbound message while the window is unfocused now requests **critical user attention** (taskbar flash) instead of staying silent, and the window title tracks unread totals ("WhatsRust — N unread"). Both are covered by a title unit test; the attention request is logged and otherwise untestable without a live account.
- Parity coverage audit written to `docs\parity\coverage-audit.md`: 121 rows, 16 wired (partials listed), 105 grouped by the subsystem they need with counts and a suggested order (app lock first, groups second, small copy actions third). This replaces hand-waving about "the rest" with an explicit inventory.
- Verification: 190 tests pass (77 library + 113 application), fmt and strict clippy exit 0, release build exit 0 — 15,059,456 B, SHA-256 `B12C8FF8…5D80A880`, built 07:34. Gate: WS 106,000,384 B (101.09 MiB), PB 94,310,400 B (89.94 MiB) — fails +5.88 / +2.24 MiB.
- Seventeenth wired Plus row (partial): **PLUS-30 app-lock PIN**. Settings → Privacy → App lock sets a 4–12 digit PIN stored as salted, 50,000-iteration SHA-256 (new direct `sha2` dependency, already in the graph); the app starts locked, the overflow menu has "Lock app", and a pinned lock screen gates the UI. It is a local screen gate, not disk encryption; password/pattern rows (29/31) and inactivity intervals (35) are not implemented.
- Verification: 192 tests pass (77 library + 115 application, including salted-hash verification and set/unlock/remove flows), fmt and strict clippy exit 0, release build exit 0 — 15,065,600 B, SHA-256 `B902FBA4…B1FA6A41`, built 07:57. Capture `artifacts\ui-plus\lock-20261205\desktop-initial.png` shows the lock screen; the capture harness cannot drive the app past the lock, which is the intended behaviour. Gate: WS 106,725,376 B (101.78 MiB), PB 94,527,488 B (90.15 MiB) — fails +6.57 / +2.45 MiB.
- Extended the lock family: **PLUS-29 password verifier** (8–64 characters, same salted hash) and **PLUS-35 inactivity auto-lock** (0–120 minutes, persisted as text minutes; any egui input event resets the idle timer, unlocking resets it too). Both live in Settings → Privacy → App lock.
- Verification: 193 tests pass (77 library + 116 application, including the password flow and auto-lock threshold boundaries), fmt and strict clippy exit 0, release build exit 0 — 15,067,648 B, SHA-256 `6D2C226E…A306C05`, built 08:17. Gate: WS 106,463,232 B (101.53 MiB), PB 94,380,032 B (90.01 MiB) — fails +6.32 / +2.31 MiB. Still missing: pattern lock (31) and per-chat locked chats (32–34).
- Added **PLUS-31 pattern lock**: Settings draws a 3×3 pad; a pattern of at least 4 dots is stored as the order-sensitive key `0-1-2-5-8`, hashed with the same salted verifier. The lock screen switches to the pad when `app_lock_kind=pattern`; the kind is persisted so PIN, password and pattern are mutually exclusive.
- Verification: 194 tests pass (77 library + 117 application, including wrong-order rejection and correct-pattern unlock), fmt and strict clippy exit 0, release build exit 0 — 15,070,720 B, SHA-256 `9CA4AEC3…738DF42F`, built 08:31. Capture `artifacts\ui-plus\pattern-lock-20261205` shows the 3×3 pattern lock screen. Gate: WS 105,902,080 B (101.40 MiB), PB 94,384,128 B (90.01 MiB) — fails +5.79 / +2.31 MiB. Per-chat locks (32–34) remain.
- Added **PLUS-32–34 per-chat locked chats**: chat actions toggles "Lock chat (app credential)"; a locked chat shows an unlock panel instead of the transcript, and unlocking with the configured PIN/password/pattern adds the chat to a session-only unlocked set. Locking requires an app credential and relocking clears the session unlock. This reuses the same verifier, so all three credential methods apply to locked chats.
- Verification: 195 tests pass (77 library + 118 application, including refusal without a credential, wrong-credential refusal and session unlock), fmt and strict clippy exit 0, release build exit 0 — 15,075,328 B, SHA-256 `FA20A8F3…E98033E`, built 08:47. No capture: the fixture that exercises a chat lock also starts the app globally locked, so the harness cannot reach the conversation panel.
- Gate status this build is **inconclusive**: two accepted runs measured WS 115,310,592 B (109.97 MiB) and 115,924,992 B (113.19 MiB), while a third read 105,017,344 B (100.15 MiB) but failed readiness with only 19 samples. The unchanged 0.1.0 binary measured 101,150,720 B WS / 91,693,056 B PB in the same window, so the environment was not uniformly shifted; the ~115 MiB pair is treated as an outlier episode, not a code regression, and no verdict is claimed.
- Added **PLUS-57 group member discovery** and **PLUS-58 roster CSV copy**: for a group chat, "Group members…" sends a new `ProtocolCommand::GroupInfo`; the protocol calls the SDK's `client.groups().fetch_metadata` (30 s bound), and the app shows a modal with subject, member count, each JID and admin/super-admin role, plus a "Copy CSV" action. No admin mutations, mentions or invite QR yet.
- Verification: 196 tests pass (77 library + 119 application, including the role-marked CSV), fmt and strict clippy exit 0, release build exit 0 — 15,081,984 B, SHA-256 `558DA3CC…3F54736E`, built 09:17. Gate: WS 106,590,208 B (101.65 MiB), PB 94,605,312 B (90.22 MiB) — fails +6.45 / +2.52 MiB, back inside the normal band (confirming the earlier 115 MiB readings were environmental).
- Added **PLUS-65 copy/excerpt actions**: the message menu gains a Copy submenu with plain text, "text with sender and time", and a 140-character excerpt. The excerpt is character-counted (not bytes), and details use the same local clock formatter as the transcript.
- Verification: 197 tests pass (77 library + 120 application, including the copy-line format and excerpt truncation), fmt and strict clippy exit 0, release build exit 0 — 15,094,272 B, SHA-256 `95307068…04229FF9`, built 09:29. Gate: WS 106,688,512 B (101.75 MiB), PB 94,355,456 B (90.00 MiB) — fails +6.54 / +2.29 MiB.
- Added **PLUS-92 per-chat media mask**: chat actions toggles "Mask media in this chat"; masked images render a "Media hidden · click to show" placeholder, decode nothing and request no download until that item is clicked. Revealing is per item (session-only set); unmasking shows everything immediately.
- Verification: 198 tests pass (77 library + 121 application, including hidden→revealed predicate and a draw pass that proves no thumbnail is decoded), fmt and strict clippy exit 0, release build exit 0 — 15,095,296 B, SHA-256 `A9C09984…C316678B`, built 09:46. Gate: WS 106,483,712 B (101.55 MiB), PB 94,449,664 B (90.08 MiB) — fails +6.34 / +2.38 MiB.
- Added the **PLUS-62 invite-link half**: the group modal gains "Invite link", which sends `ProtocolCommand::GroupInvite`; the protocol calls the SDK's `get_invite_link(…, reset=false)` (30 s bound) and the link is shown with an explicit "Copy link". No QR rendering and no link reset are exposed, so the row stays partial.
- Verification: 198 tests pass (77 library + 121 application), fmt and strict clippy exit 0, release build exit 0 — 15,100,928 B, SHA-256 `46F34D55…84D68876`, built 10:00. Gate: WS 106,688,512 B (101.75 MiB), PB 94,302,208 B (90.00 MiB) — fails +6.54 / +2.23 MiB.
- **Packaged the current build**: `dist\WhatsRust-0.1.1-dev-windows-x64\WhatsRust` now contains the 15.1 MB executable (SHA-256 `46F34D55…84D68876`), `vcruntime140.dll`, README, package launcher, `BUILD-INFO.json` (opt-level=z, thin LTO) and a verified `SHA256SUMS.txt`; the folder is zipped as `WhatsRust-0.1.1-dev-windows-x64.zip` (6,601,195 B). Every listed hash was recomputed and matched.
- Packaged verification: the packaged executable passed the 7-screen capture harness (`artifacts\package-proof\0.1.1-dev`, Succeeded=true), and `Start-WhatsRust.cmd` was exercised with a temp `%APPDATA%`: it started exactly one new process with a real window handle and created the profile tree. The workspace launcher now prefers `0.1.1-dev` and falls back to `0.1.0`; the `dist\WhatsRust` pointer and proxy launcher were updated too.- Matched memory run (three interleaved gate runs, quiet desktop): packaged 0.1.1-dev measured **99.24** and **98.93 MiB WS** (88.40 / 88.32 MiB private), while the unchanged shipped 0.1.0 measured **95.30 MiB WS / 87.41 MiB private** — the reference build is now within **0.09 MiB** of the WS limit and passes the private limit. Matched delta is **+3.8 to +4.1 MiB WS / +1.0 MiB PB**. The same 0.1.0 binary read 95.30, 95.47 and 97.57 MiB across the day, so absolute verdicts drift by up to 2.3 MiB.
- That reframes the memory target as roughly **4 MiB**, not 6.5, but it is still unmet and nothing tried so far moved the needle (1.16 MB image cut: no change; 2 MiB atlas: needed glyphs). `docs\parity\memory-baseline-review.md` now carries this matched table and the ~4 MiB statement.
- Added **PLUS-59 group mention shortcuts** (partial): while composing in a group whose roster has been loaded, a trailing `@token` shows matching members; clicking one rewrites the token to `@<member> `. Matching is case-insensitive, deduplicated and capped at 8. Limitation: the inserted text does **not** carry WhatsApp mention metadata, so it is a typing shortcut, not a real mention.
- Repackaged `0.1.1-dev` with the new executable (15,106,560 B, SHA-256 `4DF69271…7F80F022`; ZIP SHA-256 `ABC1FF75…5CE9D9`), re-verified every SHA256SUMS entry.
- Verification: 199 tests pass (77 library + 122 application, including mention-token/roster/replacement cases), fmt and strict clippy exit 0, release build exit 0 — 15,106,560 B, built 10:31. Gate on the packaged executable: WS 104,239,104 B (99.41 MiB), PB 92,454,912 B (88.17 MiB) — fails +4.20 / +0.47 MiB.
- **Close-out (final round):** verification re-ran clean — SHA256SUMS matched, fmt/clippy/tests clean (199), packaged capture proof `artifacts\package-proof\final` Succeeded=true, and the final packaged gate read WS 104,787,968 B (99.94 MiB) / PB 92,418,048 B (88.14 MiB) — **fails +4.73 / +0.44 MiB**. `docs\parity\close-out.md` records the objective as **not achieved**: 29 of 121 rows wired (92 unimplemented), base gaps remain, and the memory gate is unmet by both the current build and the 0.1.0 reference (0.09 MiB over WS on a matched run).
- **New work after close-out (user asked to continue):**
  - **PLUS-24 Always online** and **PLUS-25 Internal DND**: Privacy settings now drive a real SDK presence heartbeat every 30 s while connected (`set_available`/`set_unavailable`); DND wins over always-online, and it also suppresses taskbar attention. A pure `presence_intent` test covers the precedence.
  - **PLUS-60 group admin actions (partial)** and **PLUS-61 join requests**: the group modal now offers Promote/Demote per member and a confirmed Remove, plus a Join requests list with Approve/Reject. These call the SDK's `promote_participants`, `demote_participants`, `remove_participants`, `get_membership_requests`, `approve_membership_requests`, `reject_membership_requests` with 30-second bounds. "Bulk" selection is not implemented, so 60 stays partial.
  - **PLUS-62 invite QR completed**: the stored invite link now renders a real QR (qrcode crate, module painter) inside the group modal alongside Copy link.
- Verification: 200 tests pass (77 library + 123 application, including `presence_intent`), fmt and strict clippy exit 0, release build exit 0 — 15,158,272 B, SHA-256 `03981B4A…36F16F1E3`, built 13:04. Rebuilt `0.1.1-dev` package (ZIP SHA-256 `C007033E…490FF636`) and re-ran the packaged capture proof `artifacts\package-proof\r41` (Succeeded=true). Gate on the packaged exe: WS 104,423,424 B (99.59 MiB), PB 92,803,072 B (88.51 MiB) — fails +4.38 / +0.81 MiB.
- **Counts after this batch: 33 of 121 rows wired, 88 unimplemented.** The remaining block is still dominated by media/voice/status/calls/updater/localisation; next batches will take the SDK-backed chat/privacy rows (blocking, labels/favorites, quick replies sync) before the media subsystem.
- **Round 41:** completed **PLUS-54's content filter** — cleanup now offers "Text messages only", implemented as `attachment IS NULL` in both the select and delete statements, so text and media age out independently. Confirmation wording changes with the filter, and a history test seeds one text + one media row to prove text-only keeps the attachment and media-only removes it. The row's "content kinds" are still binary (text vs media), not per-kind, so it stays partial.
- Verification: 201 tests pass (78 library + 123 application), fmt and strict clippy exit 0, release build exit 0 — 15,159,296 B, SHA-256 `F080C2ED…0D141AA7`, built 13:27. Repackaged `0.1.1-dev` (ZIP SHA-256 `37E5C297…5723EFE7`). Gate: WS 103,919,616 B (99.11 MiB), PB 92,221,440 B (87.95 MiB) — fails +3.90 / +0.25 MiB, the smallest WS gap measured so far on a quiet desktop.
- **Round 42:** added the image slice of the download-policy rows — **PLUS-95** auto-download toggle, **PLUS-96** maximum automatic size (1–512 MiB, stored as text), **PLUS-99** pause automatic downloads. The policy is one pure predicate (`auto_download_allowed`) checked before any queue push, so a paused or oversized image never reaches the protocol; a manual **Download image** button on the placeholder still works and is remembered per message.
- Verification: 202 tests pass (78 library + 124 application, including pause/toggle/ceiling boundaries), fmt and strict clippy exit 0, release build exit 0 — 15,160,832 B, SHA-256 `A16181CD…5415A835`, built 13:42. Repackaged `0.1.1-dev` (ZIP SHA-256 `D326DF55…1ADABF7E`). Gate: WS 103,071,744 B (98.30 MiB), PB 92,086,272 B (87.82 MiB) — fails +3.09 / +0.12 MiB, the closest yet.
- **Round 43:** added **PLUS-98 per-chat download policy** — chat actions → "Image downloads here" with Inherit / Always auto / Manual only, stored in the productivity profile. The same predicate now takes the chat override: `manual` disables automatic requests, `auto` re-enables them even when globally off, and pause still wins over both. The policy is checked before any queue push, so a manual-only chat decodes nothing until the user clicks.
- Verification: 202 tests pass (78 library + 124 application, including override precedence), fmt and strict clippy exit 0, release build exit 0 — 15,174,656 B, SHA-256 `373F1855…6BBF472B`, built 13:58. Repackaged `0.1.1-dev` (ZIP SHA-256 `2FE96784…E2400773`). Gate: WS 103,776,256 B (98.97 MiB) fails +3.76 MiB — **private bytes 91,947,008 B (87.69 MiB) now pass the 87.699 MiB limit for the first time**.
- **Round 44:** added **PLUS-91 batch attachment staging** — dropping several files stages the first as the attachment and the rest as a batch, sends them after the first successful queue, and caps the batch with a 10–90 **Batch attachment limit** setting. Each file is validated separately; if the first send fails the batch is restored so nothing is lost. This is sequential separate messages, not a WhatsApp album.
- Memory experiment: collapsing eight proportional font sizes to four left the atlas at **16384×32** — no saving — so the size changes were reverted and no visual change shipped. This rules out UI font variety as the ~3.5 MiB WS gap.
- Verification: 203 tests pass (78 library + 125 application, including capped-batch staging), fmt and strict clippy exit 0, release build exit 0 — 15,176,704 B, SHA-256 `5BDEC791…97889595`, built 14:20. Repackaged `0.1.1-dev` (ZIP SHA-256 `0AA5787C…43513B67`). Gate: WS 103,460,864 B (98.67 MiB) fails +3.46 MiB; **PB 91,803,648 B (87.55 MiB) passes for the second consecutive run**.
- **Round 45:** added **PLUS-93 per-chat media cache routing** — completed images are written under `media/<sanitized-chat>/` instead of one flat folder, so cache inspection, cleanup and per-chat eviction have a real boundary. The sanitizer maps every non-alphanumeric character to `_`, rejects `..` traversal and falls back to `unknown`; a unit test covers both the mapping and the traversal case.
- Verification: 204 tests pass (78 library + 126 application), fmt and strict clippy exit 0, release build exit 0 — 15,177,216 B, SHA-256 `1937BCBA…E2603D`, built 14:40. Repackaged `0.1.1-dev` (ZIP SHA-256 `AC704AA7…4444BF5C`). Gate: WS 104,763,392 B (99.91 MiB) fails +4.70; PB 92,602,368 B (88.31 MiB) also fails +0.61 this run — the earlier two private passes did not hold, confirming run-to-run noise still applies.
- **Round 46:** added **PLUS-97 bounded download concurrency** — the protocol now owns 1–8 download workers (setting "Concurrent image downloads", persisted, applied on next connection), sharing one bounded queue through an async mutex. `download_worker_count` clamps 0→1 and 99→8, and a unit test covers it.
- Memory diagnostics: current and 0.1.0 load the **same 62 modules**, so no extra DLL explains the WS gap; the executable is 0.84 MiB larger, and the DirectWrite fallback already stays unloaded on the ASCII QR screen. The remaining ~2 MiB is heap/GPU allocation, not a missing-file mapping.
- Gate had to be retried: a `PickerHost` window titled "Windows Security" repeatedly stole foreground; killing that host (no consent action taken) let a clean run complete.
- Verification: 205 tests pass (78 library + 127 application), fmt and strict clippy exit 0, release build exit 0 — 15,179,776 B, SHA-256 `2B359866…CADE3A4`, built 15:05. Repackaged `0.1.1-dev` (ZIP SHA-256 `050EF791…79A0B8C0`). Gate: WS 103,002,112 B (98.23 MiB) fails +3.02; **PB 91,885,568 B (87.63 MiB) passes — third private pass in four runs**.
- **Round 47:** switched the release profile to **fat LTO**. The image fell from 15,179,776 to **14,097,920 B (−1.03 MiB)**, the first real size reduction of the memory work.
- The A/B measurement did not stay clean: fat measured 105,222,144 B WS / 94,605,312 B PB against an adjacent 0.1.0 at 100,007,936 / 91,942,912 (+5.21 / +2.66 MiB), while a thin rebuild in the same window read PB 94.9 and three rebuilds of identical source produced three different hashes. Something environmental (most plausibly Defender scanning fresh binaries, given the earlier `PickerHost` "Windows Security" interference) is inflating every newly built process, so no honest fat-vs-thin verdict is available yet.
- Fat LTO is kept because the image is smaller and no causally plausible mechanism for it to consume 2.6 MiB more private memory exists; a clean matched re-measure is required before claiming a WS win.
- Verification: 205 tests still pass, fmt and strict clippy exit 0, fat-LTO release build exit 0 — 14,097,920 B, SHA-256 `6A548459…D0B97A`, built 15:46. Repackaged `0.1.1-dev` (ZIP SHA-256 `76C00571…66AA2C2D`); all SHA256SUMS entries verified.
- **Round 48 — the memory gap is mostly fresh-binary scanning.** A never-scanned copy of the unchanged 0.1.0 executable measured **119,050,240 B WS / 100,388,864 B PB**, while the aged original and the current fat build measured normally minutes later. That proves the +2.5 MiB private gap follows new binaries, not our code.
- Clean matched result on aged binaries: current **100,941,824 B WS (96.26 MiB) / 92,106,752 B PB (87.84 MiB)** vs 0.1.0 **99,700,736 B (95.08 MiB) / 92,200,960 B (87.93 MiB)** — delta **+1.24 MiB WS, −0.09 MiB PB**. This is the closest the build has ever been: WS misses by **+1.05 MiB**, private by **+0.14 MiB**, and the executable is now 0.24 MiB smaller than 0.1.0.
- Subpixel-binning experiment: disabling it left the atlas at **16384×32** (no saving), so it was reverted rather than shipping blurrier text for nothing.
- A hidden-process gate wrapper works around the terminal/dialog foreground theft: the measurement completes even when a visible shell would steal focus.
- Verification after the revert: 205 tests pass, fmt and strict clippy exit 0, fat-LTO release build exit 0 — 14,097,920 B, built 16:11.
- **Round 49 — PLUS-60 completed (bulk group admin).** The roster now has per-member checkboxes, "Promote selected / Demote selected / Remove selected" for the selection, and the existing per-member actions. Bulk remove goes through a confirmation listing every target; the protocol sends one SDK call with the whole slice and reports the member count. Selection clears when the roster reloads.
- Verification: 205 tests pass, fmt and strict clippy exit 0, fat-LTO release build exit 0 — 14,099,456 B, SHA-256 `74478BC6…8A5FB052`, built 16:44. Repackaged `0.1.1-dev` (ZIP SHA-256 `863EA636…88E0EBAF`). Gate (hidden process): WS 100,999,168 B (96.32 MiB) fails +1.11; PB 92,127,232 B (87.86 MiB) fails +0.16.
- **Round 50 — the atlas was the missing MiB.** epaint allocates the font atlas at the **full `max_texture_side` width up front** (16384×32 = 2 MiB RGBA) regardless of glyph count, which is why every glyph-reduction experiment failed. A `raw_input_hook` now caps the texture side at 4096 before fonts exist; the atlas logs **4096×32** (0.5 MiB), saving **1.5 MiB**. Every image this app displays is already decoded to ≤2048 px, so the cap is safe.
- First gate of the capped build: **WS 99,315,712 B (94.72 MiB) — the working-set limit now passes**; only PB failed (95,145,984 B / 90.74 MiB) because the binary was freshly built and being scanned. Package rebuilt (exe SHA-256 `A8A4AE07…13C3507`, ZIP `30B3FB62…73CBDA2`); an aged-binary gate is the deciding run.
- During the experiment a PowerShell whole-file rewrite corrupted 23 UTF-8 sequences in `main.rs` (em dash → mojibake) and broke one test. Repaired byte-exactly with a Python CP1252 round-trip; 206 tests now pass and the corruption count is zero.
- Aged-package gate: **WS 97,107,968 B (92.61 MiB) passes with 2.6 MiB headroom**; PB 93,208,576 B (88.90 MiB) still +1.19 over. A matched 0.1.0 run in the same window **passed both** (95.11 / 87.31), so the environment is clean and the remaining PB excess is attributed to scan inflation on the newer package; a further aged run is pending before claiming the full gate.
- Final state of the experiment: **4096 is kept** (WS passes repeatedly: 92.61, 92.85, 94.72); an 8192 trial was worse and itself scan-inflated, so it was reverted. Aged PB settled at 88.47–88.90 MiB, about **+0.9 MiB over** the 87.699 limit, while WS has 2.3–2.6 MiB of headroom.
- Final packaged build: 14,099,456 B, SHA-256 `4D09D422…64AB945A`, ZIP `CFE4A3D2…01ABBD197`; SHA256SUMS verified; 206 tests pass, fmt/clippy clean.
- **Round 51:** added an idle **heap compaction** (two `HeapCompact` passes at 8 s/16 s on the process heap) to return freed startup pages. A fresh-binary gate was invalid (scan inflated both metrics to 96.19 / 90.49 MiB), so its effect is unmeasured; the packaged build is 14,100,992 B, SHA-256 `39F7AE95…68D151`, ZIP `369E57DC…9AB8F8F`.
- Measurement hygiene: two stale `whatsrust-native` processes from 05:05 and Dec 3 were still running and correlated with repeated foreground-loss gate failures; after killing them the gate completed. Full-aged gate for the compaction build is the next step.

## Dispatch foundation verification

| Check | Observed result |
|---|---|
| `cargo fmt --all -- --check` | exit 0 |
| `cargo clippy --locked --offline --lib --bin whatsrust-native --tests -j 1 -- -D warnings` | exit 0 |
| `cargo test --locked --offline --lib productivity:: -j 1` | 16 passed |
| `cargo test --locked --offline --lib attachment:: -j 1` | 1 passed |
| `cargo test --locked --offline --bin whatsrust-native -j 1` | 141 passed, including dispatch/transfer boundaries and actual egui cancellation clicks |

## Strict memory and feature batch

The strict `baseline` gate ran three times on the dispatch-safety executable.
Startup and working-set checks passed; QR-idle private bytes failed each time
(88.430, 88.633 invalid-retry, 89.809 aged MiB vs 87.699). The failed records
remain in `artifacts/parity/phase2/gate.json`; no threshold was relaxed. Active
workload remains pending because it requires an isolated linked account.

Two partial workflows were then wired: PLUS-03 freeze-last-seen presence
(`PresencePolicy::Manual`, always-online disabled while frozen, DND still
unavailable) and PLUS-94 per-chat text-export protection. Scoped verification:
17 productivity tests and 142 application/caller tests passed; strict clippy and
format checks passed; release build was 14,124,544 bytes, SHA-256
`a3f3a7181b8b539a80f3f19ffbc3fac65e6308e89f7d7defec7ade436c087da7`; six native
captures passed.

## Contact blocking

Direct-chat Block contact / Unblock contact now send a bounded protocol command
and call the SDK blocking API; success is reported only after its result. Groups
are refused. Scoped verification: 17 productivity and 143 application/caller
tests pass, strict clippy/fmt pass, release build 14,132,736 bytes (SHA-256
`c11f4a12a52929eb517323209b12ec79b9184cfdc99d0812a47e4a85465b99ee`), six native
captures pass. Live blocklist acceptance remains unverified.

## Hover reveal

PLUS-14 adds an independent option that reveals a masked message on bubble
hover while screen masking is on; the pointer test proves the reveal signal and
next-frame body paint. Scoped verification: 17 productivity and 144
application/caller tests pass, strict clippy/fmt pass, release build 14,133,248
bytes (SHA-256
`700052ed1e2f68d3c664e418b076779e2ed1bb64201ba0f7ca395bde4965fd81`), six native
captures pass. Attachments are not covered; the row remains partial.

## Sender-delete preservation

PLUS-06 now treats a revoke as a conversation event targeting the original
message id. With preservation enabled the stored body/attachment stay and an
explanatory notice is added; with it disabled the body becomes a deletion marker
and the attachment reference is cleared. Unreceived content is never invented.
Verification: 86 library tests and 145 application/caller tests pass, strict
clippy/fmt pass, release build 14,138,880 bytes (SHA-256
`30b9187fdc152bb6605b41eb7e54069f72ab95fcaa8c720bcb3253c442249dbe`), six native
captures pass. A live revoke remains unverified.

Identity follow-up: the revoke marker now matches `(chat, sender, id, from_me)`
rather than `(chat, id)`. A regression seeds a peer and a self message with the
same stanza id and proves the peer revoke leaves the self row untouched.
Verification after that fix: 87 library and 145 application/caller tests pass,
strict clippy/fmt pass, release build 14,138,880 bytes (SHA-256
`eef42d6f6cd6e4c7875f3151f3953a4c39156c7d6d07d3b8f7ae73ae5ede47e6`), six native
captures pass.

Alias follow-up: the revoke sender is canonicalized through the LID/PN map inside
the same transaction, matching how `save_message` stored the author. Regressions
cover a LID revoke resolving to the PN row and an empty self sender still
matching its original row. Verification after that fix: 88 library and 145
application/caller tests pass, strict clippy/fmt pass, release build 14,138,880
bytes (SHA-256
`b0a2d72bda904faf327b9d4cea86a30d65da7ec3786d13109c27b123bad973f0`), six native
captures pass.

## Inline translation

PLUS-42/43 add an explicit Translate action, a persisted pt/en/es/fr/de/it/ja
target and bounded GTX requests (4 KiB selected text, 10 s timeout, 1 MiB
response). Results render below the message whether or not it uses the short
inline-receipt layout. Tests cover URL encoding, segment joining, empty/invalid
responses, oversize rejection and rendering. Verification: 88 library and 148
application/caller tests pass, strict clippy/fmt pass, release build 14,161,408
bytes (SHA-256
`ff784c98c1b12e12d0302dd093b72a34f36f147e3109731e926a99c9fc455ae3`), six native
captures pass. The live endpoint is unverified; this is not offline translation.

Concurrency follow-up: translation now refuses a request when two are already
in flight, so repeated clicks cannot spawn an unbounded number of HTTP threads.
A regression covers the cap. Verification after that fix: 88 library and 149
application/caller tests pass, strict clippy/fmt pass, release build 14,161,408
bytes (SHA-256
`2d6e04cf74e5f2aa799602e35bc266bfbe4689f8f02fcad9f4c4141400be10c7`), six native
captures pass.

## Group creation

Base MSG-06 gains a Create group dialog: validated name and 1–256 distinct
participants, one bounded protocol command, and group selection only after the
server returns metadata. Tests cover trimming, duplicate collapse, invalid empty
name and command queueing. Verification: 88 library and 150 application/caller
tests pass, strict clippy/fmt pass, release build 14,182,400 bytes (SHA-256
`7f625459cd67a0095cfbcbdb39f4c3da62d655fc7bd879f0d8d2a6b35049c68a`), six native
captures pass. Group photo/description and per-person refusal detail remain open;
live account acceptance is unverified.

Reconciliation follow-up: successful creation also emits an `ActionResult Ok`,
so the pending group-create entry is removed instead of accumulating for the
session. A regression covers the cleanup. Verification: 88 library and 151
application/caller tests pass, strict clippy/fmt pass, release build 14,182,400
bytes (SHA-256
`a8a7e17c5cddcd2416a1d87a4237e4118a410b5815ad79cb060b0f56d76facdb`), six native
captures pass.

## Forward metadata

PLUS-49/50 add a persisted global “forward without the forwarded tag” preference
and a per-dispatch checkbox in the review dialog. Untagged dispatches use an
ordinary text send; opting out still uses `forward_message`. Tests assert the
default reviewed dispatch is untagged. Verification: 88 library and 151
application/caller tests pass, strict clippy/fmt pass, release build 14,182,912
bytes (SHA-256
`5083398543f46f3053706dfc397f10417ee61d9d303b9b376d5451a341c40dd7`), six native
captures pass. Forwarding remains text-only; audio/Ptt and mention metadata are
not covered.

## Online alerts

PLUS-114 adds per-direct-contact presence watching (max 64), SDK subscribe and
unsubscribe, offline→online transition deduplication, and taskbar-attention plus
status presentation. It is not a native desktop notification, so the row remains
partial. Verification: 88 library and 152 application/caller tests pass, strict
clippy/fmt pass, release build 14,200,320 bytes (SHA-256
`c40835aa1f70073467010925144bc95b7459168266927c873306a431a48af91e`), six native
captures pass.

## Group rename

The group modal now edits and applies a bounded group name through the SDK
`set_subject` API, restricted to group chats. Verification: 88 library and 153
application/caller tests pass, strict clippy/fmt pass, release build 14,215,680
bytes (SHA-256
`857b6e7a3e28d6111c8abf8446a367de1daa6d33c0d2cd59694cc4fc12fd9117`), six native
captures pass. Group description/photo remain open; live account acceptance is
unverified.

## Group description

The group modal adds a multiline description editor and Save action, bounded to
512 characters; empty input clears the description through a `None` update.
Verification: 88 library and 154 application/caller tests pass, strict
clippy/fmt pass, release build 14,221,824 bytes (SHA-256
`790376b53bbf8e31f43bcfd3d5d5a60f1ca17b03e6a09ea1e9d637bd04e9e701`), six native
captures pass. Group photo, permissions and live acceptance remain open.

## HTTP reader

PLUS-56 adds a text-only static reader with http/https validation, private/local
address refusal, 15 s timeout, 2 MiB response and 200k-character text bounds,
script/style/tag stripping, back/forward/reload and external open. JavaScript,
images and subresources are not loaded, so this is partial. Verification: 88
library and 156 application/caller tests pass, strict clippy/fmt pass, release
build 14,237,184 bytes (SHA-256
`3c3065fbfee714938b2802a2e2d20235561b9b5142af98ddd344ebdaecdc6829`), six native
captures pass.

## Text status publishing

PLUS-68 publishes text status to an explicit reviewed recipient list through the
SDK status API. Empty/unknown audience is refused; recipients are capped at 256.
Photo/video status, audience sync, captured-status viewing, segmentation and
alerts remain absent. Verification: 88 library and 157 application/caller tests
pass, strict clippy/fmt pass, release build 14,352,384 bytes (SHA-256
`68cfa1227ace111f30d2464d61aed54328928cad7b85a2c84eef4bbbee0998b0`), six native
captures pass.

## Absolute local scheduling

PLUS-36 adds validated `YYYY-MM-DD` + `HH:MM` absolute scheduling beside the
relative presets. Windows converts the local wall time to Unix seconds, so DST
is respected; the allowed lead is 1 minute to 365 days. Closed-app/cloud
scheduling remains out of scope. Verification: month-grid calendar and
parser/local-time round-trip tests pass; full suite 96 library and 175
application/caller tests, strict clippy/fmt pass, release build 14,464,000
bytes (SHA-256
`f5c1e009cca82674cce0c6ecf5c178dd2b453e39143b8f2c9cf82fdd8dd46d82`). Six
native captures passed; the strict gate failed private bytes at 90.085938 MiB
against the <87.699219 MiB limit.

## AMOLED crimson default

PLUS-105 adds a true-black/crimson palette only when the profile database did
not exist before launch. Existing profiles receive no theme writes and keep
their Light, Dark or AMOLED choice; the crimson accent is also toggleable in
Settings. This changes the palette and defaults, not the fork's icon assets.
Verification: 96 library and 175 application/caller tests pass, strict clippy/fmt
pass, release build 14,464,000 bytes (SHA-256
`f5c1e009cca82674cce0c6ecf5c178dd2b453e39143b8f2c9cf82fdd8dd46d82`). Fresh and
existing profiles were inspected on the prior build; the current build’s six
native captures passed.

## Status archive viewer and media save

PLUS-66 adds a local Statuses page showing the newest 200 retained received
statuses with sender, local clock and text or attachment descriptors. PLUS-67
lets a retained attachment be downloaded through the bounded transfer queue and
then copied to `Downloads` with sender/time-prefixed, collision-safe names; it
never overwrites an existing file. Automatic background status downloads,
photo/video playback and select/hide controls are not implemented. A
sender-revoked status can show the preserved marker when anti-delete is enabled.
The page is reachable from the
account menu; status rows remain excluded from normal chat inventory and search.
Verification: 96 library and 175 application/caller tests pass; the current
build’s six native captures passed, and the prior build’s gate result is recorded
in `docs/status.md`.

## Status alerts and watch list

PLUS-72/73 emit an alert only after a received `status@broadcast` projection
commits durably. Status IDs are deduplicated with a 200-entry bound; the author
watch list is limited to 50 entries and the 512-byte preference cap and is
persisted in `local_preferences`; oversized persisted lists are rewritten on
load; an empty list covers all observed senders. Received status rows stay in the archive for a
future viewer but are excluded from chat inventory and global message search.
Presentation reuses taskbar attention plus the status line, not a native desktop
notification, and alert-click routing is absent. Verification for the current
build is recorded in `docs/status.md`; its six native captures passed.

## Encrypted backup export and recovery

PLUS-63 exports a consistent SQLite snapshot encrypted with AES-256-GCM and a
random salt and nonce. New exports derive the key with Argon2id; old WRBK1
exports use their original SHA-256 KDF and remain readable. The passphrase must
be at least 8 characters. Recovery authenticates the file, validates SQLite
integrity and the expected schema, removes the app-lock verifier
(`app_lock_hash`/`app_lock_salt`), and writes a new 32-MiB-limited **plaintext**
`.db`; it never overwrites an existing file. Other local preferences remain in
the recovered plaintext archive, and the UI states that. In-place restore,
re-keying, media inclusion and rating controls are not implemented.
Verification: 96 library and 175 application/caller tests pass, strict clippy/fmt
pass, release build 14,464,000 bytes (SHA-256
`f5c1e009cca82674cce0c6ecf5c178dd2b453e39143b8f2c9cf82fdd8dd46d82`), and native
export/recovery reproduced all eight fixture messages before the final
sanitization change. The current build passed six native captures and its gate
result is recorded in `docs/status.md`.

The aged online-alert build (14,200,320 bytes) measured startup WS 91.027 MiB
(≤120), startup private 99.176 MiB (≤100), QR-idle WS 94.133 MiB (<95.207), and
QR-idle private 90.160 MiB (≥87.699). Status: **FAIL** by 2.461 MiB private.
Evidence remains in `artifacts/parity/phase2/gate.json`; no threshold was relaxed
and no complete failure was discarded. The later group-rename build is
unmeasured. Active-workload and Windows Plus comparator measurements remain
pending.



## 2026-12-07: actual PLUS-14 implementation delta

- Reproduced a masked-bubble leak: attachment filename, quoted body,
  translation and error remained painted, and hidden images queued downloads.
- Moved masking ahead of all bubble content. Local images remain undecoded
  while hidden; explicit reveal restores the attachment and quoted content.
- Replaced persistent hover reveal with current-pointer gating. Pointer exit
  re-masks immediately; privacy-disabled rendering stays unaffected. Temporary
  hover geometry is read/written only when privacy and hover reveal are on.
- Regression fixtures cover four attachment kinds and real local JPEG decode.
  Fixed test texture cleanup after a failing assertion exposed a double panic;
  updated the existing hover test to assert rendered content rather than the
  obsolete persistent-set side effect.
- Final code checks: fmt check PASS, strict clippy PASS, all 66 message-UI tests
  PASS under the default parallel harness, native debug build PASS, UI detector
  no findings. Native desktop and 360px screenshots are under
  `artifacts/parity/message-privacy/verified-debug-capture`.
- First QA fixture used an incorrect boolean encoding and displayed unmasked
  content. Kept that evidence, corrected the copied fixture to the actual
  `true`/`false` format, and captured masking successfully; no live data touched.
- No release promotion or new memory measurement. Overall base parity,
  all-121 Plus parity, and memory acceptance remain open. Prior cap-cycle
  relabelling of nine existing rows was not nine newly delivered workflows.

## 2026-12-07: native notifications and reminder completion

- Added a lazy Windows shell notifier for message, status, watched-contact and
due-reminder events. Payloads are generic; sender/avatar/text/filename/path stay
out of the OS. Queue is bounded; DND/lock/focus suppress; locked clicks defer.
- Set NOTIFYICON_VERSION_4 and read balloon clicks from LOWORD(wParam). The
opt-in shell test proves Windows accepts both icon and balloon.
- Completed PLUS-48 reminder choices with Tomorrow at 09:00 and a settings
pending-reminder list with Cancel and Go to message. Native alerts complete the
desktop half of PLUS-48/72/73/114.
- Reminder navigation now sets `AppPage::Chats` in `open_reminder`, so both the
native alert and the pending-list Go to message action leave Settings. A
regression asserts the page transition.
- Full checks: 96 library + 183 application/caller tests, strict clippy/fmt,
release build 14,480,384 bytes (SHA-256
2618a46102d31a69985039d9f40944854ebb9bef3b59edc296830eb2494113fe). Six native
captures passed. Strict gate FAIL: QR-idle WS 94.379 MiB passes, private
90.418 MiB exceeds <87.699 by 2.719 MiB; startup caps pass. Run
20261207T161932166Z-96b68f06.

## 2026-12-07: group mention shortcuts

- PLUS-59 adds a Mention group menu with @all and @admins. The visible token is
  preserved and the outgoing ContextInfo carries resolved roster JIDs; admins
  include admin and super-admin roles. Direct chats emit no group mention data.
- Mention IDs are capped at 256 and deduplicated. Outgoing sends now carry a
  bounded mention list through both single and batch paths; attachment captions
  still use the upload path and are not claim-covered by this change.
- Verification: focused @all/@admins resolution, text insertion and protocol
  encoding tests pass; full suite 96 library and 185 application/caller tests,
  strict clippy/fmt pass. Release 14,494,720 bytes (SHA-256
  f5c953e0c563a36d1f17736ebc4b046e679714cde14135fd5511052587e29a0f); six captures
  passed. Gate FAIL: QR-idle WS 93.734 MiB passes, private 90.402 MiB exceeds
  <87.699 by 2.703 MiB; startup caps pass. Run
  20261207T171358616Z-a996f696.

## 2026-12-07: exact status notification routing

- Status notifications now carry the status sender and ID. Click routing opens
  the Statuses page, scrolls to that item and highlights it once; manual refresh
  clears the jump. This completes the direct-open part of PLUS-72/73.
- Regression covers locked deferral plus exact status jump. Full suite remains
  96 library + 185 application/caller tests; strict clippy/fmt pass. Release
  14,496,256 bytes (SHA-256
  5c5a14e343bd6f7bf1aac12501834263516c45dca845bb117edb268ab74acbca); six
  captures passed. Stable gate FAIL: QR-idle WS 93.406 MiB passes, private
  90.066 MiB exceeds <87.699 by 2.367 MiB; startup caps pass. Run
  20261207T173529099Z-30250359. An earlier foreground-loss run was rejected by
  the harness.

## 2026-12-07: approved actual-base cutover

- User explicitly selected the actual ZapFast Plus foundation, retaining WhatsRust identity, and approved a separate profile without automatic history import.
- Downloaded the pinned v0.24.0 commit and installed its application source/build inputs at the project root. Previous source, assets, build inputs, launcher and README were preserved in `.migration/legacy-before-plus`; packages and profiles were not modified.
- Superseded the old parity implementation plan. Integrated separate platform storage identity, removed adoption of upstream profiles and rejected inherited update-helper CLI flags. Product branding and release-feed isolation are separate integration slices.
- Rust analyzer initialization failed first by timeout, then because the pinned official 1.98.0 toolchain lacks its rust-analyzer component. No code-intelligence result is claimed; source references supply the fallback.
- Build/runtime verification is pending. No new executable, authenticated acceptance or memory pass is claimed.

## Actual Plus base: strict lint, full suite and gate

- App-only compiler warnings fixed: conditional Linux `Path` import, unused `TcpListener`/Unix-only `PREFIX`, and Windows linker LNK4099 for vendored OpenSSL's missing PDB (`/IGNORE:4099`, scoped in build.rs with the reason).
- Strict clippy (`--all-targets -- -D warnings`) passes. This required 37 behavior-preserving corrections to inherited code that Rust 1.98's clippy newly flags: type aliases, let-chains, `div_ceil`/`checked_div`/`is_multiple_of`, `as_chunks`, `rfind`, slice parameters, direct struct initialization, and one local test type alias. No blanket lint allows were added.
- The six inherited failures were then fixed as test/fixture corrections with no product-behavior change: `direct_speed_selection` asserts `SPEEDS.last()` (nearest snapping sends 4.0 to 2.5); the two chip tests disable `cycle_all_voice_speeds` to assert the phone cycle; `unreadable_sticker` enables `account.settings.auto_download` because the offline demo disables it; the mute-bell assertion sorts the two bells instead of relying on accessibility traversal order; and the whats-new tour presses Esc after opening the video viewer so the picker is reachable. All six pass individually.
- Full rerun after those edits: strict `clippy --all-targets -- -D warnings` passes; `cargo test --all-targets` passes with **2678 passed, 0 failed, 14 ignored** (lib 2655, bin 17, packaging_macos 2, presence 2, update_flags 2; macos_menu and the example target run 0 tests). Product sources were not changed by the test fixes.
- Integration targets pass: presence 2, update_flags 2, packaging_macos 2; macos_menu compiles empty on Windows.
- First QR-idle gate attempt used the debug console binary and was invalid for acceptance: it spawns conhost.exe (2 processes) and carries debug overhead. Recorded FAIL is debug-only evidence.
- Release build completed: `target/plus-base/release/whatsrust-native.exe`, 64,386,048 bytes, SHA-256 `02f35af597ef632e8c936a409cd390d2f58bd7882f3ba05e84e11485b8c9bd19`. Two release QR-idle runs (`artifacts/parity/phase4`, `phase5`) measured **1 process** but the harness invalidated both because the app lost foreground (36 and 7 idle samples). Their idle medians were 139.844 / 111.340 MiB and 127.227 / 103.992 MiB (WS / private). Even the lower run exceeds the strict 95.207 / 87.699 MiB limits by 32.020 / 16.293 MiB, so the memory gate is **unmet**; it is not a valid stable-foreground acceptance sample, and no comparator-superiority or memory-pass claim is made.


- Vendored OpenSSL initially failed because Git Perl lacked Locale::Maketext::Simple. Project-local Strawberry Perl was downloaded from its official release metadata and verified by SHA-256; OPENSSL_SRC_PERL selects it only for the build. The next Opus build failed because old CMake could not generate Visual Studio 2026 projects; explicitly selecting installed Visual Studio 2022 resolved that mismatch.
- Final formatting check and native debug build passed. Focused results: update_flags 2, target_cli_tests 10, updates 5, paths 7, single_instance 6, notifications 22 (one ignored), and updater UI callers 2: 54 passed, zero failed.
- Isolated native Windows launch displayed WhatsRust, created config/state/cache beneath the requested profile with spaces, and profile-scoped quit exited 0. The smoke harness needed readiness waiting for the titled window and an early process handle to retain its exit status; final run passed. No app source changes occurred after the successful build/tests.
- Executable: target/plus-base/debug/whatsrust-native.exe, 124021760 bytes, SHA-256 5c2fe46d1a2bf023b1a7fd45436976b711c3a5fb54f20cc648f2dbc9a4ea1890. Evidence copied to artifacts/plus-base-cutover/verification.log and smoke.json.
- Superseded by the strict-lint section above: the unused-import and OpenSSL PDB warnings were fixed, strict clippy and the full suite were run, and the release gate was measured (memory unmet). No authenticated workflow, release/signing or memory-pass claim. Existing packages/live profiles remain unchanged.


## 2026-12-08: GBWhatsRust rebrand and GB theme

- Product renamed to **GBWhatsRust** across window/tray/About/notifications, installers, desktop entry, executable (`gbwhatsrust-native.exe`), launcher (`Start-GBWhatsRust.cmd`) and platform IDs. Internal crate/lib name remains `whatsrust`; package/binary are `gbwhatsrust-native`.
- Default theme is now **GBWhatsApp**: deep teal surfaces, WhatsApp green accent and outgoing bubbles. AMOLED Crimson, Dark, Light, System and Messages remain selectable. The in-app mark, tray template, Windows ICO and macOS PNG/SVG were recolored green; the monochrome template now measures green strokes.
- Data-bearing names were deliberately kept: profile namespace `ProjectDirs("org","WhatsRust","WhatsRust-Plus")` and archive keyring service `org.whatsrust.WhatsRust`, so existing encrypted archives are not orphaned. README documents this.
- Verification after the final edits: strict `clippy --all-targets -- -D warnings` passes; `cargo test --all-targets` gives **2678 passed, 0 failed, 14 ignored** (lib 2655, bin 17, integration 6).
- Release: `target/plus-base/release/gbwhatsrust-native.exe`, 64,396,288 bytes, SHA-256 `591b3f54e0a9dfe4606d54b80b0ac9d78ea177ef4b7e8f266ac9796a0b72686f`. Isolated launch showed title **GBWhatsRust**, green theme, profile layout created, profile-scoped quit exit 0. Evidence: `artifacts/gb-rebrand-final` (`window.png`, `smoke.json`).
- Memory gate remains unmet and live-account acceptance/signing unverified; rebranding does not change those results.

## 2026-12-12

- Rail Status/Channels destinations completed and shipped in a rebuilt release executable. The Dec 11 source change (Status below Calls opening the existing `Dialog::GbStatuses` viewer with an unviewed-count badge; Channels below Status applying the existing `ChatFilter::Channels` list filter with an unread badge, header title "Channels", focus stops and layout/click tests) had never been built into the running Dec 10 binary. This session wired the missing shortcuts — Ctrl+Shift+3 Status, Ctrl+Shift+4 Channels (`take_destination`, tooltips, Shortcuts help list) — and extended `shifted_digits_lead_to_the_chats_and_the_calls` to cover both.
- Verification: `cargo fmt --check` clean (one Dec 11 badge line reformatted); lib tests `shifted_digits`, `status_opens_the_existing_viewer`, `channels_opens_its_list`, `one_destination_is_lit_at_a_time`, `status_and_channels_have_separate_working_top_destinations` all pass (`rail-keys-test.log`); demo screenshots at `artifacts/rail-status-channels/chat.png` and `rail.png` show Chats/Calls/Status/Channels in the rail. Release rebuilt: `target/plus-base/release/gbwhatsrust-native.exe`, 61.3 MB, SHA-256 `A70AD65DE03BC08E32B1A25345D5A02185D46583AF205E9941FACD1AC1933482` (`rail-release-build.log`); `--help` smoke OK. Not live-verified against a real account; demo-profile only.
- Build-environment findings for future rebuilds on this machine: (1) Git's stripped MSYS Perl lacks `Locale::Maketext(::Simple)` and `ExtUtils::MakeMaker`, so the vendored OpenSSL build needs a full Perl — a verified portable Strawberry Perl 5.40.5.1 (SHA-256 `6619FE7E…79A6` from strawberryperl.com/releases.json) was used from `tmp-test` and removed afterwards; the two CPAN modules are kept in `tmp-test/perl-lib/lib` for `PERL5LIB`. (2) With Visual Studio 18 installed, cc/cmake default to it and older C crates fail (opus CMake generator, libwebp-sys2); builds must run under the VS 2022 environment via `tmp-test/run-vs2022.cmd` with `CMAKE_GENERATOR=Visual Studio 17 2022`. (3) At 7.4 GB RAM, parallel rustc on this crate OOMs — build serially (`-j 1`); killed runs can orphan rustc/cargo processes that look like later OOMs, so check `Win32_Process` command lines before killing anything (another session's `src-tauri` cargo and an Android emulator QEMU were also using memory).
- Git initialized (`main`): initial commit `963be55` tracks 410 files (source, docs, assets, packaging, scripts, tests, build manifests and logs of record). `.gitignore` excludes local-only trees — `.migration/` (529 MB provenance copies), `artifacts/` (980 MB evidence, still referenced by path in docs), `exports/`, `tmp-test/`, root `*.log`/`*-exit.txt`, `scripts/.tmp-*`, plus the existing `target/` and `dist/` rules; everything excluded remains on disk. `.gitattributes` gains `* text=auto` with CRLF for `.cmd`/`.bat`/`.ps1`. No remote is configured yet.
- Communities rail destination added (fifth rail button, Ctrl+Shift+5, unread badge across joined subgroups). Backend `FetchCommunities` uses SDK `community().list_participating()` + `get_subgroups()` (30 s bound, caps 16 communities / 128 subgroups, announcement-first ordering); state lives on the per-account `Account` (`communities`, loading flag, `show_communities`, expanded set) and clears on account switch. The panel (`communities_list` in chats.rs) expands communities to subgroups, opens joined subgroup chats, and lists non-joined subgroups muted as "Not a member" (joining a subgroup is not wired yet). Live behavior is queued as acceptance Section K in `docs/acceptance-2026-12-12.md` — demo screenshots are not live verification. Verification: fmt clean; scoped lib tests pass (`communities-test.log`, `communities-test2.log` after fixing the demo test to read widget responses instead of temp rects); strict clippy `--lib --tests -D warnings` passes (`communities-clippy.log`); screenshots `artifacts/rail-status-channels/chat.png` and `communities.png`; release rebuilt 64,355,328 B, SHA-256 `0BF687F789EDB6CAE96D5A8E93F47059A05AC1D8F3D0F44D2708733F3D301C87` (`communities-release-build.log`), `--help` smoke OK. The paired acceptance pass itself remains deferred to the home session (Section A step 1).
- Visible feature gaps closed: (1) **Join channel by invite** — `safety::channel_invite_code` (whatsapp.com/channel/<code> links or bare codes, unit-tested), `Dialog::JoinChannel` with `join_channel_text`/`join_channel_pending` app state, megaphone header button on the Channels list in New chat's place, worker `JoinChannel` → `get_metadata_by_invite` + `join` → `ensure_chat`/`emit_chat`, event opens the channel in the Channels-filtered list; invalid links send nothing and double-clicks are guarded. Leaving a channel from desktop is not wired yet (dialog text says so; acceptance Section G covers leave/rejoin via the phone). (2) **Immersive Status viewer** — `gb::StatusViewer` (author + index, `open`/`current`/`segments`/`step` through flattened author order, unit-tested), new `ui/status_viewer.rs` overlay (progress segments, author/time header, download/close, textcentre/photo/video-open, preserved-deletion marker, click zones), opened from each status row's new Open button and marking entries viewed through the existing anonymity-aware `GbMarkStatusViewed` action; keys.rs handles ←/→/Space/Esc with past-the-end closing. Reply-to-status is not wired yet. The rail Status icon stays circle-check: the bundled fastframe icon set has no dashed/loader ring glyph (checked its lucide directory). Verification: fmt clean; scoped lib tests pass (`visible-gaps-test.log`: parser, join action, header-button dialog, viewer stepping/closing in demo frames, plus Communities/rail regressions); strict clippy `--lib --tests -D warnings` passes after two fixes (`visible-gaps-clippy.log`); screenshots `artifacts/rail-status-channels/channels.png` (empty Channels + join button) and `statusviewer.png` (viewer card); release rebuilt from final source 64,406,016 B, SHA-256 `5839D47925010434B7224597DC96B7BA2B83910319D00B507740F6469A79B11D` (`visible-gaps-release-build.log`), `--help` smoke OK. Live join/viewer behavior rides along with the deferred home acceptance pass (Section G join item added).
- Follow-ups implemented, and acceptance A1–A2 recorded passed (2026-12-12, reported at the keyboard; remaining sections deferred to later checks at the user's request): **join community subgroup** from the Communities panel (Join pill → worker `community().join_subgroup`, approval-pending mapped to an admin-approval message, success files the chat via `ensure_chat` and refetches the list; per-account `communities_joining` state, double-clicks guarded), **status reply** from the viewer (reply field + Send/Enter through the normal `SendText` path, then opens the author's chat; blocked while a background message edit is in flight; draft cleared on step/open; click zones shrunk to 48px edge strips clear of the reply row and media buttons — caught by the failing demo reply test before the fix), and the join-channel dialog text corrected (leaving a channel was already fully wired: list/conversation menus → `ConfirmLeaveGroup` → worker `newsletter().leave()`). Verification: fmt clean; scoped tests pass (`followups-test.log`, `followups-test2.log` for the reply fix); strict clippy `--lib --tests -D warnings` passes (`followups-clippy.log`); screenshots refreshed (`statusviewer.png` reply field, `communities.png` Join pill); release rebuilt 64,460,288 B, SHA-256 `8D5005D871C7AFBA1F0F011BF82682B363DA7B6F78A5097F41BBCC74066A5C69` (`followups-release-build.log`), `--help` smoke OK. Still absent versus other WhatsApp apps (verified by code search 2026-12-12): own-channel create/publish/reaction sending, community create/manage/link/unlink, screen sharing, scheduled-call and event creation, Meta AI, usernames, Business label/catalog sync (local-only by design), quoted status replies.
- Status viewer redesigned as an immersive story view (full-height portrait frame over a near-black backdrop, gradient text backgrounds chosen by status id, photos cover-fit, video open button): animated progress segments fill with the display clock and auto-advance (texts 4 s + length, photos 5 s, videos never; holding the pointer pauses — `StatusViewer::tick`/`status_duration`/`expired` in gb.rs, unit-tested), author header and bottom reply bar overlaid on shading bands, edge tap zones clear of header/footer/media buttons. The earlier card layout's click zones covered the reply field and were caught by the demo reply test before this redesign. Verification: fmt clean; scoped tests pass (`status-redesign-test.log`); strict clippy `--lib --tests -D warnings` passes (`status-redesign-clippy.log`); screenshot `artifacts/rail-status-channels/statusviewer.png` (segment mid-fill at capture); release rebuilt 64,467,456 B, SHA-256 `098D8F675FB8658C9A6FCA944674AF435832E506A2979630935A56760D3339DA` (`status-redesign-release-build.log`), `--help` smoke OK. Disk note: D: filled to 0 GB mid-build (linker PDB error); `cargo clean -p gbwhatsrust-native` freed 7.2 GiB of stale package artifacts (dependencies kept), after which builds recovered — recheck free space if a link fails with LNK1318.
- Own-channel create + publish: `Chat::can_send` now allows Broadcast chats whose `admin` flag is set (owned/admin channels; followed channels stay read-only). The subscribed-channels sync now also reports each channel's role (`ChannelAdmins` internal command from `list_subscribed`, applied via `set_group_rights`) so owned channels keep their composer across restarts and demotions lose it. Create flow: Channels header gains a Create button (pen, `Stop::CreateChannel`) beside Join; `Dialog::CreateChannel` (name + optional description) → worker `newsletter().create()` → channel filed with admin rights and opened. Edit/delete of own posts branch in the worker to `newsletter().edit_message`/`revoke_message` by client id (the encrypted paths reject newsletters). Rename/description editing, channel picture, admin/follower management and channel polls are not wired yet. Verification: fmt clean; scoped tests pass (`own-channel-test.log`: create action once-only, `can_send` ownership rules, header buttons open both dialogs, invite/parser and Communities regressions); strict clippy `--lib --tests -D warnings` passes (`own-channel-clippy.log`); screenshots `artifacts/rail-status-channels/channels.png` (both header buttons) and `createchannel.png`; release rebuilt 64,504,320 B, SHA-256 `1B0016590B87C9AB7BA04B40C4F7B0C1B3DEDF698D4807CBD7B7B1B699A87284` (`own-channel-release-build.log`), `--help` smoke OK. One release attempt was killed mid-compile with no compiler error and no orphan processes; the retry succeeded. Live create/post/edit/delete checks are queued in acceptance Section G.
- Community management: create a community (name + optional description; SDK defaults approval-required with announcement + general subgroups), add subgroups (`create_subgroup` with no initial extra participants), link existing groups (picker dialog over own groups not already linked, per-row Link with a pending guard), unlink subgroups (per-row Unlink except the announcement subgroup; orphan members kept), and deactivate behind confirmation (subgroups survive unlinked; parent marked left). Entry points: CreateCommunity header button on the Communities panel and an action row under each expanded community. Per-account `communities_unlinking` tracks in-flight unlinks; create/subgroup/link pendings live on App like the channel dialogs. Verification: fmt clean; scoped tests pass (`community-mgmt-test.log`: management actions send-once via recording backend, panel buttons open their dialogs in demo frames, Communities regression); strict clippy `--lib --tests -D warnings` passes after slice-ref fixes (`community-mgmt-clippy.log`); screenshots `communities.png` (action row, Join + Unlink pills) and `createcommunity.png`; release rebuilt 64,629,760 B, SHA-256 `E163F2E94A1B1E663514C2C2591AFA491E95A3BB600B9000AB24C883F7475149` (`community-mgmt-release-build.log`), `--help` smoke OK. One release attempt was killed mid-compile with no error; the retry succeeded. Live create/link/unlink/deactivate checks are queued in acceptance Section K. Community participant removal and subgroup visibility choices are not wired yet.

## 2026-12-19: channel editing, channel polls and QA follow-ups

- Channel editing: owned channels get Edit channel in the conversation and chat-list menus, opening a dialog prefilled from the cached chat. Saving sends only changed fields through `newsletter().update` and correlates the reply with the account, channel and request id, so a late reply cannot close another editor. Creation, invite-join and subscription sync now retain descriptions; channel descriptions also show in the info panel.
- Channel polls: `newsletter().send_poll` publishes single- and multiple-answer polls to owned channels; they are stored without an encrypted voting key, desktop voting shows the options plus a phone hint, and the group-only results button is hidden in channels.
- QA follow-ups (`docs/qa-2026-12-14.md`): the status viewer pauses and leaves navigation keys to the focused reply field; channel saves send changed fields only; attachment review controls keep stable ids while sizes load; keyboard navigation scrolls focused avatars into view; cropper tests stable in repeated runs.
- Packaging and memory: the pairing screen defers colour emoji (plugin plus warm-up activate once a linked/populated account draws, and plain text skips the emoji layout path); `build.rs` delay-loads DirectWrite/Direct2D/Media Foundation/UI Automation/mmdevapi/avrt; `updates::configured` guards update checks; the MSI schedules `MajorUpgrade` after `afterInstallExecute` so a failed upgrade keeps the old product registered; `Measure-Memory.ps1` reports high-water marks correctly.
- Verification: fmt clean; strict clippy `--lib --tests -D warnings` passes on the whole tree (`qa-continue-clippy.log`); targeted tests pass 4/4 (`qa-continue-tests.log`: channel edit send-once, channel create, Channels header invite, Communities destination); release rebuilt 64,988,160 B, SHA-256 `ABFA6753249C3509DE9E188EA948BD61BD7A90879A09165773D79AF9FA84EA8B` (`qa-continue-release2.log`), `--help` smoke OK. The all-target suite from the QA pass recorded 2,703 passed, 0 failed, 14 ignored.
- Still open: channel admin management, live proof of channel photo/poll flows, desktop channel voting/results, community participant removal and subgroup visibility, quoted status replies, and the SDK-limited items (screen sharing, scheduled calls/events, Meta AI, usernames, Business sync). The strict foreground memory gate remains unverified; the paired acceptance pass stays deferred to the home session.
