# Text, Indic scripts and emoji

WhatsRust 0.2.0 uses the operating system's font fallback instead of bundling
large font files. The bundled `epaint` fonts remain the first choice for Latin,
Greek and Cyrillic text.

## Where the glyphs come from

`eframe` 0.37 is built with its `system_fonts` feature. Its
`egui_system_font_provider::SystemFontProvider` uses DirectWrite through
`fontique` to find an installed font for a character that no bundled font has.
Font files are memory-mapped, not copied into a `Vec<u8>`.

The application sets `NativeOptions::system_font_fallback = false` and installs
the same provider from `ensure_system_fallback` on the first character the
bundled fonts cannot draw. This keeps the ASCII-only QR-idle screen free of the
provider's startup enumeration, while a conversation or a Tamil chat name
receives the fallback before its next repaint.

Measured on Windows 11 build 26300 (this machine):

| Script | First font in the proportional fallback chain | Glyph pixels |
|---|---|---|
| Tamil | `system:Nirmala UI:1:0` | outline |
| Devanagari, Bengali, Gurmukhi, Gujarati, Odia, Telugu, Kannada, Malayalam, Sinhala | `system:Nirmala UI:1:0` | outline |
| Thai | `system:Leelawadee UI:1:0` | outline |
| Arabic, Hebrew | `system:Arial:0:0` | outline |
| Emoji (😀 😎 👍 ❤ 😂 🎉 🙏) | `system:Segoe UI Emoji:0:0` | **color** (COLR) |

The provider is asked only when an installed face has no glyph. An ASCII-only
window never loads a system font. This is covered by
`ui_still_draws_and_never_discovers_fonts_for_ascii_only_text`.

## Color emoji

`epaint` 0.37 can rasterize `COLR`/`CPAL`, `sbix` and `CBDT` glyphs, but its
`color_fonts` feature is not enabled by `egui` or `eframe`. WhatsRust enables it
on the shared `epaint` crate:

```toml
epaint = { version = "0.37", default-features = false, features = ["color_fonts"] }
```

The glyph then travels through `FontFace::rasterize_color_glyph`, the atlas keeps
its colors (`FontColorTransferFunction::Off`), and the tessellator does not tint
it. `design::tests::emoji_renders_through_the_color_glyph_path_with_segoe_ui_emoji`
asserts `Glyph::is_color` and painted pixels for every picker reaction.

### What is not possible or not claimed

- WhatsApp's emoji artwork is proprietary and is not copied, extracted or
  redistributed. WhatsRust uses the Windows color emoji set (Segoe UI Emoji),
  which is also yellow for the face emoji in the picker. It is not byte-for-byte
  WhatsApp's set.
- Color emoji requires `color_fonts`; without that feature Segoe UI Emoji's COLR
  glyphs have empty outlines and produce no pixels. The old build did not enable
  it.
- The monospace family keeps `epaint`'s bundled Noto Emoji (monochrome), so code
  spans use monochrome emoji. Proportional text, chat names, headings, messages
  and the reaction picker use the color path.
- If `Nirmala UI` or `Segoe UI Emoji` is not installed, the corresponding text is
  tofu. Both are part of a standard Windows 11 install.

## Removed eager font reads

The previous build read `C:\Windows\Fonts\seguiemj.ttf` (12,934,920 bytes) into a
`Vec<u8>` and installed it with `Context::set_fonts` when a conversation opened.
It also bundled a 5.5 KB monochrome reaction subset that outranked the OS color
font. Both are gone. Segoe UI Emoji is now memory-mapped by the system provider
only when an emoji glyph is first requested, and the color path replaces the
monochrome subset.

## Memory

Empty QR-idle profile, 60 s settle plus 60 s idle at 1 Hz, foreground 1280x800,
one process, `scripts/Measure-Memory.ps1`:

| Metric | Previous build (2 runs) | This build (3 runs) | Delta |
|---|---:|---:|---:|
| Private-bytes median | 92,397,568 B (88.117 MiB) | 92,463,104 B (88.180 MiB) | +65,536 B |
| Working-set median | 104,697,856 B (99.848 MiB) | 103,387,136 B (98.598 MiB) | −1,310,720 B |

The phase limit for private bytes is 93,007,872 B (88.699 MiB); this build is
544,768 B under it. Every run had 122 complete samples, zero incomplete samples
and one process. No empty-profile run logged the lazy-provider message, so the
ASCII QR screen paid nothing for fonts. The fixture run logs it once when the
Tamil chat list appears.

## Verification

- `design::tests::tamil_text_is_painted_by_the_system_fallback_font`
- `design::tests::every_indic_script_selects_a_system_font_with_real_glyphs`
- `design::tests::emoji_renders_through_the_color_glyph_path_with_segoe_ui_emoji`
- `design::tests::a_chat_name_with_tamil_text_and_an_emoji_draws_in_a_heading`
- `design::tests::unknown_or_unassigned_text_does_not_panic`
- `design::tests::ui_still_draws_and_never_discovers_fonts_for_ascii_only_text`

Memory evidence and the packaged screenshot are recorded in the phase artifact
folder; the numbers are in the final report for this change.
