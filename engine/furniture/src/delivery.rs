use std::f64::consts::FRAC_PI_2;

use geometry::RoomShape;

use crate::{
    fit::Verdict,
    item::{Accuracy, EPS, root_sum_square},
    model::Size,
};

/// Can an item be carried into the room? Looks at the door only, not at
/// corridors, stairs or corners on the way.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct DeliveryReport {
    /// The best way in.
    pub opening: usize,
    /// Space left in the opening, in metres.
    pub margin: f64,
    /// How far `margin` may be off.
    pub uncertainty: f64,
    /// `margin` compared with `uncertainty`.
    pub verdict: Verdict,
    /// It only goes through leaning over.
    pub tilted: bool,
}

/// Checks a box of this size against every door and passage. None when the
/// room has none yet.
pub fn check_delivery(room: &RoomShape, size: Size, accuracy: Accuracy) -> Option<DeliveryReport> {
    let Size {
        width,
        depth,
        height,
    } = size;
    // Carried along one of its sides, it shows the other two to the door.
    let faces = [(width, depth), (depth, height), (width, height)];
    room.openings
        .iter()
        .enumerate()
        .filter(|(_, o)| o.sill <= EPS)
        .map(|(opening, o)| {
            let (mut straight, mut best) = (f64::NEG_INFINITY, f64::NEG_INFINITY);
            for (p, q) in faces {
                let margin = |turn: f64| {
                    let (s, c) = turn.sin_cos();
                    (o.width - (p * c + q * s)).min(o.height - (p * s + q * c))
                };
                straight = straight.max(margin(0.0)).max(margin(FRAC_PI_2));
                best = best.max(best_turn(&margin));
            }
            // The opening and the item were both measured by someone.
            let uncertainty =
                root_sum_square(&[accuracy.item_m, accuracy.item_m, accuracy.scale * o.width]);
            DeliveryReport {
                opening,
                margin: best.max(straight),
                uncertainty,
                verdict: Verdict::of(best.max(straight), uncertainty),
                tilted: straight <= uncertainty && best > straight + EPS,
            }
        })
        .max_by(|a, b| a.margin.total_cmp(&b.margin))
}

/// The best margin over all angles from flat to upright.
fn best_turn(margin: &impl Fn(f64) -> f64) -> f64 {
    const STEPS: u32 = 180;
    let step = FRAC_PI_2 / f64::from(STEPS);
    let start = (0..=STEPS)
        .map(|i| f64::from(i) * step)
        .max_by(|a, b| margin(*a).total_cmp(&margin(*b)))
        .unwrap_or(0.0);
    let (mut low, mut high) = ((start - step).max(0.0), (start + step).min(FRAC_PI_2));
    for _ in 0..50 {
        let third = (high - low) / 3.0;
        if margin(low + third) < margin(high - third) {
            low += third;
        } else {
            high -= third;
        }
    }
    margin(start).max(margin(f64::midpoint(low, high)))
}
