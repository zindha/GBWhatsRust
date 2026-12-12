# WhatsRust parity phase 1

Implemented IDs: **MSG-01, MSG-03, MSG-04, MSG-05, MSG-12**.

## Delivered behavior

- WhatsApp markup (`*bold*`, `_italic_`, `~strike~`, triple-backtick monospace,
  and `> ` blockquote) is retained in messages and rendered with egui spans.
- Multiline composition, configurable Enter-to-send, Shift+Enter newlines, and
  a compact built-in emoji picker are available.
- Replies retain and display bounded quoted context. Own-message edits use the
  pinned SDK `Client::edit_message`; received edit projections update the
  original durable row when the SDK supplies the edit envelope.
- Reactions use the pinned SDK `send_reaction_raw` and local bounded emoji
  aggregates. Forward review accepts one to five normalized recipient chats and
  uses `Client::forward_message` for text projections.
- Message selection supports visible single/range selection, WhatsApp share
  copy (sender/time/body, attachment labels only), selected forwarding, and
  local-only Delete for me.
- Chat/message search operates on locally retained durable text and chat JIDs;
  result rows can be selected as jump targets. New-chat input accepts the first
  matching chat on Enter.
- Pin/archive/mute/mark-unread/clear/delete use the pinned SDK chat actions;
  favorite and labels are explicitly local. Label chips are never encoded in
  protocol messages.

## Persistence and tests

`conversations.db` uses an additive transactional migration from schema version
2 to version 3. Existing message rows are not rewritten or discarded. Message
edit/reaction metadata and local chat state/labels are stored separately from
the SDK session database. The existing inbound durability hook still commits
before ACK, and existing ACK/nack, alias, identity, ordering, attachment-path,
and bounded-window regressions remain in the test suite.

Tests cover markup/copy formatting, edit and reaction restart persistence,
local chat organization/labels, local message deletion, selection/forward
validation, search, and the existing send/receipt reconciliation suite. Test
logs are kept under `artifacts/parity/`.

## SDK limitation / product boundary

Stable ZapFast behavior treats individual Delete for me as local-only. The UI
does not call the SDK's device-sync `delete_message_for_me` action and states
that only this computer is affected. Whole-chat Clear/Delete are distinct and
use `chat_actions`; a failed network action leaves the confirmed local state
unchanged. Forwarding currently forwards text projections because the existing
WhatsRust durable model does not retain the full inbound protobuf/media secret;
attachment labels are shown during review rather than pretending that a local
file is a wire attachment.

No live account was paired, no message was sent on a user's account, and no
publishing was performed during this phase.

## Messaging UX redesign — 2026-11-30

This is a presentation pass, not a claim of full ZapFast/Plus parity. The
screenshots use an explicitly synthetic, **unlinked** profile: Mia Chen and Alex
Morgan are fixture names, and stored receipt/reaction examples are test data,
not evidence of live delivery. `artifacts/parity/phase1/create-ux-fixture.py`
recreates that profile without using session keys or touching a personal profile.

### Design contract

- **Spacing:** 4 px base; 8/12/16 px insets and section gaps. Optical 2 px focus
  offsets only. Controls 32 px; primary Send 36 px. Message/menu corners 12/8 px;
  reaction chips use a compact pill.
- **Type:** 20 px chat titles, 15 px message/list body, 14 px toolbar labels,
  12 px metadata. No decorative display type or emoji-as-toolbar-icons.
- **Color:** one teal accent; neutral received bubbles, tinted sent bubbles.
  `src/design.rs::Palette` supplies light/dark semantic surfaces, text, metadata,
  accent/on-accent and border/focus colors. Selection has a 2 px outline as well
  as tint. Dark/light are implemented; AMOLED is **not** implemented.
- **Context:** chat actions live in per-chat overflow menus; account maintenance
  and settings live in the application overflow. Message actions are contextual;
  selection checkboxes appear only in explicit selection mode. Reaction chips
  open a picker rather than exposing a permanent reaction-button row.
- **Composer:** vector icons, tooltip shortcut hints, reversible markup pressed
  states, a lazy native file chooser and drag/drop, with selected filename only.
  The native chooser is an on-demand PowerShell/Windows Forms process, polled
  asynchronously and joined/closed on app exit; it is never resident at startup
  or QR idle. Sending consumes Enter only from the focused composer.
- **Identity:** display labels never replace routing JIDs; an unverified LID is
  labeled “Linked contact”, not guessed to be a phone number. Optional local
  `display_name:<JID>` preferences are presentation only. Receipt explanations
  distinguish server ACK from recipient delivery. Protocol/ACK and identity
  reconciliation remain untouched.
- **Memory:** chat summaries <=128, previews <=96 characters, message paint cache
  bounded by the existing 1,200-message / 2 MiB body window; both caches rebuild
  on data change and replace/drop their previous contents. Rendered body jobs
  use shared `Arc` storage, not a cloned transcript each frame. The 5,500-byte
  OFL reaction subset and optional Windows Segoe UI Emoji are installed only on
  first conversation use; glyphs are rasterized on demand, not prewarmed.

### UX checklist (acceptance, not intentions)

“Not verified” and partial results are failures for release acceptance. The
following table will be finalized against the captured executable and real
window evidence. No baseline/comparator pass is inferred from screenshots.

| Item | Pass | Evidence / limitation |
|---|---|---|
| UX-01 Hierarchy / density | Pending capture | Named list rows, previews, directional/grouped bubbles, calm header, contextual actions implemented. Fifty-message scan still requires review. |
| UX-02 Type / 125% scale | Partial — fail | 20/15/14/12 px scale implemented; OS 125% text-scaling review not yet performed. |
| UX-03 Spacing | Pending capture | 4 px contract above; inspect native screenshots. |
| UX-04 Theme tokens | Partial — fail | Light/dark settings wired; AMOLED not implemented. |
| UX-05 AA contrast | Partial — fail | `artifacts/parity/phase1/ux-contrast.json`: all 16 authored text/accent/focus pairs pass (text >=5.367:1; focus >=6.029:1). This is not a complete rendered hover/disabled/error/AMOLED audit. |
| UX-06 Focus | Partial — fail | Focus rings added to messaging controls; full settings/menu/modal focus-return audit pending. |
| UX-07 Keyboard core flow | Partial — fail | Focused Enter and picker dispatch regressions; Alt+Up/Down, Ctrl+K/F/R, Ctrl+Shift+S implemented. No live send performed. |
| UX-08 Shortcut sheet | Pending capture | Account menu → Keyboard shortcuts; Ctrl+/; Windows modifiers explicitly documented. |
| UX-09 Empty / loading / error | Partial — fail | Existing failure/draft protection retained; no-result, delayed-load and all asynchronous transitions not completely exercised. |
| UX-10 Destructive confirmation | Pending capture | Clear/delete and selected local deletion have scoped confirmation; Cancel initially focused, Escape exits. |
| UX-11 Unread clarity | Partial — fail | Explicit “New” badge from durable unread flag, not a fabricated numeric count. Two-chat live unread reconciliation not exercised. |
| UX-12 Receipt clarity | Partial — fail | Queued/sent/delivered/read/failed/unknown remain distinct; explanatory tooltips. Live receipt/privacy-disabled scenarios not exercised. |
| UX-13 Motion | Partial — fail | Ordinary egui transitions 120 ms, no decorative animation. OS reduced-motion preference not integrated. |
| UX-14 Narrow resize | Pending capture | Explicit back/chat-switch presentation implemented at <720 px; native 360 px evidence required. |
| UX-15 Narrator | Not verified — fail | Names/roles added to custom messaging controls; Narrator tree and async announcements not validated. |
| UX-16 Settings | Pending capture | Existing light/dark, density, privacy, Enter settings wired into navigation; complete review pending. |
| UX-17 ZapFast comparison | Not measured — fail | No matched live comparison completed. |
| UX-18 Plus honesty | To measure | Plus source audit is not a verified Windows UI comparison; see `docs/zapfast-plus-matrix.md`. |
| Emoji glyphs and picker | Automated pass; native pending | Regression checks actual glyph availability and nonempty paint meshes for six picker choices, plus exact-identity picker dispatch. |
| Durability / identity regression suite | Pass, final rerun pending | `ux-tests.log`: 44 library + 38 binary tests pass with `cargo test --all-targets --all-features -j1`, C: temporary target. Existing ACK, alias, identity, restart and attachment-path regressions retained. |
| Memory gate | Not accepted | No redesign QR-idle/active matched gate recorded yet; strict limits in `quality-gates.md` remain unchanged. |

The standalone Plus productivity source is intentionally **not wired** into this
messaging build. Scheduling/auto-reply/reminder behavior must not be inferred from
its presence. No status, calling, structured-media or privacy-bypass parity is
claimed by this pass.
