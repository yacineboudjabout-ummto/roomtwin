//! Quick shapes for the search. They are never smaller than the real parts, so
//! what passes here passes the fit engine too.

use furniture::{Item, ItemKind, Mount, parts};
use geometry::RoomShape;
use glam::DVec2;

use crate::{config, units::Pose};

/// Touching is allowed; this much overlap is not.
const EPS: f64 = 1e-7;

/// An upright box, turned on the floor.
#[derive(Debug, Clone, Copy)]
pub(crate) struct Block {
    pub(crate) centre: DVec2,
    /// Its x axis on the floor; the other one follows from it.
    pub(crate) x: DVec2,
    pub(crate) half: DVec2,
    pub(crate) low: f64,
    pub(crate) high: f64,
}

/// The two axes of an item on the floor.
pub(crate) fn axes(rotation: f64) -> [DVec2; 2] {
    let (sin, cos) = rotation.sin_cos();
    [DVec2::new(cos, -sin), DVec2::new(sin, cos)]
}

pub(crate) fn floor_point(item: &Item) -> DVec2 {
    DVec2::new(item.position.x, item.position.z)
}

pub(crate) fn is_corner_desk(kind: ItemKind) -> bool {
    matches!(kind, ItemKind::CornerDesk | ItemKind::CornerDeskRight)
}

/// The boxes of an item. Corner desks have two, so a chair fits inside.
pub(crate) fn blocks(item: &Item) -> Vec<Block> {
    let [x, z] = axes(item.rotation);
    let (low, high) = (item.position.y, item.position.y + item.size.height);
    let make = |min: DVec2, max: DVec2| {
        let middle = (min + max) / 2.0;
        Block {
            centre: floor_point(item) + x * middle.x + z * middle.y,
            x,
            half: (max - min) / 2.0,
            low,
            high,
        }
    };
    if is_corner_desk(item.kind) {
        return tops(item).into_iter().map(|(a, b)| make(a, b)).collect();
    }
    let half = DVec2::new(item.size.width, item.size.depth) / 2.0;
    vec![make(-half, half)]
}

/// Surfaces of an item on which things can stand, in its own axes.
pub(crate) fn tops(item: &Item) -> Vec<(DVec2, DVec2)> {
    parts(item.kind, item.size)
        .iter()
        .filter(|p| p.supports)
        .map(|p| (DVec2::new(p.min.x, p.min.z), DVec2::new(p.max.x, p.max.z)))
        .collect()
}

impl Block {
    fn z(&self) -> DVec2 {
        -self.x.perp()
    }

    pub(crate) fn corners(&self) -> [DVec2; 4] {
        let (x, z) = (self.x * self.half.x, self.z() * self.half.y);
        [
            self.centre - x - z,
            self.centre + x - z,
            self.centre + x + z,
            self.centre - x + z,
        ]
    }

    /// Carried along when everything moves from the origin to a pose.
    pub(crate) fn moved(&self, pose: Pose) -> Self {
        let [x, z] = axes(pose.rotation);
        Self {
            centre: pose.at + x * self.centre.x + z * self.centre.y,
            x: x * self.x.x + z * self.x.y,
            ..*self
        }
    }

    /// With the gap that stays free around everything.
    pub(crate) fn grown(&self) -> Self {
        Self {
            half: self.half + config::GAP_M * 0.9,
            ..*self
        }
    }

    pub(crate) fn local(&self, p: DVec2) -> DVec2 {
        let d = p - self.centre;
        DVec2::new(d.dot(self.x), d.dot(self.z()))
    }

    /// Zero inside.
    pub(crate) fn distance(&self, p: DVec2) -> f64 {
        (self.local(p).abs() - self.half).max(DVec2::ZERO).length()
    }

    /// The floor between two blocks.
    pub(crate) fn gap(&self, other: &Self) -> f64 {
        if self.meets(other) {
            return 0.0;
        }
        // Between two straight-edged shapes a corner is always the nearest.
        let there = self.corners().into_iter().map(|c| other.distance(c));
        let back = other.corners().into_iter().map(|c| self.distance(c));
        there.chain(back).fold(f64::INFINITY, f64::min)
    }

    pub(crate) fn meets(&self, other: &Self) -> bool {
        if self.high <= other.low + EPS || other.high <= self.low + EPS {
            return false;
        }
        let d = other.centre - self.centre;
        [self.x, self.z(), other.x, other.z()].iter().all(|axis| {
            let reach =
                |b: &Self| b.half.x * b.x.dot(*axis).abs() + b.half.y * b.z().dot(*axis).abs();
            d.dot(*axis).abs() < reach(self) + reach(other) - EPS
        })
    }

    /// Does the inside of this block touch a flat convex shape?
    pub(crate) fn meets_shape(&self, shape: &[DVec2]) -> bool {
        let own = self.corners();
        let apart = |axis: DVec2| {
            let span = |points: &[DVec2]| {
                points
                    .iter()
                    .fold((f64::INFINITY, f64::NEG_INFINITY), |(a, b), p| {
                        let d = p.dot(axis);
                        (a.min(d), b.max(d))
                    })
            };
            let (a, b) = (span(&own), span(shape));
            a.1 <= b.0 + EPS || b.1 <= a.0 + EPS
        };
        if apart(self.x) || apart(self.z()) {
            return false;
        }
        (0..shape.len()).all(|i| {
            let edge = shape[(i + 1) % shape.len()] - shape[i];
            edge.length_squared() < 1e-12 || !apart(edge.perp().normalize())
        })
    }

    /// Where a line enters the block, as a share of its length.
    pub(crate) fn entered_by(&self, from: DVec2, to: DVec2) -> Option<f64> {
        let (a, b) = (self.local(from), self.local(to));
        let d = b - a;
        let (mut near, mut far) = (0.0_f64, 1.0_f64);
        for i in 0..2 {
            let half = self.half[i] - EPS;
            if d[i].abs() < 1e-12 {
                if a[i].abs() > half {
                    return None;
                }
                continue;
            }
            let (s, t) = ((-half - a[i]) / d[i], (half - a[i]) / d[i]);
            near = near.max(s.min(t));
            far = far.min(s.max(t));
        }
        (near < far).then_some(near)
    }

    pub(crate) fn is_inside(&self, room: &RoomShape) -> bool {
        room.contains(self.centre)
            && (0..room.corners.len()).all(|wall| {
                let (a, b) = room.wall(wall);
                self.entered_by(a, b).is_none()
            })
    }
}

/// Things people stand at, sit on or open. A way must lead to each of them.
pub(crate) fn needs_way(kind: ItemKind) -> bool {
    use ItemKind as K;
    is_desk(kind)
        || is_table(kind)
        || matches!(
            kind,
            K::Armchair | K::Sofa | K::Bed | K::Wardrobe | K::Bookcase | K::Drawers | K::TvStand
        )
}

pub(crate) fn is_desk(kind: ItemKind) -> bool {
    matches!(kind, ItemKind::Desk | ItemKind::StandingDesk) || is_corner_desk(kind)
}

pub(crate) fn is_table(kind: ItemKind) -> bool {
    matches!(kind, ItemKind::Table | ItemKind::RoundTable)
}

/// Lies or hangs where it is in nobody's way.
pub(crate) fn is_out_of_the_way(item: &Item) -> bool {
    item.kind.lies_flat() || item.kind.is_glued_on()
}

pub(crate) fn hangs(item: &Item) -> bool {
    item.kind.mount() == Mount::Wall
}
