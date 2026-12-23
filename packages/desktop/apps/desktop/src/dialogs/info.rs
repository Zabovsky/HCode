//! HCode Info overlay: fork notice, repository links, and in-app Help.

use opencode_i18n::t;
use opencode_kernel::{Feature, KernelBuilder, OverlayRegistration, Slot};
use opencode_ui::dialog::TITLE;
use opencode_ui::palette::{Pal, kit};
use opencode_ui::widgets::{BODY, DialogKind, DialogSize, Fit, button, dialog_card, dialog_window};
use rune::{Cx, El, Tx, col, row, spacer, text};
use rune_kit::ButtonVariant;

use crate::App;

pub(crate) static INFO: Slot<Info> = Slot::new();
const OVERLAY_ID: &str = "overlay.hcode.info";
const REPO_URL: &str = "https://github.com/Zabovsky/HCode";
const UPSTREAM_URL: &str = "https://github.com/anomalyco/opencode";

#[derive(Default)]
pub(crate) struct Info {
    open: bool,
}

pub(crate) fn open(s: &mut App, tx: &mut Tx) {
    tx.instant();
    s.kernel.slots.get_mut(&INFO).open = true;
}

pub(crate) fn close(s: &mut App, tx: &mut Tx) {
    tx.instant();
    s.kernel.slots.get_mut(&INFO).open = false;
}

fn showing(s: &App) -> bool {
    s.kernel.slots.get(&INFO).open
}

fn dialog(s: &App, p: &Pal, cx: &mut Cx<App>) -> Vec<El> {
    let k = &kit(p);
    let card = dialog_card(p, DialogKind::Form)
        .key("hcode-info-card")
        .clip_soft(0.0)
        .child(
            col()
                .w_full()
                .padding(16.0)
                .gap(12.0)
                .child(text(t!("rune.hcode.info.title")).font(TITLE).color(p.text).wrap().w_full())
                .child(text(t!("rune.hcode.info.body")).font(BODY).color(p.muted).wrap().w_full())
                .child(text(t!("rune.hcode.help.body")).font(BODY).color(p.muted).wrap().w_full())
                .child(
                    button(t!("rune.hcode.info.repo"), ButtonVariant::Ghost)
                        .on_press(|_: &mut App, tx: &mut Tx| {
                            crate::open_in::open_external(tx, REPO_URL);
                        })
                        .build(k)
                        .key("hcode-info-repo"),
                )
                .child(
                    button(t!("rune.hcode.info.upstream"), ButtonVariant::Ghost)
                        .on_press(|_: &mut App, tx: &mut Tx| {
                            crate::open_in::open_external(tx, UPSTREAM_URL);
                        })
                        .build(k)
                        .key("hcode-info-upstream"),
                )
                .child(
                    row()
                        .w_full()
                        .child(spacer())
                        .child(
                            button(t!("common.close"), ButtonVariant::Contrast)
                                .on_press(|s: &mut App, tx: &mut Tx| close(s, tx))
                                .build(k)
                                .key("hcode-info-close"),
                        ),
                ),
        );
    crate::widgets::sized_modal("hcode-info", p, DialogSize::Tall, Fit::Content, dialog_window(cx, s.effective_zoom()), card)
}

pub struct InfoFeature;

impl Feature<App> for InfoFeature {
    fn id(&self) -> &'static str {
        "feature.hcode.info"
    }

    fn register(&self, builder: &mut KernelBuilder<App>) {
        builder.register_slot(&INFO);
        builder.register_overlay(
            OverlayRegistration::<App>::new(OVERLAY_ID)
                .with_is_open(showing)
                .with_render(crate::overlays::layer::DIALOG, |s, cx| dialog(s, &crate::palette::pal(s.dark(cx)), cx))
                .with_dismiss(|s, tx| close(s, tx)),
        );
    }
}
