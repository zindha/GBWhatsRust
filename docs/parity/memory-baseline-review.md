# Memory baseline review — 2026-12-05

`quality-gates.md` sets the QR-idle acceptance at **<95.207 MiB working set and
<87.699 MiB private** (99,831,808 / 91,959,296 bytes). This note records why the
recorded builds had not passed both limits. Historical measurements below do not
establish that the requirement is impossible or justify relaxing it.

## Measurements (same foreground procedure, 122–123 complete samples, 1280x800)

| Build | Idle WS median | Idle private median | Verdict |
|---|---:|---:|---|
| Shipped 0.1.0, same-session matched run (10:48) | 99,930,112 B (95.30 MiB) | 91,652,096 B (87.41 MiB) | **fails WS by 0.09 MiB, passes private** |
| Packaged 0.1.1-dev run A (10:44) | 104,058,880 B (99.24 MiB) | 92,692,480 B (88.40 MiB) | fails +4.03 / +0.70 MiB |
| Packaged 0.1.1-dev run B (10:46) | 103,739,392 B (98.93 MiB) | 92,606,464 B (88.32 MiB) | fails +3.72 / +0.62 MiB |
| Shipped 0.1.0, earlier same-session run (05:48) | 102,313,984 B (97.57 MiB) | 92,172,288 B (87.91 MiB) | fails +2.37 / +0.20 MiB |
| Current 00:48 build, morning run | 105,857,024 B (100.95 MiB) | 94,351,360 B (89.98 MiB) | +5.75 / +2.28 MiB |

The matched pair from the same session is the useful evidence: current code is
**+3.8 to +4.1 MiB WS / +1.0 MiB private** over the shipped build, and the shipped
build itself sits **within 0.09 MiB of the WS limit** on a quiet desktop. The
absolute level moved by up to 2.3 MiB for the same 0.1.0 binary across the day
(95.30 / 95.47 / 97.57 MiB), which is why only interleaved comparisons are
trustworthy.

The practical target is therefore a **~4 MiB** reduction, not the 6.5 MiB implied
by a single morning run. That is still larger than anything the experiments so
far achieved: dropping the image by 1.16 MB changed nothing measurable, and the
2 MiB font atlas is occupied by glyphs the UI needs.

The gate now prints these verdicts itself; the earlier "Invalid or insufficient
harness metrics" was a strict-mode bug in `Test-PhaseGate.ps1`, fixed on
2026-12-05.

## What the delta is not

- **Not DirectWrite.** `dwrite.dll` was imported at process start; delay-loading
  it removed the module from the idle process but changed the median by only
  0.24 MiB.
- **Not executable size.** Cutting the image by 1.16 MB (`opt-level="z"`, thin
  LTO) produced 101.42 MiB WS versus 100.95 MiB for the larger build — no
  improvement beyond run-to-run noise, so image pages are not the lever.
- **Not the font atlas alone.** The atlas at QR idle is 16384×32 pixels
  (≈2 MiB CPU + GPU). That is a candidate for trimming, but it cannot explain
  the full gap by itself.
- The remainder tracks the executable image size (+1.8 MB over 0.1.0), loaded
  modules (+1.5 MB) and roughly 2.5 MiB of extra committed private memory.

## Acceptance boundary

The baseline is a fixed product limit, not a requirement to match a reference
binary's latest noisy reading. A reference run above the limit does not prove
that a leaner implementation is impossible. The comparator rule in
`quality-gates.md` can only tighten the limits; it cannot relax them.

Fresh-binary scanning and focus changes are possible confounders, not permission
to discard a complete failing measurement. Preserve every run and its harness
verdict. Only the documented procedure, complete samples and both strict medians
can support acceptance. No gate-passing claim is made by this review.

The current integration reduces the initial atlas width to 2048, matching the
largest supported decoded texture. Its memory effect must be measured on the
final executable; allocation arithmetic is not a gate result.
