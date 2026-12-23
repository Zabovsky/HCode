//! Desktop host adapter for `opencode-feature-egg` (`features/egg`).
//!
//! On `wasm32`, the 3D `wgpu` pin board, Brick Breaker game, and Web Audio synth are omitted to
//! keep `app_bg.wasm` lean; only the static new-session wordmark and a zero-sized `EGG` slot
//! remain so `view::draft` and `view::mod` work identically without `opencode-feature-egg`.

use opencode_kernel::Slot;

pub(crate) static EGG: Slot<Egg> = Slot::new();

const WORDMARK_COUNTER_BIT: u8 = 0x80;

const fn wordmark_entry(x: u8, y: u8, w: u8, h: u8, counter: bool) -> [u8; 4] {
    assert!(h < WORDMARK_COUNTER_BIT);
    [x, y, w, if counter { h | WORDMARK_COUNTER_BIT } else { h }]
}

/// HCode in the same block letters as OpenCode's `234×42` wordmark: `h` with a left
/// ascender, then the original `c`, `o`, `d` and `e` cells, 30 units apart.
pub(crate) const HCODE_WORDMARK_W: f32 = 144.0;
pub(crate) const HCODE_WORDMARK_H: f32 = 42.0;

pub(crate) static WORDMARK_RECTS: [[u8; 4]; 24] = [
    wordmark_entry(0, 0, 6, 36, false), wordmark_entry(0, 6, 18, 6, false), wordmark_entry(18, 12, 6, 24, false), wordmark_entry(6, 18, 12, 18, true),
    wordmark_entry(30, 6, 24, 6, false), wordmark_entry(30, 12, 6, 18, false), wordmark_entry(30, 30, 24, 6, false), wordmark_entry(36, 18, 18, 12, true),
    wordmark_entry(60, 6, 24, 6, false), wordmark_entry(60, 12, 6, 24, false), wordmark_entry(78, 12, 6, 24, false), wordmark_entry(66, 30, 12, 6, false), wordmark_entry(66, 18, 12, 12, true),
    wordmark_entry(90, 6, 18, 6, false), wordmark_entry(108, 0, 6, 36, false), wordmark_entry(90, 12, 6, 24, false), wordmark_entry(96, 30, 12, 6, false), wordmark_entry(96, 18, 12, 12, true),
    wordmark_entry(120, 6, 24, 6, false), wordmark_entry(120, 12, 6, 24, false), wordmark_entry(138, 12, 6, 12, false), wordmark_entry(126, 18, 12, 6, false), wordmark_entry(126, 30, 18, 6, false), wordmark_entry(126, 24, 18, 6, true),
];

/// Unpacks one [`WORDMARK_RECTS`] entry into `(x, y, w, h, counter)` in `144×42` units.
#[inline]
pub(crate) fn wordmark_rect([x, y, w, h]: [u8; 4]) -> (f32, f32, f32, f32, bool) {
    (f32::from(x), f32::from(y), f32::from(w), f32::from(h & !WORDMARK_COUNTER_BIT), (h & WORDMARK_COUNTER_BIT) != 0)
}

/// Flat HCode wordmark at `k` points per grid unit.
pub(crate) fn hcode_logo(k: f32, stem: rune::Color, weak: rune::Color) -> rune::El {
    let mut logo = rune::el().size(HCODE_WORDMARK_W * k, HCODE_WORDMARK_H * k).dir(rune::Direction::Ltr);
    for &packed in &WORDMARK_RECTS {
        let (x, y, w, h, counter) = wordmark_rect(packed);
        logo = logo.child(rune::el().absolute(x * k, y * k).size(w * k, h * k).fill(if counter { weak } else { stem }));
    }
    logo
}

/// Wordmark ink used on Home and the connect screen.
pub(crate) fn hcode_logo_colors(p: &crate::palette::Pal) -> (rune::Color, rune::Color) {
    (p.text.alpha(if p.dark { 0.28 } else { 0.22 }), p.text.alpha(if p.dark { 0.12 } else { 0.08 }))
}

#[cfg(not(target_arch = "wasm32"))]
mod native {
    pub use opencode_feature_egg::*;

    use opencode_kernel::{CommandEntry, Feature, KernelBuilder};

    use super::EGG;
    use crate::{App, Route};

    impl opencode_feature_egg::EggHost for App {
        fn egg(&self) -> &Egg {
            // Untracked: egg frames step and draw without the view running; `egg::poll` says when
            // the view must rebuild.
            self.kernel.slots.untracked(&EGG)
        }

        fn egg_mut(&mut self) -> &mut Egg {
            self.kernel.slots.get_mut(&EGG)
        }

        fn is_draft_route(&self) -> bool {
            matches!(&*self.route, Route::Draft(_))
        }

        fn interface_sounds(&self) -> bool {
            self.settings.sounds.interface
        }

        fn focus_composer(&mut self) {
            self.composer.focused = true;
        }

        fn is_gpu_renderer(&self) -> bool {
            self.active_renderer().is_gpu()
        }
    }

    /// Kernel feature registration for the new-session Easter egg.
    pub struct EggFeature;

    impl Feature<App> for EggFeature {
        fn id(&self) -> &'static str {
            "feature.egg"
        }

        fn register(&self, builder: &mut KernelBuilder<App>) {
            builder.register_slot(&EGG);
            builder.add_command(
                CommandEntry::from_key(
                    "egg.play",
                    opencode_i18n::key!("rune.egg.play"),
                    crate::commands::order::EGG_PLAY,
                    |s, tx| run_play_command(s, tx),
                )
                .when(|s| can_play_command(s)),
            );
            builder.schedule(crate::tick::stage::INGEST_LOCAL, "egg.poll", |s, now, tx| {
                poll(s, now, tx)
            });
            builder.add_visibility("egg.visibility", |s, shown, tx| visibility(s, shown, tx));
        }
    }
}

#[cfg(not(target_arch = "wasm32"))]
pub use native::*;

#[cfg(target_arch = "wasm32")]
mod web {
    use opencode_kernel::{Feature, KernelBuilder};

    use super::EGG;
    use crate::App;

    #[derive(Default)]
    pub struct Egg;

    /// Kernel feature registration for the no-op browser wordmark slot.
    pub struct EggFeature;

    impl Feature<App> for EggFeature {
        fn id(&self) -> &'static str {
            "feature.egg"
        }

        fn register(&self, builder: &mut KernelBuilder<App>) {
            builder.register_slot(&EGG);
        }
    }

    pub mod view {
        use opencode_ui::palette::Pal;
        use rune::{El, el, row};

        use super::super::{HCODE_WORDMARK_W, hcode_logo};
        use crate::App;

        /// The flat new-session HCode wordmark, same block letters and layout as OpenCode's
        /// (`new-session/view.tsx:105-113`), without the interactive Easter egg.
        pub fn wordmark(_s: &App, p: &Pal, width: f32, top: Option<f32>, _dark: bool) -> El {
            let width = f64::from(if width > 0.0 { width } else { 1280.0 });
            let span = 0.8 * (width - 48.0).min(720.0);
            let content = (width - 48.0).min(880.0);
            let bx = 24.0 + (width - 48.0 - content) / 2.0 + (content - span) / 2.0;
            let by = f64::from(top.unwrap_or(0.0));
            let bw = span;
            let bh = span * 42.0 / 234.0;
            let pitch = (bw / 78.0).round().max(3.0);
            let sx = (bx + (bw - pitch * 78.0) / 2.0).round();
            let sy = (by + (bh - pitch * 14.0) / 2.0).round();
            let k = (pitch / 3.0) as f32;
            let at = [(sx - bx) as f32 + (234.0 - HCODE_WORDMARK_W) * k / 2.0, (sy - by) as f32];
            let (stem, weak) = letter_colors(p);
            let (stem, weak) = (stem.alpha(stem.a * 0.16), weak.alpha(weak.a * 0.16));
            let still = hcode_logo(k, stem, weak).key("wordmark").absolute(at[0], at[1]);
            let boxed =
                el().key("wordmark-box").w(bw as f32).h(bh as f32).instant_changes().child(still);
            row().key("wordmark-row").w_full().justify_center().child(boxed)
        }

        fn letter_colors(p: &Pal) -> (rune::Color, rune::Color) {
            let hex = |h: &str| rune::color::hex(h).unwrap_or(rune::Color::BLACK);
            match (p.theme, p.dark) {
                (0, true) => (hex("#7e7e7e"), hex("#343434")),
                (0, false) => (hex("#8f8f8f"), hex("#8f8f8f").alpha(0.3)),
                (_, _) => (p.standard.icon, p.standard.icon.alpha(0.3)),
            }
        }
    }
}

#[cfg(target_arch = "wasm32")]
pub use web::*;
