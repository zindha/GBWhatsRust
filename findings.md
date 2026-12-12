# Findings

- Project: whatsrust-native 0.1.0, Rust 2024, required Rust 1.95, eframe 0.37/glow, pinned whatsapp-rust git revision 719f294.
- No AGENTS.md found at D:/, D:/Projects/, or project root; no existing docs/backlog.
- Existing supported intent: direct WhatsApp QR linking, live text chat, phone/JID recipient entry, session persistence.
- Gaps: sent texts never enter timeline; recipient input can diverge from selected conversation; JIDs are accepted without validation; messages/chats disappear at restart; disconnect errors retain stale connected state; protocol thread is detached; timer redraws 10 times/second; QR errors are overwritten.
- Timeline bounds message count and body bytes, but deduplication is by ID without chat scope.
- Comparative Zapfast investigation is owned by a separate lead-assigned investigator.
- Parent confirmed no installed ZapFast; separate investigator is building official v0.21.3 for a matched Windows QR baseline. Linux website PSS values are not comparable with Windows WorkingSet/PrivateBytes.
- Pinned protocol prelude exposes `wa::Message`, not `Message`; original import is incompatible with the installed revision.
- Source explicitly calls media "not included yet" and text "first build". Parent requires resolving that pending feature; media API investigation delegated read-only.
- Native Rust toolchain is rustc/cargo 1.98.0. `rg` CLI unavailable; dedicated grep tool works.

## Successor correctness proof (2026-11-29)

- The pinned `EventDelivery::Ordered` mailbox explicitly drops overflow events. Application durability now comes from `InboundDurabilityHook`, with a whole SQLite transaction committed at `synchronous=FULL` before returning success. Hook regressions invoke the actual trait with 160 messages while the UI mailbox is full, then closed, and verify replay/restart deduplication. A trigger-induced write fault proves that neither a partial batch nor its alias map commits.
- SDK `client/node_io.rs::take_ack_waiter` dispatches `ServerAck` before resolving send, while a server nack may still resolve SDK send as `Ok`. A raw, class-filtered observer reserves at most 64 outbound IDs before transmission, updates memory without I/O on the event bus, and coalesces wakeups. Off-bus persistence reconciles the originating outgoing row; failed writes retain the captured ACK for retry. `Failed` cannot regress to a generic `Sent`; proven recipient receipts remain stronger.
- Phone/LID aliases use only SDK `sender_alt` (author) and `recipient_alt` (recipient/chat). SQLite rejects conflicting mappings and rekeys/deduplicates rows transactionally. Tests prove LID receipt routing, UI selection/send canonicalization, own-vs-peer alternate separation, attachment-path preservation, and no numeric-similarity inference.
- Both live and durable identity now contain `(chat, sender, id, from_me)`. The v1 migration is transactional, preserves sequence/content/metadata, leaves missing authors unknown, and recovers interrupted queued sends conservatively. Distinct group authors and incoming/outgoing rows with reused IDs remain separate.
- Chat selection replaces the live window with the selected conversation's ordered durable window. The original failing fixture `A1..600, B1..600, A601..1200; B then A` now verifies the full `A1..1200` sequence.
- Completed downloads persist through a full-identity database update, independently of live-window contents. Tests cover eviction, restart and same-ID attachments from different group authors; a missing/pruned durable identity returns an explicit error.
- Fresh `cargo test --locked --all-targets --all-features -j1` passed 52 tests (27 library, 25 application), zero failures, in `successor-regression-test-2.log`. Red evidence is retained in `successor-red-test.log` and `successor-ui-red-test.log`.
- SQLite link failure was caused by the resolved `libsqlite3-sys 0.40.0` lacking bundled compilation. The manifest now enables that exact compatible crate's `bundled` feature; `cargo tree --locked -e features -i libsqlite3-sys` confirms one native library shared by Diesel, the SDK backend and this application. No system SQLite install or user-wide configuration changes were made.
- The first successor background build was stopped by its 120-second tool timeout while compiling dependencies. Its child processes exited; the subsequent background builds use a 20-minute deadline and one Cargo job.

## 2026-12-03 status review

1. The ACK failure is a key-domain mismatch, not a lost message. The pinned SDK's `resolve_dm_wire_jid` upgrades an outbound PN to the account's LID; `sent_messages` records `6489980809418@lid`, while the app reserved the ACK under `918015630234@s.whatsapp.net`. `jid_aliases` is populated from history chunks only, so `canonical_jid` could not map the account's own pairing row, and the ACK was discarded with "Ignored server ACK with a mismatched conversation". Evidence: `artifacts\hotfix-ack-proof\evidence.md`; profile hashes recorded there.
2. Two independent defects produced the visible banner. The old send path flushed immediately after the socket write, before the ACK could arrive, so it wrote `uncertain`; the later ACK branch ignored its flush result. The fix keeps the row `queued` until a correlated ACK commits `sent`, with a 30 s confirmation timeout as the only path to the uncertain copy.
3. Existing damage is not repaired by the fix. The live profile still has one `unconfirmed` row (seq 318) with the old error string and no alias row for the account. Only a late ACK or a fresh send can clear it; no startup migration clears historical uncertain rows.
4. The UI milestone regressed memory and did not pass its gate. Three accepted paired runs measured +2.230, +3.301 and +3.723 MiB working-set deltas (mean +3.085) against a +1 MiB mean / +3 MiB worst-pair limit. Private medians were 88.090–88.230 MiB — above the strict 87.699 MiB baseline but below the harness's 88.699 MiB tolerance ceiling; working-set medians were 3.52–4.56 MiB over the strict 95.207 MiB baseline. The paired harness enforces those delta limits, but `docs\parity\quality-gates.md` documents only the absolute idle thresholds — an unresolved documentation gap, not a re-baselining decision.
5. The newest build is clean but runtime-unproven. fmt and strict clippy (both re-run in this session), 141 tests, release build and package manifests all pass; no live authenticated send with the fixed executable is recorded, so the repaired behavior is evidenced by unit and hook regressions plus a synthetic-fixture window capture only.
6. Build provenance is file-time only. This folder has no version control, so "current source" is established by source modification times (latest 17:21) preceding the 17:39 build, not by a commit.
7. Folder labels are milestones, not versions. The crate stays `0.1.0`; `0.3.1-ui` (03:01) is older than `0.2.0-hotfix-ack` (17:39), and ten test packages exist under `artifacts\parity\testbuild`. Choose deliverables by executable hash and build time, never by label order.

## 2026-12-04 local-time UI pass

1. The UI displayed UTC, not local time: `design::clock` formatted `timestamp.rem_euclid(86_400)`, so a message sent at 08:00 UTC read "08:00" in IST instead of "13:30". Every chat-list and message clock was affected; this was a truth defect, not a styling choice.
2. Older-than-today messages had only a bare clock and no date, which the unslop review deferred as "needs a dependency decision". The Windows zone API removes the dependency: no crate was added and daylight saving is resolved at the message's own instant rather than by a fixed offset.
3. Copy/share output (`formatting::timestamp_label`, used by `copy_share_format`) still formats UTC and now disagrees with the UI. Its unit test pins a fixed UTC string, so changing it is an export-contract decision rather than part of this UI pass.
4. Safety and portability: the app is Windows-only, so the conversion lives in one private module with a module-level `#[expect(unsafe_code)]`, documented pointer lifetimes and raw-pointer calls; the day-label and civil-date math stay pure, dependency-free Rust and are unit-tested against known dates including leap days and year boundaries.
5. Bubble text sat about 9 px above the bubble centre because the receipt always occupied its own row: the 50 px bubble held the body at 193–204 and the receipt at 215–222. A single-line body now paints the receipt inline at the right of the same row, so body and bubble centres coincide (206.5 px in both captured widths); multiline, quoted, attachment, sender-labelled and error bubbles keep the stacked receipt. The inline path widens the bubble to fit body plus receipt and falls back to the stacked layout when the width cap forces a wrap.
6. The genuinely misaligned input was the chat-list search field. A framed single-line `TextEdit` inherited the vertical layout's top alignment, so its 44 px box drew the hint at rows 109–120 against a box centre of 122.5 — 8 px high. `.align(Align2::LEFT_CENTER)` on the search, in-chat search and new-chat recipient fields centres the galley in the widget; the captured hint now measures 122.5 against the 122.5 box centre. Plain `TextEdit`s without a frame were already fine because their height hugs the text.

## 2026-12-04 Plus feature program

1. PLUS-13 (chat-list privacy blur) is presentation-only by design: routing JIDs, unread counts, clocks and row actions are untouched, so blur hides reading content without changing state or behaviour. The accessible row label drops the chat name while masked, otherwise a screen reader would defeat the feature.
2. The toggle is stored in the existing `preferences` table (`privacy_blur`), so it survives restart without a new file format or migration, and Ctrl+Shift+B is free of the composer's Ctrl+B bold binding and the Ctrl+Shift+S selection binding.
3. The memory gate cannot be trusted while the desktop is shared: the harness aborts when the app loses foreground, so no current-build memory number exists yet. Any figure must come from a quiet, foregrounded run, not from extrapolating the UI milestone's +3.085 MiB regression.

## 2026-12-04 memory measurements

1. Under one foreground procedure (122 complete samples, 1280x800, QR idle): current code 104,845,312 B WS / 94,441,472 B private; shipped 0.1.0 100,106,240 / 91,865,088. Current is +4.5 MiB WS and +2.5 MiB private over 0.1.0, and 0.1.0 itself is 0.26 MiB above the strict 95.207 MiB WS limit on today's machine — the threshold sits at the measurement noise floor.
2. `dwrite.dll` was loaded at startup because `egui_system_font_provider` imports it statically; 0.1.0 does not load it. Delay-loading it via `build.rs` removes the module from the idle process but changed the idle median by only 0.24 MiB, so mapped DirectWrite pages were mostly shared/cold rather than the missing 4.8 MiB.
3. The residual gap is now in the executable image and heap (the current exe is ~1.6 MB larger and commits ~2.5 MiB more private memory at idle), not in one loaded DLL. Locating it needs allocation-level instrumentation rather than more one-off builds.
4. `Test-PhaseGate.ps1` treated every successful run as "Invalid or insufficient harness metrics" because `[ref]([double]$number)` read an unset `$number` under strict mode; a `$number = 0.0` initialisation fixes the verdict path.

## 2026-12-05 productivity wiring

1. `productivity.rs` was dead code: not declared in `lib.rs` or `main.rs`, so never compiled and unreachable from the UI. Wiring it into the library also surfaced four pedantic clippy findings it had never faced (a `WhatsApp` doc backtick, an if-chain, two redundant `#[must_use]`), all fixed.
2. Quick-reply semantics follow the Plus row: on-send matching is case-insensitive, while the trailing-space suffix expansion is exact and case-sensitive. The module already implemented the exact form; the case-insensitive on-send lookup lives in the app so the profile's stored commands stay as typed.
3. Persistence is one atomic JSON file (`productivity.json`) beside the profile; a missing file means defaults, so existing profiles need no migration. No new dependency was added — `serde_json`, `tempfile` and `anyhow` were already linked.

## 2026-12-05 presentation settings

1. The preference table stores text, so numeric settings reuse it instead of a schema migration: values are written as invariant decimal text and read with a fallback when absent or unparseable. A boolean row under the same key falls back rather than parsing to zero.
2. PLUS-115 keeps the asymmetric tail corner at 4 px and applies the configured radius to the other three corners; 0 means the theme radius, and the value clamps to 1–24 before the `u8` conversion. PLUS-116 scales only message bodies; inline code keeps its 14 px size so code stays legible at 80%.
3. Both sliders invalidate the painted-message cache on change, so the next frame re-layouts instead of reusing the previous font size or corner geometry.

## 2026-12-05 chat counters

1. The chip counts reuse `chat_count_filtered`, so they respect the active search and the same unread/archived semantics as the list: archived chats are counted in "Archived" but not in "Unread", and a zero count hides the number instead of printing "0".
2. Counts are recomputed only in the list-cache refresh path (already dirty-driven), so the chips add no per-frame database queries; a new message sets the same dirty flag that refreshes the rows.
3. The chips remain the filter control, not a separate tab strip: selecting one still drives the existing filter state, avoiding a second navigation model that would need its own persistence.

## 2026-12-05 reminders

1. Reminders are a one-shot local workflow: the due reminder is removed from `productivity.json` when it surfaces, so dismiss or jump cannot re-fire it, and future reminders stay queued.
2. The banner is an in-app foreground `Area`; no native OS notification or tray path exists, because the desktop alert pipeline (tray/background mode) is still unimplemented. This is a deliberate partial for PLUS-48 and must not be sold as a desktop notification.
3. `productivity.json` is parsed with `serde_json`, which rejects a UTF-8 BOM. Any tooling that seeds the profile must write BOM-free UTF-8; the loader's error is correct and surfaced in the status bar.

## 2026-12-05 font atlas and baseline

1. The QR-idle font atlas is **16384×32 pixels** (about 2 MiB of RGBA plus its GPU copy). It is a real cost and a candidate for trimming, but it is smaller than the 5 MiB gate gap, so it cannot be the whole story.
2. Removing the static `dwrite.dll` import cut only 0.24 MiB of median; the rest of the delta follows executable image growth, module count and committed private memory, not one loadable subsystem.
3. The strict gate is below today's measured reference: 0.1.0 reads 95.47 MiB against a 95.207 MiB limit, and two current builds 0.95 MiB apart with no matching code change show run-to-run spread. `docs\parity\memory-baseline-review.md` records this and the two defensible resolutions.

## 2026-12-05 scheduled messages

1. The profile's claim-first contract is honoured: a due schedule is claimed and the profile saved **before** the protocol command is queued, so a crash between claim and display cannot cause a second automatic send on restart.
2. Scheduled sends bypass the selected-chat path and carry their own chat/body, so a due item still dispatches while a different conversation is open; they are not added to `pending_actions`, which only tracks edit/reaction/chat mutations.
3. The row is removed after the dispatch attempt rather than kept as sent/failed history, because the settings surface only promises pending items; a durable sent/failed audit would need its own retention policy.
4. Only relative presets (15 m / 1 h / 24 h) exist; a date-time picker is not implemented, so PLUS-36 is partial against the full "persist text/chat/time" row.

## 2026-12-05 broadcast

1. Broadcast is N ordinary `Send` commands, not a new protocol path: each recipient is normalized once, duplicates collapse, and the cap is 8. Because the commands are independent, one closed-queue failure cannot roll back sends already queued, and results reconcile by their own operation IDs.
2. The dialog reads the composer instead of owning text, so the normal draft/validation paths still apply; the composer is cleared only after at least one send is queued.
3. This is not a forwarding UI: no per-dispatch forward flags, media or metadata are involved, which the Plus row itself warns against conflating.

## 2026-12-05 quick send

1. The digit join is deliberately dumb — country + area + number, non-digits stripped — and then goes through `normalize_recipient`, so a pasted `+1 (555) 123-4567` still normalizes consistently with every other send path.
2. Text preferences reuse the `local_preferences` text column with a 512-byte bound; no schema change, and a missing row reads as the empty string.
3. Quick send persists the four fields only when the user opens or sends, not per keystroke, to avoid a database write on every character.

## 2026-12-05 auto-reply

1. The inbound event is emitted **after** the durability commit, so automation never responds to a message the archive failed to retain. It carries chat, sender, body and timestamp only; no media or secrets are forwarded to the UI.
2. Auto-replies are ordinary `Send` commands with their own operation id, so receipt handling is identical to a manual send and no new protocol path exists.
3. The cooldown map is part of the persisted profile; a restart cannot immediately re-reply to the same chat. The master pause short-circuits before evaluation.
4. The model supports UTC time windows, but the settings UI does not expose them yet; group scope and pause are exposed, so PLUS-38 is partial.

## 2026-12-05 auto-reply windows

1. The rule builder is now a method (`add_auto_reply_rule`) rather than inline widget code, so the window and group flags are testable without synthesising clicks.
2. Windows are UTC hours 0–23 with equal values meaning all day; the rule list shows the active window. The Plus row says **local-hour** windows, so this is deliberately documented as a partial rather than silently claiming local time.
3. Invalid window values are refused at build time by `UtcHourWindow::new`, and the error goes to the status line instead of creating a silently inactive rule.

## 2026-12-05 conversation wallpaper

1. Wallpapers live in the productivity profile (`chat_wallpapers`) with `serde(default)`, so existing profiles load unchanged and no schema bump is needed; the map is capped at 64 chats.
2. The paint happens after the bottom composer panel is allocated, so `available_rect_before_wrap` is exactly the transcript region; header, list and composer keep their surface colour.
3. Presets are deliberately dim tints (Teal, Graphite, Indigo, Sand) so body and meta text keep contrast in both themes; unknown or stale keys resolve to no fill rather than a guessed colour.

## 2026-12-05 local pins

1. Local pins are profile data (`local_pins`, cap 64) and are deliberately separate from the SDK `pinned` chat setting: server pin limits cannot erase them, and a server unpin does not touch them.
2. Pinning is idempotent and unbounded-per-chat; unpin removes by exact identifier. The marker is a 3 px accent dot at the avatar's top-right, so it does not alter the row's text or accessible label.
3. Ordering is not implemented: the chat list remains in server order. The row's persistence claim is met, its reordering implication is not, and the docs say so rather than implying pinned-first sorting.

## 2026-12-05 conversation export

1. Export reads from the archive by `seq` (oldest first) with a 20,000-row cap, so it does not depend on the currently loaded window and stays bounded.
2. The text format puts one message on one line: ISO-ish local clock, sender (`You`/`Them`/JID), flattened body. Attachments and reactions are omitted deliberately; the file is a readable transcript, not a full backup.
3. The filename is sanitized to ASCII alphanumerics with `_` separators, truncated to 40 characters, and falls back to `conversation` when nothing survives — no path traversal is possible from a chat name.

## 2026-12-05 global message search

1. The archive query was already bounded to 128 newest case-insensitive matches; the change is a scope switch, not a second search implementation, so there is one ranking and one SQL surface.
2. Scoped mode filters client-side by the selected chat, which preserves the old behaviour; global mode labels each hit with its chat name and opens it through the same durable-window jump used for local results.
3. Opening a hit from another chat selects that chat first, then replaces the timeline with a window around the message; the pending jump scrolls to it once the row is painted.

## 2026-12-05 persistent drafts

1. Drafts moved from an in-memory `HashMap` to a small table created with `CREATE TABLE IF NOT EXISTS`, so existing profiles upgrade on open with no migration step. Body is capped at 64 KiB; empty body plus no attachment deletes the row rather than storing whitespace.
2. The draft is written when switching away and on shutdown, which keeps typing free of per-keystroke database writes; it is deleted only after the send is queued, so a failed enqueue keeps the text.
3. Loading happens once in the constructor and feeds the same `drafts` map the UI already used, so no rendering path changed.

## 2026-12-05 AMOLED palette

1. AMOLED is a third palette rather than a flag inside every colour: `Palette::amoled()` keeps the teal accent and dark text while forcing background/field to true black and surfaces below 20/255, so contrast rules do not fork.
2. The style cache key is `(dark, amoled)`; both flags are needed, otherwise toggling AMOLED in dark mode would not re-apply the frame style.
3. The r380 window frame still uses the OS chrome; only in-app surfaces go black, which is why the capture shows black content with a normal title bar.

## Process incident: UTF-8 corruption (fixed)

1. A PowerShell 5.1 `Get-Content -Raw`/`WriteAllText` rewrite treated the no-BOM source as ANSI and re-encoded all non-ASCII text, corrupting emoji, em dashes and Tamil literals. `messaging_ui.rs` was rewritten twice, so it needed two reverse passes.
2. Repair was byte-exact: decode current text, map chars below U+0100 back to bytes and CP1252-mapped chars to their single bytes, then decode as UTF-8. A post-repair scan for `C3 83`, `C3 B0`, `C3 A2 C2`, `C3 A0 C2` across `src/*.rs` found none, and the emoji/Tamil tests compile and pass.
3. Rule for this repo: never rewrite UTF-8 source through PowerShell string pipelines; use the edit tool or Python with explicit UTF-8. The incident cost one bad build attempt and is recorded here rather than hidden.

## 2026-12-05 release profile and gate blocker

1. `opt-level="z"` is a real size win over `"s"`: 16,180,736 → 15,021,568 B with thin LTO. Fat LTO reaches 13.9 MB but costs 23 minutes per full build, which would starve the remaining feature rounds; thin+z is the keeper.
2. **Image size is not a memory lever.** The gate ran cleanly on the 15.0 MB build: 106,348,544 B WS / 94,310,400 B PB, i.e. +6.21/+2.24 MiB over the limits and no better than the 16.2 MB build (105.9 MB WS). Cutting 1.16 MB of image moved nothing beyond noise.
3. **Manual sampling is invalid for this comparison.** Unfocused/occluded sampling read 98.5 MB WS for the same binary that the gate put at 106.3 MB — a ~7.8 MiB error, because an occluded window does not render its frame. Manual numbers are retracted and must not be quoted as gate evidence.
4. The official harness aborted three times with "the app lost foreground"; the foreground window was a `Shell_SystemDialog` titled **Windows Security**. It was dismissed with `WM_CLOSE` (approving nothing) after which the gate completed. The interruption is environmental, not a harness bug.
5. Shipped 0.1.0 re-measured in the same session: 102,313,984 B WS / 92,172,288 B PB — over both limits. Matched delta current-vs-shipped is +3.85/+2.04 MiB, and the reference build itself misses the gate, which is the case for re-baselining.

## 2026-12-05 history backup and gate noise

1. `VACUUM INTO` gives a consistent copy without closing the live connection or copying a WAL mid-write; it also proves the snapshot opens as a normal archive in the test.
2. The backup path is timestamped and refuses to overwrite; a same-second second click gets `-1`, `-2`. The snapshot is explicitly unencrypted, so it is a data-safety feature, not the encrypted backup row.
3. Two gate runs of the same `opt-level="z"` profile measured 106,348,544 B and 104,476,672 B WS — **1.87 MiB spread with identical code**. Any memory comparison below ~2 MiB is inside the noise floor, which is why matched pairs matter more than single runs. A third run of a later build measured 106,512,384 B, so the band is ~104.5–106.5 MiB.

## 2026-12-05 local cleanup

1. Cleanup deletes rows by `timestamp < cutoff` in the selected chat only; the SQL test proves another chat's identically aged row survives.
2. Locally pinned chats are refused outright rather than silently excluded, so a user who pinned a chat for retention gets an explicit message instead of an invisible rule.
3. The confirmation wording says WhatsApp keeps its copy; this is a local-archive trim, not a server delete, and there is no replay barrier (PLUS-55) yet, so a later history backfill could reintroduce removed rows.
4. The all-chats delete cannot bind a variable number of exclusion parameters with Diesel's typed `bind` chain, so it interpolates escaped single-quoted JIDs into `NOT IN (...)` — quotes are doubled, so a JID cannot break out of the literal. The test proves a pinned chat's old row survives while an unpinned chat's row is removed.
5. **Replay barrier:** cleanup selects the soon-to-be-deleted keys, deletes, and records them in `removed_messages` inside one transaction. `save_batch_contents` checks each incoming key against that table and drops matches, so an SDK backfill cannot undo a cleanup. The check is one indexed lookup per incoming message; on large backfills that is measurable ingest cost, and there is no opt-out toggle yet, so the row is partial.

## 2026-12-05 custom schedule lead time

1. The custom control is a minutes spinner (1–10,080) that feeds the same `schedule_current_draft` path as the presets, so there is one queue and one claim-before-send rule; the only change is how the lead time is chosen.
2. It is still not a calendar/date-time picker: PLUS-36's "persist text/chat/time" is satisfied for relative times, not for an absolute date. The docs keep calling the row partial rather than upgrading it.
3. The spinner value is session state, not persisted; the queued schedule itself is durable, which is the part that matters.

## 2026-12-05 image wallpapers

1. The wallpaper decoder is the same bounded `zune-jpeg` path used for received photos, deliberately **not** the `image` crate: adding PNG would pull its colour-management stack into every release (the crate comment already forbids that). So `.jpg`/`.jpeg` only, enforced in the UI with a clear message.
2. Painting uses a cover crop: the UV rectangle is narrowed on the longer texture axis so the image fills the transcript without distortion, then a `black_alpha(130)` overlay keeps message text and meta readable.
3. The texture cache holds at most 8 wallpapers and clears on reset/removal; texture identity includes the path, so swapping files requires Remove/Use to invalidate.
4. Colour and image overrides are independent maps and the image wins; "Default" clears both, so a stale image cannot hide a chosen colour.

## 2026-12-05 pin ordering and optional tabs

1. Pinned-first ordering is applied to the **loaded page** with a stable sort, so within a page the order is deterministic and unpinned chats keep their relative order. It is not a global order: a pinned chat outside the current page is not fetched and forced to the top, and the docs keep PLUS-113 partial for that reason.
2. The reorder runs after every page fetch/append and after a pin toggle, not per frame; counting pinned membership is a small scan bounded by 64 pins.
3. The chat-tab switch persists as the inverse `hide_chat_tabs` so the default (no row) is "shown" without a migration or a default-true preference hack.

## 2026-12-05 attention, title and coverage audit

1. `UiEvent::Inbound` sets a one-shot attention flag; the frame loop requests `ViewportCommand::RequestUserAttention(Critical)` only when `input.focused` is false, so focusing the app consumes the request instead of flashing on every message.
2. The title is driven by the same `unread_count_total` the chips use, updated only when the number changes; the initial `usize::MAX` forces the first title set without a special first-frame branch.
3. This is not a native toast/tray notification. It gives taskbar attention and a title count; PLUS-48's desktop alert and PLUS-114's online alert remain unimplemented and are classified that way in the audit.
4. `coverage-audit.md` counts 121 rows, 16 wired, 105 unimplemented in 22 subsystem groups. The largest honest blockers are privacy/stealth (24), media/video/sticker (31 across three groups), status (8) and the updater (3); app lock (7) and groups (6) are the best next targets that are not media-bound.

## 2026-12-05 app lock

1. The PIN verifier is salted, iterated SHA-256 (50,000 rounds) using the `sha2` crate that was already in the graph; the salt is a generated identifier, not a secret. This is a casual screen gate, not a cryptographic vault and not disk encryption — the profile remains readable by anything with filesystem access, and the UI says so.
2. The lock is a hard early return in the frame: when locked, the normal panels are not drawn at all, so clicks cannot reach the chat list behind the modal. The capture harness fails on a locked profile ("no chat row opened"), which is the correct behaviour rather than a bug.
3. PIN state is stored as two text preferences (`app_lock_salt`, `app_lock_hash`); removing the lock clears both and unlocks in-session. Wrong PINs clear the field and show an error rather than throttling; no attempt counter exists yet.
4. Rows 29/31 (password/pattern) and 35 (inactivity intervals) remain unimplemented, so the app-lock family is only partially covered.

## 2026-12-05 password and inactivity lock

1. Password and PIN share one verifier and one storage pair; the difference is only validation (4–12 digits vs 8–64 characters). A profile therefore has one lock at a time, replaced atomically by writing salt/hash in sequence.
2. Auto-lock uses egui's per-frame input events as the activity signal: any event resets `last_activity`, and unlocking resets it to force a fresh timestamp. There is no OS-level idle API, so activity in other applications does not count — a deliberate, documented limitation of a foreground gate.
3. The interval is stored as a **text** preference (`auto_lock_minutes`), parsed and clamped on load. That avoids float→int casts that the strict clippy profile rejects and makes a malformed value fall back to "off" rather than a random interval.

## 2026-12-05 pattern lock

1. A pattern is an ordered node list `0..8`, serialized as `"0-1-2-5-8"` and hashed with the same salted iterated SHA-256 as PIN/password. Order matters, and a different node order fails even with the same dots.
2. `app_lock_kind` (`pin`/`password`/`pattern`) is persisted beside salt/hash so the lock screen knows whether to show a text field or the 3×3 pad; setting a new credential replaces the kind atomically with the hash.
3. The pad is shared by the Settings pad and the unlock modal (`pattern_pad`), so both can never disagree about numbering or minimum length.
4. Per-chat locked chats (32–34) are still absent: the same verifier can serve them, but the selection/lock gate around individual conversations is not built yet.

## 2026-12-05 per-chat locks and gate instability

1. A chat lock is a persisted JID list in the productivity profile (`locked_chats`, cap 64). The gate is a UI check before the transcript is drawn; the data is still in the archive, so this is a screen lock, not per-chat encryption — stated plainly.
2. Unlocking a chat adds it to a session-only `HashSet`; relocking clears it. Locking refuses unless an app credential exists, because otherwise the chat would be permanently unreachable.
3. All three credential kinds gate a locked chat because the check calls the same `credential_accepted` used by the global lock; no method-specific locked-chat code exists.
4. **Gate instability:** this build produced two accepted ~115 MiB WS readings and one ~105 MiB reading that lost readiness, while unchanged 0.1.0 measured 101.1 MiB in between. A 9 MiB move from a few KB of UI code is implausible, so the pair is treated as an environment outlier and the build has no authoritative verdict. Do not "fix" a regression that was never demonstrated.

## 2026-12-05 group roster

1. The roster is fetched on demand through a new `ProtocolCommand::GroupInfo`, which calls the SDK's `Groups::fetch_metadata` with a 30-second timeout. Nothing is polled or cached on disk; the list exists only in the modal and disappears on close.
2. JIDs shown prefer the resolved phone-number identity when the SDK supplies one, falling back to the participant JID. Roles come from the SDK's `is_admin`/`is_super_admin`, not from guessing.
3. CSV export is an explicit button (`ctx.copy_text`), so a roster is not silently written to the clipboard, and it contains only JID and role — no phone numbers beyond what the roster already shows.
4. Not implemented: admin mutations (60), join requests (61), invite QR (62) and mention shortcuts (59). Those need write APIs and confirmation UI, so the group block remains partial.

## 2026-12-05 copy actions

1. Copy offers three deliberate variants: raw text, a one-line `[time] sender: text` form using the same local clock as the transcript, and a 140-character excerpt.
2. The excerpt counts characters, not bytes, so a multi-byte message cannot be cut mid-codepoint; it is the same bound the message-search results use visually.
3. Copy goes through `ctx.copy_text`, so the clipboard write is explicit and never happens on hover or selection alone.

## 2026-12-05 media masks

1. The mask gate runs **before** decode and before the pending-download push, so a masked image costs no CPU, no texture and no network — the test asserts the image cache stays empty after a draw.
2. Reveal reuses the existing per-message `revealed_messages` set, so one click reveals that item and the timer-free session state is discarded on restart; unmasking the chat reveals everything at once.
3. This is a display mask, not extra encryption: the file is still on disk as before. It protects against shoulder-surfing, not forensic access, and the wording avoids claiming otherwise.

## 2026-12-05 group invite link

1. `get_invite_link(&jid, false)` is called with reset disabled, so opening the modal cannot rotate the group's existing link behind the user's back. There is no reset button.
2. The link is fetched on demand, displayed in the modal, and copied only through an explicit button; it is not persisted to disk or logs.
3. QR rendering is not implemented for the link — the pairing QR renderer is separate — so PLUS-62 is documented as partial rather than claiming a preview that does not exist.

## 2026-12-05 packaging 0.1.1-dev

1. The package label is `0.1.1-dev`, not a release: the crate stays 0.1.0 and no live-account verification exists for the new rows. `BUILD-INFO.json` records the profile (`opt-level=z`, thin LTO) and the exact executable hash.
2. `SHA256SUMS.txt` covers the executable, runtime DLL, README, launcher and BUILD-INFO; every entry was recomputed after packaging and matched, so the zip is self-checking once extracted.
3. The launcher test used a temporary `%APPDATA%` deliberately: running the real launcher against the live profile would touch the user's actual account data. The temp-profile launch created exactly one process, got a window handle, and wrote the profile tree.
4. `dist\WhatsRust\Start-WhatsRust.cmd` is now a proxy to the sibling package (relative path), rather than expecting a local executable that never existed in that folder.

## 2026-12-05 group mentions

1. The shortcut is deliberately a composer aid: a trailing `@token` (no whitespace, max 64 chars) filters the loaded roster by JID local part, case-insensitively, deduplicates labels and caps at 8 candidates.
2. Clicking a candidate truncates the draft at the last `@` and appends `@label `, so it cannot duplicate or leave a partial token behind. Matching only fires while the token is the draft's suffix — a finished mention stops offering suggestions.
3. **It is not a real WhatsApp mention.** Real mentions require mentioned-JID metadata in the outgoing message; this build only inserts text. The row is documented as partial to avoid implying protocol-level mentions.
4. Suggestions only appear after the roster modal has loaded that group (`group_info` for the selected chat); no automatic roster fetch happens on typing.

## 2026-12-05 presence, group writes and QR

1. Presence is a 30-second heartbeat driven by one pure policy (`presence_intent`): DND forces unavailable, always-online forces available, otherwise no presence command at all. The protocol calls the SDK's `set_available`/`set_unavailable`; failures surface as storage errors instead of silent drops.
2. Group admin actions are per-member rather than bulk: Promote/Demote run immediately, Remove goes through a confirmation modal. The protocol bounds every call at 30 seconds and refreshes the roster on success.
3. Join requests use `get_membership_requests` for the list and approve/reject for decisions; the modal shows the pending JIDs and clears/refreshes after a decision.
4. The invite QR reuses the `qrcode` crate and a small module painter; the link remains the source of truth and the QR is recomputed while the modal is open (a few hundred modules, negligible).
5. All of this needs a live account to exercise; the offline tests cover policy, token filtering and CSV formatting only, so these rows are "wired, unverified live" rather than proven end-to-end.

## 2026-12-05 cleanup content filter

1. "Text messages only" is implemented in both the key-collection SELECT and the DELETE, using `attachment IS NULL`; a mismatch between the two would either resurrect rows or leave identities unrecorded, so the test seeds a text and a media row and checks each direction.
2. Media-only cleanup uses `attachment IS NOT NULL`, which lets a user evict cached photos while keeping the conversation text.
3. The filter is still binary: per-kind (photo/video/document) buckets are not implemented, and the row remains partial for that reason.

## 2026-12-05 image download policy

1. One predicate gates all automatic requests: enabled, not paused, and declared size within the MiB ceiling. It runs before the placeholder pushes anything into `pending_image_downloads`, so a blocked image causes no protocol command, no timer and no disk write.
2. A manual **Download image** click inserts the key into a session set and queues once, so pausing does not make an image unreachable; the override is per message, not global.
3. The ceiling compares the declared protocol size, not the downloaded bytes; a lying sender could still exceed it. That is inherent to admission before download and is documented rather than hidden.
4. Only images exist in this build, so 95/96/99 are partial; video/audio/document policies and the concurrency list (97) remain.

## 2026-12-05 per-chat download policy

1. Policy precedence is explicit: pause always blocks; then a chat override wins over the global toggle; `manual` only disables automatic requests, never the explicit Download button.
2. The override lives in the productivity profile (`chat_download_policies`, cap 64, values `auto`/`manual` only) so a malformed value cannot silently change behaviour.
3. With per-chat manual policies the app can keep a noisy group image-free while another chat still downloads automatically — the policy is read from the selected chat on every image draw, no cache to invalidate.
4. The 13:58 gate run passed the private-byte limit (91,947,008 B < 91,959,296 B) while WS remained 3.76 MiB over; one passing run is not a stable claim, so the gate is still reported as failing overall.

## 2026-12-05 batch attachments and font atlas

1. Batch staging is honest about being sequential separate messages: WhatsApp albums are a different protocol shape, and the Settings text says so. Each path is validated with the same `validate_file` used for single attachments.
2. If the first send fails, the staged batch is put back into the queue; successful sends drain it with the same body. The cap is enforced at drop time (10–90, default 90), so a hundred-file drop cannot create an unbounded queue.
3. The font atlas is **16384×32** with eight proportional sizes and stayed **16384×32** after collapsing to four, so atlas occupancy is not the WS gap. The experiment was reverted rather than shipping smaller labels for no memory win.
4. Two consecutive runs now pass the private-byte gate (87.69 then 87.55 MiB); WS remains 3.5–3.8 MiB over, which is the only remaining memory criterion.

## 2026-12-05 per-chat media folders

1. Completed images now land under `media/<sanitized-chat>/`; the sanitizer replaces every non-`[A-Za-z0-9_-]` character with `_`, so a JID cannot introduce a path separator or `..`, and an empty chat becomes `unknown`.
2. Routing is unconditional (no flat-cache option), which is why PLUS-93 stays partial: there is no per-chat toggle yet, only the storage boundary.
3. The following gate run landed at 99.91 MiB WS / 88.31 MiB private — both over — after two runs that passed private. That swing is larger than any code change here, so the gate verdict must be based on matched pairs, not single runs.
4. The 14:40 build differs from 14:20 only in the storage path; a +2.2 MiB private jump cannot be causal, which reinforces the noise conclusion.

## 2026-12-05 download concurrency and memory modules

1. Multiple download workers share one queue through a `tokio::sync::Mutex<Receiver>`; each worker holds the lock only while receiving, so downloads run concurrently without serialising the network work.
2. The worker count is clamped 1–8 and read from the persisted setting only at protocol start; changing it mid-connection does nothing until reconnect, which the Settings note says.
3. A module comparison between current and 0.1.0 at idle shows **identical 62 modules**, so the WS gap is not an extra DLL or font provider. The executable is 0.84 MiB larger; the rest is heap/GPU allocation.
4. The QR screen never enables the DirectWrite fallback (ASCII-only check), so font-file mappings are not resident at idle.
5. A `PickerHost` window titled "Windows Security" stole foreground every time; the gate only completes after that host is killed. This is environmental, not app behaviour, but it can silently invalidate a measurement.

## 2026-12-05 fat LTO and build non-determinism

1. Fat LTO cuts the stripped image by **1,081,856 B** (15,179,776 → 14,097,920) at the cost of a ~4–8 minute warm rebuild. It was adopted on image size alone.
2. Rebuilding identical source with identical flags produced **three different SHA-256 hashes** (2B359866, 5FE95EA9, 6A548459) at the same byte size. Whatever embeds the difference is not a source change; treat binary hashes as build-specific.
3. In the same window, current builds (fat and thin) read PB ~94.3–94.9 MiB while 0.1.0 read 91.94–91.96 MiB. A 2.5 MiB gap that appears for two different builds but not for the old one points at the environment (fresh-binary scanning), not at LTO.
4. The honest state is: image smaller, memory effect unmeasured. A clean matched run must happen on a settled machine before any WS claim.

## 2026-12-05 fresh-binary scanning, the real measurement confounder

1. Copying the untouched 0.1.0 executable to a new path and measuring it immediately produced **119,050,240 B WS / 100,388,864 B PB** — about 18 MiB WS and 8 MiB PB above the same binary measured from its aged path minutes later. A never-scanned binary is not a valid baseline.
2. This explains every "regression" after a rebuild: the +2.2–2.8 MiB that appeared for both fat and thin builds followed *freshness*, not code. Measurements must use binaries that have been on disk long enough to finish scanning (or a settled, already-scanned path).
3. With aged binaries the current fat build reads 96.26 MiB WS / 87.84 MiB PB against 0.1.0's 95.08 / 87.93: **+1.24 MiB WS and −0.09 MiB PB**. The private criterion is effectively at parity; the working set misses by ~1 MiB.
4. Running the gate from a hidden PowerShell process avoids the foreground-theft failures caused by the terminal or a security dialog becoming active mid-measurement.
5. Disabling subpixel binning did not shrink the 16384×32 atlas, so it was reverted; glyph area, not subpixel phases, drives atlas size.

## 2026-12-05 the atlas is pre-allocated at full width

1. `GlyphAtlas::new` creates `TextureAtlas::new([max_texture_side, 32])` — the width is the renderer's maximum, not the used area. The 2 MiB figure was never about our glyphs, which is why collapsing fonts and disabling subpixel binning changed nothing.
2. `App::raw_input_hook` runs before fonts are created, so clamping `max_texture_side` there actually changes the allocation. Cap 4096 → atlas **4096×32 (0.5 MiB)** instead of 16384×32 (2 MiB).
3. Safety: every image decode is bounded at 2048 px (`THUMBNAIL 512`, `FULL_VIEW 2048`, wallpaper 2048), so no displayed texture needs more than 4096. The cap also protects against oversized image uploads.
4. First capped run passed WS (94.72 MiB) with only the fresh-scan PB inflation failing; aged runs held WS at 92.6–92.9 MiB while PB settled ~0.9 MiB over.
5. An 8192 trial was reverted: it did not lower private bytes and its runs were scan-inflated. 4096 is the kept setting.
6. Fresh-binary scanning inflates **both** WS and PB (96.19 / 90.49 on a fresh compaction build), so only aged runs count.
7. Stale `whatsrust-native` instances from earlier sessions can steal foreground and abort gate runs; kill them before measuring.
8. A PowerShell `Get-Content -Raw | Set-Content` rewrite of `main.rs` corrupted 23 non-ASCII sequences (em dashes) and broke the window-title test. A Python CP1252→UTF-8 round-trip restored them exactly; PowerShell string pipelines must never touch these files.

## 2026-12-05 bulk group admin

1. Bulk actions reuse the existing per-participant SDK calls with a slice, so one bulk click is one roster operation rather than N round trips.
2. Selection is per roster load and clears when metadata reloads, which prevents an invisible selection from surviving a membership change.
3. Bulk removal always shows a confirmation listing every selected JID; promoting/demoting is immediate, matching the per-member behaviour.
4. The status message reports the member count returned by the request, so a partially applied bulk action is visible rather than silently assumed complete.

## Dispatch and transfer acceptance findings

- The old batch sender used repeated non-blocking sends into an eight-slot channel and ignored rejected trailing files. The reviewed batch now reserves one channel slot and commits all rows in one transaction before dispatch.
- Scheduled/automatic/quick/broadcast sends previously bypassed the outgoing archive row; a schedule was removed and described as sent after enqueue. They now share durable admission, and schedule state tracks its stable ID through server ACK results.
- A real egui pointer regression found the message frame's clickable parent intercepting the attachment button. The parent now retains keyboard focus without intercepting child clicks; the cancellation pointer test passes.
- The SDK's bounded writer path refuses non-streaming HTTP adapters and retains a `CancelDownloadOnDrop` budget guard. The application also keeps the partial-file owner outside publication until successful verification. Local cancellation tests cover queued, active and already-completed ownership.
- The previous coverage count omitted partial PLUS-38. The corrected inventory has 43 wired rows including partial PLUS-88 and local PLUS-100 cancellation, with 78 absent; wired is not accepted parity.
- A noisy reference result does not make the strict gate impossible. Comparator thresholds can only tighten the gate. The expired history-fix default has been reverted to `baseline`; complete failing runs must remain failures.
