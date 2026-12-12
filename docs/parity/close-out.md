# WhatsRust — goal close-out (2026-12-05)

## Verdict

The objective is **not achieved**.

- Plus parity: **29 of 121 rows wired** (several partial), **92 unimplemented**.
- Memory gate: **not met**. Final packaged measurement was 104,787,968 B WS
  (99.94 MiB) and 92,418,048 B PB (88.14 MiB) against limits of 95.207 / 87.699
  MiB.
- Base ZapFast parity: still missing accounts, group management, calls,
  notifications/tray, localisation and updater; export, global search, drafts,
  backup and packaging were added.

## Delivered in this span

Wired Plus rows (partial marked *): 13, 29, 30, 31, 32, 33, 34, 35, 36*, 37,
39, 40, 41, 48*, 54*, 55*, 57, 58, 59*, 62*, 65, 92, 105, 112, 113*, 115, 116,
117, 118.

Base work: local clocks and day bands, inline receipts, centred fields, chat
privacy blur, conversation export, global message search, persistent drafts,
AMOLED palette, local SQLite backup, taskbar attention and unread title.

Packaging: `dist\WhatsRust-0.1.1-dev-windows-x64` (exe 15,106,560 B, SHA-256
`4DF69271…7F80F022`; ZIP SHA-256 `ABC1FF75…5CE9D9`), SHA256SUMS verified, capture
proof and launcher check with a temporary `%APPDATA%`.

Quality gates: **199 tests** (77 library + 122 application), fmt clean, strict
clippy clean (`-D warnings`), release builds reproducible under
`opt-level="z"`, thin LTO.

## What remains

The 92 unimplemented rows are grouped in `docs\parity\coverage-audit.md`. The
largest honest blocks:

- privacy/stealth (24 rows) — protocol-level suppression work, some ethically
  sensitive;
- media/video/sticker/status (31+ rows) — no media engine, player or sticker
  pipeline exists;
- outbound transfer policy (12 rows) — no send/batch queue to govern;
- groups (2 rows) — bulk admin actions and join requests;
- updater (3 rows), localisation (1), emoji styles (3), online alerts (1);
- branding/packaging rows (2) are not applicable to this product.

## Memory evidence

Matched runs this session (same machine, same harness):

| Build | WS | Private |
|---|---:|---:|
| Packaged 0.1.1-dev (final, 10:58) | 99.94 MiB | 88.14 MiB |
| Packaged 0.1.1-dev (matched A/B, 10:44–10:46) | 99.24 / 98.93 MiB | 88.40 / 88.32 MiB |
| Shipped 0.1.0 (matched, 10:48) | **95.30 MiB** | **87.41 MiB** |
| Shipped 0.1.0 (morning run) | 95.47 MiB | 87.60 MiB |

Matched delta is **+4 to +4.7 MiB WS / +0.4 to +1.0 MiB private**. The reference
build itself is only 0.09 MiB over the WS limit and passes the private limit, so
the gate is close but not satisfied by either build. Cutting image size by
1.16 MB changed nothing measurable; the 2 MiB font atlas is occupied by glyphs the
UI needs.

**Decision needed:** either re-baseline the gate to the measured 0.1.0 value on
the reference machine, or adopt the comparator rule (matched ZapFast Plus
measurement, lower of the two). Chasing the remaining ~4 MiB without a new
instrumented heap profile is guesswork.

## Evidence index

- `docs\parity\coverage-audit.md` — per-row disposition.
- `docs\parity\memory-baseline-review.md` — matched memory table and analysis.
- `artifacts\parity\phase1\gate.json` — all gate runs.
- `artifacts\package-proof\final\summary.json` — packaged capture proof.
- `artifacts\ui-localtime\verify-20261204.log` — test/build/hash log.
- `progress.md`, `findings.md`, `docs\status.md` — running record, including the
  UTF-8 corruption incident and the gate-noise findings.
