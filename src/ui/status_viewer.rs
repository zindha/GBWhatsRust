//! The full-screen status viewer, as WhatsApp's desktop story view feels:
//! one status filling the window's height in a portrait frame over a dark
//! backdrop, animated progress segments at the top, author and actions
//! overlaid above, the reply bar overlaid below. Segments fill and then
//! step on by themselves (holding the pointer still pauses); the arrow
//! keys, Space, tap zones and Escape drive it too (see
//! `keys::status_viewer_keys`). Opened from the Status dialog's rows.

use egui::{Align2, Color32, CornerRadius, Rect, Sense, Vec2, pos2, vec2};

use crate::app::App;
use crate::gb::StatusKind;
use crate::i18n::gettext;
use crate::model::Action;
use crate::theme::{self, Icon, Palette};

pub(super) fn replying(ctx: &egui::Context) -> bool {
    ctx.memory(|memory| memory.has_focus(egui::Id::new("status-reply-field")))
}

/// Draws the viewer over the window while a status is open.
pub fn show(app: &mut App, ctx: &egui::Context) {
    let Some(mut viewer) = app.status_viewer.clone() else {
        return;
    };
    let palette = app.palette;
    let statuses = app.gb.statuses.clone();
    let Some(entry) = viewer.current(&statuses).cloned() else {
        app.status_viewer = None;
        return;
    };
    // Showing an entry marks it viewed once, through the same action the
    // dialog's View button uses, so the anonymity settings decide whether
    // a receipt goes out.
    if viewer.marked.as_deref() != Some(entry.id.as_str()) {
        viewer.marked = Some(entry.id.clone());
        app.status_viewer = Some(viewer.clone());
        if !entry.viewed {
            app.actions
                .push(Action::GbMarkStatusViewed(entry.id.clone()));
        }
    }
    // The display clock: segments fill as it runs, holding the pointer
    // still pauses it, and running out moves on (or closes at the end).
    let now = ctx.input(|input| input.time);
    let paused = replying(ctx)
        || !app.status_reply_text.is_empty()
        || ctx.input(|input| input.pointer.primary_down());
    viewer.tick(now, paused);
    app.status_viewer = Some(viewer.clone());
    if viewer.expired(&entry) {
        step(app, 1);
        return;
    }
    // The filling segment needs regular frames while the viewer is open.
    ctx.request_repaint_after(std::time::Duration::from_millis(50));

    let area = ctx.content_rect();
    let media_w = (area.height() * 9.0 / 16.0)
        .min(area.width() * 0.94)
        .clamp(120.0, 520.0);
    let media = Rect::from_center_size(area.center(), vec2(media_w, area.height()));
    egui::Area::new(egui::Id::new("status-viewer"))
        .fixed_pos(area.min)
        .order(egui::Order::Foreground)
        .show(ctx, |ui| {
            let (backdrop, _) =
                ui.allocate_exact_size(vec2(area.width(), area.height()), Sense::hover());
            ui.painter()
                .rect_filled(backdrop, 0.0, Color32::from_black_alpha(242));
            // Tap zones first, under the content: the card's left and right
            // edges, clear of the header above and the reply row below.
            let zones_top = media.top() + 84.0;
            let zones_bottom = (media.bottom() - 92.0).max(zones_top);
            let previous = Rect::from_min_max(
                pos2(media.left(), zones_top),
                pos2(media.left() + 48.0, zones_bottom),
            );
            let next = Rect::from_min_max(
                pos2(media.right() - 48.0, zones_top),
                pos2(media.right(), zones_bottom),
            );
            if ui
                .interact(
                    previous,
                    egui::Id::new("status-viewer-prev"),
                    Sense::click(),
                )
                .clicked()
            {
                step(app, -1);
            }
            if ui
                .interact(next, egui::Id::new("status-viewer-next"), Sense::click())
                .clicked()
            {
                step(app, 1);
            }
            media_content(app, ui, media, &entry);
            top_overlay(app, ui, &palette, media, &viewer, &statuses, &entry);
            bottom_overlay(app, ui, &palette, media, &entry);
        });
}

/// Moves the viewer one entry in `delta`'s direction; stepping past the
/// last status closes it, like the phone returning to the list.
pub(super) fn step(app: &mut App, delta: i32) {
    let statuses = app.gb.statuses.clone();
    let Some(mut viewer) = app.status_viewer.clone() else {
        return;
    };
    if viewer.step(&statuses, delta) {
        app.status_reply_text.clear();
        app.status_viewer = Some(viewer);
    } else if delta > 0 {
        app.status_viewer = None;
    }
}

/// The status itself, filling the portrait frame: a photo cover-fit inside
/// it, a video's play button, or big text over a shaded gradient.
fn media_content(app: &mut App, ui: &mut egui::Ui, media: Rect, entry: &crate::gb::StatusEntry) {
    let palette = app.palette;
    match entry.kind {
        StatusKind::Text => {
            let (top, bottom) = text_palette(entry);
            shade_band(ui.painter(), media, top, bottom);
            if let Some(text) = &entry.text {
                let laid = ui.painter().layout(
                    text.clone(),
                    theme::semibold(24.0),
                    Color32::WHITE,
                    (media.width() - 56.0).max(120.0),
                );
                let at = pos2(
                    media.center().x - laid.size().x / 2.0,
                    media.center().y - laid.size().y / 2.0,
                );
                ui.painter().galley(at, laid, Color32::WHITE);
            }
        }
        StatusKind::Image => {
            if let Some(path) = &entry.media_path {
                ui.scope_builder(
                    egui::UiBuilder::new().max_rect(media).layout(
                        egui::Layout::centered_and_justified(egui::Direction::TopDown),
                    ),
                    |ui| {
                        ui.add(
                            egui::Image::new(crate::util::image_uri(path))
                                .max_size(media.size())
                                .corner_radius(CornerRadius::same(4)),
                        );
                    },
                );
            } else {
                centered_text(ui, media, &gettext(app.locale, "Photo status"), palette.dim);
            }
        }
        StatusKind::Video => {
            ui.painter().rect_filled(media, 0.0, palette.panel);
            ui.scope_builder(
                egui::UiBuilder::new().max_rect(media).layout(
                    egui::Layout::centered_and_justified(egui::Direction::TopDown),
                ),
                |ui| {
                    ui.vertical_centered(|ui| {
                        theme::text(
                            ui,
                            gettext(app.locale, "Video status"),
                            theme::semibold(16.0),
                            palette.text,
                        );
                        if let Some(path) = &entry.media_path {
                            ui.add_space(10.0);
                            if theme::soft_button(
                                ui,
                                &palette,
                                Some(Icon::Play),
                                &gettext(app.locale, "Open video"),
                                false,
                            )
                            .clicked()
                            {
                                app.actions.push(Action::PreviewImage {
                                    path: path.clone(),
                                    chat: entry.sender.clone(),
                                    message: entry.id.clone(),
                                    card: None,
                                });
                            }
                        }
                    });
                },
            );
        }
    }
}

/// Centered muted label for a status with nothing to show.
fn centered_text(ui: &egui::Ui, rect: Rect, text: &str, color: Color32) {
    let laid = ui
        .painter()
        .layout(text.to_owned(), theme::regular(14.0), color, rect.width());
    let at = pos2(
        rect.center().x - laid.size().x / 2.0,
        rect.center().y - laid.size().y / 2.0,
    );
    ui.painter().galley(at, laid, color);
}

/// The gradient a text status sits on, chosen by its id so an author's
/// updates do not all change colour.
fn text_palette(entry: &crate::gb::StatusEntry) -> (Color32, Color32) {
    let hash = entry.id.bytes().fold(0u32, |hash, byte| {
        hash.wrapping_mul(31).wrapping_add(u32::from(byte))
    });
    match hash % 4 {
        0 => (
            Color32::from_rgb(0x0c, 0x45, 0x34),
            Color32::from_rgb(0x06, 0x1c, 0x17),
        ),
        1 => (
            Color32::from_rgb(0x14, 0x30, 0x57),
            Color32::from_rgb(0x09, 0x14, 0x26),
        ),
        2 => (
            Color32::from_rgb(0x45, 0x1d, 0x34),
            Color32::from_rgb(0x1c, 0x0b, 0x16),
        ),
        _ => (
            Color32::from_rgb(0x36, 0x30, 0x0c),
            Color32::from_rgb(0x16, 0x14, 0x07),
        ),
    }
}

/// Paints `top` at `rect`'s top shading into `bottom` at its foot, in
/// bands fine enough to read as a gradient.
fn shade_band(painter: &egui::Painter, rect: Rect, top: Color32, bottom: Color32) {
    const BANDS: usize = 24;
    let band = rect.height() / BANDS as f32;
    for index in 0..BANDS {
        let at = (index as f32 + 0.5) / BANDS as f32;
        let band_rect = Rect::from_min_size(
            pos2(rect.left(), rect.top() + band * index as f32),
            vec2(rect.width(), band + 1.0),
        );
        painter.rect_filled(band_rect, 0.0, mix(top, bottom, at));
    }
}

fn mix(a: Color32, b: Color32, at: f32) -> Color32 {
    fn channel(from: u8, to: u8, at: f32) -> u8 {
        u8::try_from(
            (f32::from(from) + (f32::from(to) - f32::from(from)) * at)
                .round()
                .clamp(0.0, 255.0) as i32,
        )
        .unwrap_or(255)
    }
    Color32::from_rgba_unmultiplied(
        channel(a.r(), b.r(), at),
        channel(a.g(), b.g(), at),
        channel(a.b(), b.b(), at),
        channel(a.a(), b.a(), at),
    )
}

/// Segments, author and actions overlaid on the frame's top, over a
/// shading band so they read over any photo.
fn top_overlay(
    app: &mut App,
    ui: &mut egui::Ui,
    palette: &Palette,
    media: Rect,
    viewer: &crate::gb::StatusViewer,
    statuses: &[crate::gb::StatusEntry],
    entry: &crate::gb::StatusEntry,
) {
    let band = Rect::from_min_max(
        media.min,
        pos2(media.right(), (media.top() + 96.0).min(media.bottom())),
    );
    shade_band(
        ui.painter(),
        band,
        Color32::from_black_alpha(165),
        Color32::TRANSPARENT,
    );
    // Progress segments: done ones full, the showing one filling with the
    // display clock, the rest faint.
    let (count, current) = viewer.segments(statuses);
    if count > 0 {
        let gap = 4.0;
        let inset = 14.0;
        let width =
            ((media.width() - inset * 2.0 - gap * (count - 1) as f32) / count as f32).max(8.0);
        let duration = crate::gb::status_duration(entry);
        let fraction = if duration.is_finite() {
            (viewer.shown_for / duration).clamp(0.0, 1.0)
        } else {
            0.0
        };
        for index in 0..count {
            let x = media.left() + inset + (width + gap) * index as f32;
            let segment = Rect::from_min_size(pos2(x, media.top() + 12.0), vec2(width, 3.0));
            ui.painter()
                .rect_filled(segment, 1.5, Color32::from_white_alpha(80));
            let filled: f32 = if index < current {
                1.0
            } else if index == current {
                fraction as f32
            } else {
                0.0
            };
            if filled > 0.0 {
                let fill = Rect::from_min_size(segment.min, vec2(width * filled, 3.0));
                ui.painter()
                    .rect_filled(fill, 1.5, Color32::from_white_alpha(235));
            }
        }
    }
    let header = Rect::from_min_max(
        pos2(media.left(), media.top() + 22.0),
        pos2(media.right(), (media.top() + 74.0).min(media.bottom())),
    );
    ui.scope_builder(egui::UiBuilder::new().max_rect(header), |ui| {
        ui.horizontal(|ui| {
            ui.add_space(14.0);
            let (rect, _) = ui.allocate_exact_size(Vec2::splat(38.0), Sense::hover());
            ui.painter()
                .circle_filled(rect.center(), 19.0, palette.surface_active);
            let initial = entry
                .sender_name
                .as_deref()
                .unwrap_or(&entry.sender)
                .chars()
                .next()
                .map_or_else(String::new, |first| first.to_string());
            ui.painter().text(
                rect.center(),
                Align2::CENTER_CENTER,
                initial,
                theme::semibold(15.0),
                Color32::WHITE,
            );
            ui.add_space(8.0);
            ui.vertical(|ui| {
                let name = entry
                    .sender_name
                    .clone()
                    .unwrap_or_else(|| app.display_name(&entry.sender));
                theme::text(ui, name, theme::semibold(14.5), Color32::WHITE);
                theme::text(
                    ui,
                    crate::gb::format_local_short(entry.timestamp),
                    theme::regular(12.0),
                    Color32::from_white_alpha(190),
                );
                if entry.deleted_by_sender {
                    theme::text(
                        ui,
                        gettext(app.locale, "Deleted by sender (preserved)"),
                        theme::medium(11.5),
                        palette.danger,
                    );
                }
            });
            ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                ui.add_space(10.0);
                if theme::icon_button(
                    ui,
                    Icon::X,
                    16.0,
                    Color32::WHITE,
                    Color32::WHITE,
                    &gettext(app.locale, "Close"),
                )
                .clicked()
                {
                    app.status_viewer = None;
                }
                if entry.text.is_some()
                    && entry.kind == StatusKind::Text
                    && theme::icon_button(
                        ui,
                        Icon::Copy,
                        16.0,
                        Color32::WHITE,
                        Color32::WHITE,
                        &gettext(app.locale, "Copy status text"),
                    )
                    .clicked()
                    && let Some(text) = &entry.text
                {
                    app.actions.push(Action::CopyText(text.clone()));
                }
                if entry.media_path.is_some()
                    && theme::icon_button(
                        ui,
                        Icon::Download,
                        16.0,
                        Color32::WHITE,
                        Color32::WHITE,
                        &gettext(app.locale, "Download status"),
                    )
                    .clicked()
                {
                    app.actions.push(Action::GbSaveStatus(entry.id.clone()));
                }
            });
        });
    });
}

/// The reply bar overlaid on the frame's foot, over a shading band.
fn bottom_overlay(
    app: &mut App,
    ui: &mut egui::Ui,
    palette: &Palette,
    media: Rect,
    entry: &crate::gb::StatusEntry,
) {
    let band = Rect::from_min_max(
        pos2(media.left(), (media.bottom() - 96.0).max(media.top())),
        media.max,
    );
    shade_band(
        ui.painter(),
        band,
        Color32::TRANSPARENT,
        Color32::from_black_alpha(165),
    );
    let row = Rect::from_min_max(
        pos2(
            media.left() + 14.0,
            (media.bottom() - 64.0).max(media.top()),
        ),
        pos2(
            media.right() - 14.0,
            (media.bottom() - 24.0).max(media.top()),
        ),
    );
    ui.scope_builder(egui::UiBuilder::new().max_rect(row), |ui| {
        ui.horizontal(|ui| {
            let name = entry
                .sender_name
                .clone()
                .unwrap_or_else(|| app.display_name(&entry.sender));
            let field = ui.add(
                egui::TextEdit::singleline(&mut app.status_reply_text)
                    .id(egui::Id::new("status-reply-field"))
                    .hint_text(gettext(app.locale, "Reply to {name}…").replace("{name}", &name))
                    .desired_width(ui.available_width() - 86.0)
                    .font(theme::regular(13.5))
                    .text_color(palette.text),
            );
            ui.ctx().data_mut(|data| {
                data.insert_temp(egui::Id::new("status-reply-field"), field.rect);
            });
            if field.lost_focus() && ui.input(|input| input.key_pressed(egui::Key::Enter)) {
                send_reply(app, entry);
                return;
            }
            let can_send = !app.status_reply_text.trim().is_empty() && app.editing.is_none();
            let sent = ui.add_enabled_ui(can_send, |ui| {
                theme::pill_button(ui, palette, &gettext(app.locale, "Send"), true)
            });
            ui.ctx().data_mut(|data| {
                data.insert_temp(egui::Id::new("status-reply-send"), sent.inner.rect);
            });
            if sent.inner.clicked() {
                send_reply(app, entry);
            }
        });
    });
}

/// Sends the typed reply to the status author and opens their chat, where
/// the outgoing message is already filed. Refused while a message edit is
/// in flight in the background chat, which `SendText` would hijack.
fn send_reply(app: &mut App, entry: &crate::gb::StatusEntry) {
    let text = app.status_reply_text.trim().to_owned();
    if text.is_empty() || app.editing.is_some() {
        return;
    }
    app.status_reply_text.clear();
    app.actions.push(Action::SendText {
        chat: entry.sender.clone(),
        text,
        quoting: Some(crate::model::ReplyTarget {
            id: entry.id.clone(),
            chat: Some("status@broadcast".into()),
        }),
    });
    app.status_viewer = None;
    app.actions.push(Action::OpenChat(entry.sender.clone()));
}
