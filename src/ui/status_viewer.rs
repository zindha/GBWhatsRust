//! The full-screen status viewer: one captured status at a time, stepping
//! through every author's statuses in captured order. Opened from the
//! Status dialog's rows; the arrow keys, Space and Escape drive it (see
//! `keys::status_viewer_keys`).

use egui::{Align2, CornerRadius, Rect, Sense, Stroke, Vec2, pos2, vec2};

use crate::app::App;
use crate::gb::StatusKind;
use crate::i18n::gettext;
use crate::model::Action;
use crate::theme::{self, Icon, Palette};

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
    let area = ctx.content_rect();
    let card = Rect::from_center_size(
        area.center(),
        vec2(
            (area.width() * 0.92).min(440.0),
            (area.height() * 0.92).min(760.0),
        ),
    );
    egui::Area::new(egui::Id::new("status-viewer"))
        .fixed_pos(area.min)
        .order(egui::Order::Foreground)
        .show(ctx, |ui| {
            let (backdrop, _) =
                ui.allocate_exact_size(vec2(area.width(), area.height()), Sense::hover());
            ui.painter().rect_filled(backdrop, 0.0, palette.shadow);
            ui.scope_builder(egui::UiBuilder::new().max_rect(card), |ui| {
                ui.painter()
                    .rect_filled(card, CornerRadius::same(12), palette.panel);
                ui.painter().rect_stroke(
                    card,
                    CornerRadius::same(12),
                    Stroke::new(1.0, palette.outline),
                    egui::StrokeKind::Inside,
                );
                ui.set_width(card.width());
                ui.add_space(12.0);
                segments(ui, &palette, &viewer, &statuses);
                header(app, ui, &entry);
                media(app, ui, &entry);
                footer(app, ui, &entry);
            });
            // Click strips along the card's edges, clear of the header above
            // and the reply row at the foot: left goes back, right goes on,
            // like tapping a story on the phone.
            let zones = Rect::from_min_max(
                pos2(card.left(), card.top() + 64.0),
                pos2(card.right(), (card.bottom() - 96.0).max(card.top() + 64.0)),
            );
            let previous = Rect::from_min_max(zones.min, pos2(zones.left() + 48.0, zones.bottom()));
            let next = Rect::from_min_max(pos2(zones.right() - 48.0, zones.top()), zones.max);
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
        });
}

/// Moves the viewer one entry in `delta`'s direction; stepping past the
/// last status closes it, like the phone returning to the list.
fn step(app: &mut App, delta: i32) {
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

/// The author's progress segments across the card's top.
fn segments(
    ui: &mut egui::Ui,
    palette: &Palette,
    viewer: &crate::gb::StatusViewer,
    statuses: &[crate::gb::StatusEntry],
) {
    let (count, current) = viewer.segments(statuses);
    if count == 0 {
        return;
    }
    ui.horizontal(|ui| {
        ui.add_space(14.0);
        let gap = 4.0;
        let total = ui.available_width() - 14.0;
        let segment = ((total - gap * (count - 1) as f32) / count as f32).max(8.0);
        for index in 0..count {
            let (rect, _) = ui.allocate_exact_size(vec2(segment, 3.0), Sense::hover());
            let color = if index <= current {
                palette.accent
            } else {
                palette.outline
            };
            ui.painter().rect_filled(rect, 1.5, color);
        }
    });
}

/// The author's initial, name and time, with download and close buttons.
fn header(app: &mut App, ui: &mut egui::Ui, entry: &crate::gb::StatusEntry) {
    let palette = app.palette;
    ui.add_space(8.0);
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
            palette.text,
        );
        ui.add_space(8.0);
        ui.vertical(|ui| {
            let name = entry
                .sender_name
                .clone()
                .unwrap_or_else(|| app.display_name(&entry.sender));
            theme::text(ui, name, theme::semibold(14.5), palette.text);
            theme::text(
                ui,
                crate::gb::format_local_short(entry.timestamp),
                theme::regular(12.0),
                palette.secondary,
            );
        });
        ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
            ui.add_space(10.0);
            if theme::icon_button(
                ui,
                Icon::X,
                16.0,
                palette.secondary,
                palette.text,
                &gettext(app.locale, "Close"),
            )
            .clicked()
            {
                app.status_viewer = None;
            }
            if entry.media_path.is_some()
                && theme::icon_button(
                    ui,
                    Icon::Download,
                    16.0,
                    palette.secondary,
                    palette.text,
                    &gettext(app.locale, "Download status"),
                )
                .clicked()
            {
                app.actions.push(Action::GbSaveStatus(entry.id.clone()));
            }
        });
    });
}

/// The status itself: big text, a photo, or a video's open button.
fn media(app: &mut App, ui: &mut egui::Ui, entry: &crate::gb::StatusEntry) {
    let palette = app.palette;
    let width = ui.available_width();
    ui.add_space(10.0);
    ui.vertical_centered(|ui| {
        match entry.kind {
            StatusKind::Text => {
                if let Some(text) = &entry.text {
                    let laid = ui.painter().layout(
                        text.clone(),
                        theme::semibold(21.0),
                        palette.text,
                        (width - 48.0).max(120.0),
                    );
                    let height = laid.size().y;
                    let (rect, _) = ui.allocate_exact_size(
                        vec2((width - 48.0).max(120.0), height),
                        Sense::hover(),
                    );
                    ui.painter().galley(rect.min, laid, palette.text);
                }
            }
            StatusKind::Image => {
                if let Some(path) = &entry.media_path {
                    ui.add(
                        egui::Image::new(crate::util::image_uri(path))
                            .max_size(vec2((width - 28.0).max(80.0), 480.0))
                            .corner_radius(CornerRadius::same(8)),
                    );
                } else {
                    theme::text(
                        ui,
                        gettext(app.locale, "Photo status"),
                        theme::regular(14.0),
                        palette.secondary,
                    );
                }
            }
            StatusKind::Video => {
                theme::text(
                    ui,
                    gettext(app.locale, "Video status"),
                    theme::semibold(16.0),
                    palette.text,
                );
                if let Some(path) = &entry.media_path {
                    ui.add_space(8.0);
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
            }
        }
        if entry.deleted_by_sender {
            ui.add_space(6.0);
            theme::text(
                ui,
                gettext(app.locale, "· Deleted by sender (preserved)"),
                theme::medium(12.0),
                palette.danger,
            );
        }
    });
}

/// The reply field and keyboard hint at the card's foot.
fn footer(app: &mut App, ui: &mut egui::Ui, entry: &crate::gb::StatusEntry) {
    let palette = app.palette;
    ui.with_layout(egui::Layout::bottom_up(egui::Align::Center), |ui| {
        ui.add_space(12.0);
        theme::text(
            ui,
            gettext(app.locale, "← → to browse · Esc to close"),
            theme::regular(11.5),
            palette.secondary,
        );
        ui.add_space(8.0);
        ui.horizontal(|ui| {
            let name = entry
                .sender_name
                .clone()
                .unwrap_or_else(|| app.display_name(&entry.sender));
            let field = ui.add(
                egui::TextEdit::singleline(&mut app.status_reply_text)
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
                theme::pill_button(ui, &palette, &gettext(app.locale, "Send"), true)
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
        quoting: None,
    });
    app.status_viewer = None;
    app.actions.push(Action::OpenChat(entry.sender.clone()));
}
