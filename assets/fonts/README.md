# Historical reaction fallback (no longer installed)

`GBWhatsRust-Reactions.ttf` is a small subset of Noto Emoji Regular from
`epaint_default_fonts` 0.37.0 (SIL Open Font License 1.1). It includes only
U+2764, U+1F44D, U+1F600, U+1F602, U+1F389 and U+1F64F, and the font metadata
retains the upstream copyright notice. It is renamed to GBWhatsRust Reactions.

This file is retained for provenance only. Current builds do not load it: the
build used it as a monochrome fallback before `epaint`'s `color_fonts` path was
enabled. Reaction picker emoji now come from the Windows color emoji font
(Segoe UI Emoji) through the system fallback provider. See `docs/fonts.md`.

Reproduce the old subset with fontTools 4.65.0 `subset` using those Unicode code
points, `--name-IDs=* --name-legacy --name-languages=*`, then rename name IDs 1,
4 and 6.
