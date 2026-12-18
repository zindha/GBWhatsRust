//! Vector-painted pairing QR code for sharp output at any zoom.

use egui::{Color32, ColorImage, Rect, TextureHandle, Ui, pos2, vec2};

/// QR quiet-zone width in modules.
const QUIET: usize = 4;

pub struct Qr {
    width: usize,
    dark: Vec<bool>,
}

impl Qr {
    pub fn encode(text: &str) -> Option<Self> {
        let code = qrcode::QrCode::new(text.as_bytes()).ok()?;
        let width = code.width();
        let dark = code
            .to_colors()
            .into_iter()
            .map(|color| color == qrcode::Color::Dark)
            .collect();
        Some(Self { width, dark })
    }

    /// Paints the largest centered code that fits `rect`, including its white quiet zone.
    ///
    /// One nearest-filtered texture with a texel per module replaces a shape
    /// per dark run, keeping the code crisp at any zoom.
    pub fn paint(&self, ui: &Ui, rect: Rect, dark: Color32, light: Color32) {
        let total = self.width + 2 * QUIET;
        // Whole device pixels per module keep edges crisp and seams absent.
        let ppp = ui.ctx().pixels_per_point();
        let module_px = ((rect.width().min(rect.height()) / total as f32) * ppp).floor();
        if module_px <= 0.0 {
            return;
        }
        let side_px = module_px * total as f32;
        let origin_px = (rect.center() * ppp - vec2(side_px, side_px) / 2.0).round();
        let rect = Rect::from_min_size(origin_px / ppp, vec2(side_px, side_px) / ppp);
        let painter = ui.painter();
        painter.rect_filled(rect, 4.0, light);

        let mut hash = 0xcbf2_9ce4_8422_2325_u64;
        for &module in &self.dark {
            hash = (hash ^ u64::from(module)).wrapping_mul(0x100_0000_01b3);
        }
        let ctx = ui.ctx();
        let key = egui::Id::new("pairing-qr-texture");
        let cached = ctx.data(|data| data.get_temp::<(u64, TextureHandle)>(key));
        let texture = match cached {
            Some((cached_hash, texture)) if cached_hash == hash => texture,
            _ => {
                let mut image = ColorImage::filled([total, total], Color32::TRANSPARENT);
                for y in 0..self.width {
                    for x in 0..self.width {
                        if self.dark[y * self.width + x] {
                            image[(x + QUIET, y + QUIET)] = dark;
                        }
                    }
                }
                let texture = ctx.load_texture(
                    format!("pairing-qr-{hash:016x}"),
                    image,
                    egui::TextureOptions::NEAREST,
                );
                ctx.data_mut(|data| data.insert_temp(key, (hash, texture.clone())));
                texture
            }
        };
        painter.image(
            texture.id(),
            rect,
            Rect::from_min_max(pos2(0.0, 0.0), pos2(1.0, 1.0)),
            Color32::WHITE,
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn encodes_a_linking_string() {
        let qr = Qr::encode("2@abcdefghijklmnopqrstuvwxyz,ABCDEFGHIJKLMNOPQRSTUVWXYZ,0123456789,=")
            .expect("encodes");
        assert!(qr.width >= 21);
        assert_eq!(qr.dark.len(), qr.width * qr.width);
        // The finder-pattern corner is always dark.
        assert!(qr.dark[0]);
    }
}
