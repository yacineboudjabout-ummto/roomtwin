use geometry::RoomShape;
use glam::DVec2;

use crate::{
    item::{Accuracy, DoorSwing, EPS, Item, rectangle, root_sum_square},
    kind::Mount,
    model::Part,
};

/// Space in front of a door or passage that must stay free. Design assumption.
const DOOR_ZONE_M: f64 = 0.6;

/// Furniture this close to a window's wall stands in front of it. Design
/// assumption.
const WINDOW_ZONE_M: f64 = 0.3;

/// Stands in for "no limit". No room is this large.
const FAR: f64 = 100.0;

/// The size of an item that a report is about.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[allow(missing_docs)]
pub enum Axis {
    Width,
    Depth,
    Height,
}

/// The answer to "will this fit?".
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Verdict {
    /// Fits even if every number is off by its uncertainty.
    Fits,
    /// The difference is smaller than the uncertainty. Nobody can tell yet.
    Tight,
    /// Too big even if every number is off in its favour.
    TooBig,
}

impl Verdict {
    pub(crate) fn of(margin: f64, uncertainty: f64) -> Self {
        if margin > uncertainty {
            Self::Fits
        } else if margin < -uncertainty {
            Self::TooBig
        } else {
            Self::Tight
        }
    }
}

/// What a gap ends at.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Obstacle {
    /// Wall `i`, from corner `i` to the next.
    Wall(usize),
    /// Another item.
    Item(usize),
    /// Nothing was found, which only happens outside the room.
    Nothing,
}

/// Free space on one side of an item.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Gap {
    /// Metres. Negative when the item reaches into the obstacle.
    pub distance: f64,
    /// On the side of the item.
    pub from: DVec2,
    /// On the obstacle.
    pub to: DVec2,
    /// What is there.
    pub obstacle: Obstacle,
}

/// The item is in the same place as something else.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Overlap {
    /// Moving this far, in metres, solves it.
    pub by: f64,
    /// What it runs into.
    pub with: Obstacle,
}

/// Everything there is to say about an item where it stands.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FitReport {
    /// The size that decides.
    pub axis: Axis,
    /// Total free space along that size, minus the item. It does not depend on
    /// where in the space the item stands. Negative when it is too big.
    pub margin: f64,
    /// How far `margin` may be off.
    pub uncertainty: f64,
    /// `margin` compared with `uncertainty`.
    pub verdict: Verdict,
    /// Left, right, back and front, as seen by the item.
    pub gaps: [Gap; 4],
    /// Set when the item has to move, even if there is enough space.
    pub overlap: Option<Overlap>,
    /// An opening that cannot be used because of the item.
    pub blocks_door: Option<usize>,
    /// A window the item stands in front of, and how much it covers in metres.
    pub covers_window: Option<(usize, f64)>,
    /// How far it sticks out past what it stands on.
    pub sticks_out: Option<f64>,
}

/// Checks item `index` against the room and everything in it.
pub fn check_fit(
    room: &RoomShape,
    doors: &[DoorSwing],
    items: &[Item],
    index: usize,
    accuracy: Accuracy,
) -> FitReport {
    let item = &items[index];
    let sweep = Sweep::new(room, items, index);
    let mut worst = (f64::INFINITY, Axis::Width, 0.0, 0.0);
    let mut consider = |axis: Axis, margin: f64, uncertainty: f64| {
        if margin - uncertainty < worst.0 {
            worst = (margin - uncertainty, axis, margin, uncertainty);
        }
    };
    for (axis, sides, size) in [
        (Axis::Width, [0, 1], item.size.width),
        (Axis::Depth, [2, 3], item.size.depth),
    ] {
        let sides = sides.map(|s| sweep.gaps[s]);
        let margin = sides[0].gap.distance + sides[1].gap.distance;
        let mut errors = vec![accuracy.item_m];
        let mut touches_wall = false;
        for side in sides {
            match side.gap.obstacle {
                Obstacle::Wall(_) => {
                    errors.push(accuracy.corner_m);
                    touches_wall = true;
                }
                Obstacle::Item(_) => errors.push(accuracy.item_m),
                Obstacle::Nothing => {}
            }
        }
        if touches_wall {
            errors.push(accuracy.scale * (margin + size).max(0.0));
        }
        consider(axis, margin, root_sum_square(&errors));
    }
    let above = room_above(room, items, index);
    let error = if above.1 {
        accuracy.ceiling_m
    } else {
        accuracy.item_m
    };
    consider(
        Axis::Height,
        above.0,
        root_sum_square(&[error, accuracy.item_m]),
    );

    let (_, axis, margin, uncertainty) = worst;
    FitReport {
        axis,
        margin,
        uncertainty,
        verdict: Verdict::of(margin, uncertainty),
        gaps: sweep.gaps.map(|side| side.gap),
        overlap: sweep.overlap(room, item),
        blocks_door: blocked_door(room, doors, item),
        covers_window: covered_window(room, item),
        sticks_out: sticks_out(items, index),
    }
}

/// Free height above an item, and whether the ceiling is what limits it.
fn room_above(room: &RoomShape, items: &[Item], index: usize) -> (f64, bool) {
    let item = &items[index];
    let ceiling = room.ceiling_height - item.top();
    let own = item.parts();
    let others = items
        .iter()
        .enumerate()
        .filter(|(i, other)| *i != index && !other.stands_on(item) && !ignores(item, other))
        .flat_map(|(_, other)| {
            let own = &own;
            other
                .parts()
                .into_iter()
                .filter(|p| p.solid)
                .flat_map(move |theirs| {
                    own.iter().filter(|p| p.solid).filter_map(move |mine| {
                        let gap = other.position.y + theirs.min.y - (item.position.y + mine.max.y);
                        let above = gap > -EPS && footprints_meet(item, mine, other, &theirs);
                        above.then_some(gap)
                    })
                })
        })
        .fold(f64::INFINITY, f64::min);
    (ceiling.min(others), ceiling <= others)
}

fn ignores(a: &Item, b: &Item) -> bool {
    a.kind.lies_flat() || b.kind.lies_flat()
}

fn footprint(part: &Part) -> [DVec2; 4] {
    rectangle(
        DVec2::new(part.min.x, part.min.z),
        DVec2::new(part.max.x, part.max.z),
    )
}

fn footprints_meet(a: &Item, part_a: &Part, b: &Item, part_b: &Part) -> bool {
    let a = footprint(part_a).map(|p| a.to_floor(p));
    let b = footprint(part_b).map(|p| b.to_floor(p));
    convex_overlap(&a, &b)
}

/// Do two convex shapes share more than an edge?
fn convex_overlap(a: &[DVec2], b: &[DVec2]) -> bool {
    let separated = |a: &[DVec2], b: &[DVec2]| {
        (0..a.len()).any(|i| {
            let edge = a[(i + 1) % a.len()] - a[i];
            let n = edge.perp().normalize_or_zero();
            let range = |shape: &[DVec2]| {
                shape
                    .iter()
                    .map(|p| p.dot(n))
                    .fold((f64::INFINITY, f64::NEG_INFINITY), |(low, high), v| {
                        (low.min(v), high.max(v))
                    })
            };
            let ((a0, a1), (b0, b1)) = (range(a), range(b));
            a1 <= b0 + EPS || b1 <= a0 + EPS
        })
    };
    !separated(a, b) && !separated(b, a)
}

/// One side of an item: the gap for people, and the shift that closes it.
#[derive(Debug, Clone, Copy)]
pub(crate) struct Side {
    pub(crate) gap: Gap,
    /// How far the item can slide this way along its own axis before it
    /// touches. Longer than the gap when the wall is at an angle.
    pub(crate) slide: f64,
}

/// What an item meets when it slides along its own two axes.
pub(crate) struct Sweep {
    /// Left, right, back, front.
    pub(crate) gaps: [Side; 4],
}

/// A limit found while sweeping, before the nearest one is chosen.
#[derive(Debug, Clone, Copy)]
struct Limit {
    /// 0 to 3, like `Sweep::gaps`.
    side: usize,
    slide: f64,
    /// Straight distance per metre of sliding.
    slant: f64,
    /// Where along the side the obstacle is, in the item's axes.
    across: f64,
    /// Position of the item's face along the axis.
    face: f64,
    obstacle: Obstacle,
}

impl Sweep {
    pub(crate) fn new(room: &RoomShape, items: &[Item], index: usize) -> Self {
        let item = &items[index];
        let own: Vec<_> = item.parts().into_iter().filter(|p| p.solid).collect();
        let mut limits = Vec::new();
        for mine in &own {
            wall_limits(room, item, mine, &mut limits);
            for (i, other) in items.iter().enumerate() {
                if i == index || ignores(item, other) {
                    continue;
                }
                for theirs in other.parts().iter().filter(|p| p.solid) {
                    let bottom = other.position.y + theirs.min.y - item.position.y;
                    let top = other.position.y + theirs.max.y - item.position.y;
                    if top > mine.min.y + EPS && bottom < mine.max.y - EPS {
                        let shape = footprint(theirs).map(|p| item.to_local(other.to_floor(p)));
                        item_limits(mine, &shape, i, &mut limits);
                    }
                }
            }
        }
        let gaps = [0, 1, 2, 3].map(|side| {
            limits
                .iter()
                .filter(|l| l.side == side)
                .min_by(|a, b| a.slide.total_cmp(&b.slide))
                .map_or_else(|| nothing(item, side), |l| l.measured(item))
        });
        Self { gaps }
    }

    fn overlap(&self, room: &RoomShape, item: &Item) -> Option<Overlap> {
        if !room.contains(item.centre()) {
            let (wall, distance) = room.nearest_wall(item.centre());
            return Some(Overlap {
                by: distance + item.half().min_element(),
                with: Obstacle::Wall(wall),
            });
        }
        self.gaps
            .iter()
            .filter(|side| side.slide < -EPS)
            .min_by(|a, b| b.slide.total_cmp(&a.slide))
            .map(|side| Overlap {
                by: -side.slide,
                with: side.gap.obstacle,
            })
    }
}

impl Limit {
    fn measured(&self, item: &Item) -> Side {
        let local = |along: f64| {
            if self.side < 2 {
                DVec2::new(along, self.across)
            } else {
                DVec2::new(self.across, along)
            }
        };
        let out = if self.side % 2 == 0 { -1.0 } else { 1.0 };
        Side {
            gap: Gap {
                distance: self.slide * self.slant,
                from: item.to_floor(local(self.face)),
                to: item.to_floor(local(self.face + out * self.slide)),
                obstacle: self.obstacle,
            },
            slide: self.slide,
        }
    }
}

fn nothing(item: &Item, side: usize) -> Side {
    let half = item.half();
    let limit = Limit {
        side,
        slide: FAR,
        slant: 1.0,
        across: 0.0,
        face: [-half.x, half.x, -half.y, half.y][side],
        obstacle: Obstacle::Nothing,
    };
    limit.measured(item)
}

/// Reads a point as (along the axis, across it).
fn along(axis: usize, p: DVec2) -> (f64, f64) {
    if axis == 0 { (p.x, p.y) } else { (p.y, p.x) }
}

fn part_range(part: &Part, axis: usize) -> (f64, f64) {
    if axis == 0 {
        (part.min.x, part.max.x)
    } else {
        (part.min.z, part.max.z)
    }
}

/// The piece of a convex shape or line inside a strip: its range along the
/// axis, and the middle of what is inside across it.
fn clipped(shape: &[DVec2], axis: usize, strip: (f64, f64)) -> Option<(f64, f64, f64)> {
    let (low, high) = (strip.0 + EPS, strip.1 - EPS);
    let mut inside = Vec::new();
    for i in 0..shape.len() {
        let (a, b) = (
            along(axis, shape[i]),
            along(axis, shape[(i + 1) % shape.len()]),
        );
        if (low..=high).contains(&a.1) {
            inside.push(a);
        }
        for edge in [low, high] {
            if (a.1 < edge) != (b.1 < edge) {
                let t = (edge - a.1) / (b.1 - a.1);
                inside.push((a.0 + (b.0 - a.0) * t, edge));
            }
        }
    }
    let range = |values: &dyn Fn(&(f64, f64)) -> f64| {
        inside
            .iter()
            .map(values)
            .fold((f64::INFINITY, f64::NEG_INFINITY), |(low, high), v| {
                (low.min(v), high.max(v))
            })
    };
    let (a, b) = range(&|p| p.0);
    let (c, d) = range(&|p| p.1);
    (!inside.is_empty() && d - c > EPS).then(|| (a, b, f64::midpoint(c, d)))
}

fn wall_limits(room: &RoomShape, item: &Item, part: &Part, limits: &mut Vec<Limit>) {
    let [x, z] = item.axes();
    let count = room.corners.len();
    // Limit found on each axis for each wall, to compare neighbours.
    let mut found: Vec<[Option<Limit>; 2]> = vec![[None; 2]; count];
    for (wall, found) in found.iter_mut().enumerate() {
        let (a, b) = room.wall(wall);
        let line = [item.to_local(a), item.to_local(b)];
        let inwards = room.wall_inwards(wall);
        for (axis, facing) in [inwards.dot(x), inwards.dot(z)].into_iter().enumerate() {
            if facing.abs() < 1e-6 {
                continue;
            }
            let own = part_range(part, axis);
            let Some((low, high, across)) = clipped(&line, axis, part_range(part, 1 - axis)) else {
                continue;
            };
            // A wall that faces left limits movement to the right. One that
            // lies completely behind the part belongs to another room arm.
            let (side, slide, face, behind) = if facing < 0.0 {
                (1, low - own.1, own.1, high <= own.0 + EPS)
            } else {
                (0, own.0 - high, own.0, low >= own.1 - EPS)
            };
            if !behind {
                found[axis] = Some(Limit {
                    side: axis * 2 + side,
                    slide,
                    slant: facing.abs(),
                    across,
                    face,
                    obstacle: Obstacle::Wall(wall),
                });
            }
        }
    }
    // Where two walls stick into the room, getting past one of them is enough.
    for corner in 0..count {
        let before = (corner + count - 1) % count;
        let (a, b) = room.wall(before);
        let (_, c) = room.wall(corner);
        if (b - a).perp_dot(c - b) >= 0.0 {
            continue;
        }
        for axis in 0..2 {
            if let (Some(p), Some(q)) = (found[before][axis], found[corner][1 - axis])
                && p.slide < -EPS
                && q.slide < -EPS
            {
                if p.slide < q.slide {
                    found[before][axis] = None;
                } else {
                    found[corner][1 - axis] = None;
                }
            }
        }
    }
    limits.extend(found.into_iter().flatten().flatten());
}

fn item_limits(part: &Part, shape: &[DVec2; 4], other: usize, limits: &mut Vec<Limit>) {
    let edge = (shape[1] - shape[0]).normalize_or_zero();
    // Straight distance to a turned box, never overstated.
    let slant = edge.x.abs().max(edge.y.abs());
    let mut overlapping: Option<Limit> = None;
    for axis in 0..2 {
        let own = part_range(part, axis);
        let Some((low, high, across)) = clipped(shape, axis, part_range(part, 1 - axis)) else {
            continue;
        };
        let limit = |side: usize, slide: f64, face: f64| Limit {
            side: axis * 2 + side,
            slide,
            slant,
            across,
            face,
            obstacle: Obstacle::Item(other),
        };
        let left = limit(0, own.0 - high, own.0);
        let right = limit(1, low - own.1, own.1);
        if left.slide > -EPS {
            limits.push(left);
        } else if right.slide > -EPS {
            limits.push(right);
        } else {
            // In each other on this axis. The shortest way out counts.
            for way_out in [left, right] {
                if overlapping.is_none_or(|o| way_out.slide > o.slide) {
                    overlapping = Some(way_out);
                }
            }
        }
    }
    limits.extend(overlapping);
}

fn blocked_door(room: &RoomShape, doors: &[DoorSwing], item: &Item) -> Option<usize> {
    if item.kind.lies_flat() {
        return None;
    }
    let footprint = item.corners();
    room.openings.iter().enumerate().position(|(index, o)| {
        if o.sill > EPS || item.position.y >= o.height - EPS {
            return false;
        }
        let (start, end) = room.wall(o.wall);
        let along = (end - start).normalize_or_zero();
        let inwards = room.wall_inwards(o.wall);
        let (a, b) = (
            start + along * o.offset,
            start + along * (o.offset + o.width),
        );
        let front = [a, b, b + inwards * DOOR_ZONE_M, a + inwards * DOOR_ZONE_M];
        if convex_overlap(&footprint, &front) {
            return true;
        }
        doors
            .iter()
            .filter(|d| d.opening == index && d.inward)
            .any(|d| {
                let (hinge, latch) = if d.hinge_at_start { (a, b) } else { (b, a) };
                let closed = latch - hinge;
                let open = inwards * o.width;
                // A quarter circle, drawn with short straight pieces.
                let mut swept = vec![hinge];
                swept.extend((0..=12).map(|i| {
                    let (s, c) = (f64::from(i) / 12.0 * std::f64::consts::FRAC_PI_2).sin_cos();
                    hinge + closed * c + open * s
                }));
                convex_overlap(&footprint, &swept)
            })
    })
}

fn covered_window(room: &RoomShape, item: &Item) -> Option<(usize, f64)> {
    let footprint = item.corners();
    room.openings.iter().enumerate().find_map(|(index, o)| {
        if o.sill <= EPS {
            return None;
        }
        let covered = item.top().min(o.sill + o.height) - item.position.y.max(o.sill);
        let (start, end) = room.wall(o.wall);
        let along = (end - start).normalize_or_zero();
        let (a, b) = (
            start + along * o.offset,
            start + along * (o.offset + o.width),
        );
        let deep = room.wall_inwards(o.wall) * WINDOW_ZONE_M;
        let in_front = convex_overlap(&footprint, &[a, b, b + deep, a + deep]);
        (covered > EPS && in_front).then_some((index, covered))
    })
}

/// How far an item reaches past the surface it stands on.
fn sticks_out(items: &[Item], index: usize) -> Option<f64> {
    let item = &items[index];
    if item.kind.mount() != Mount::Surface {
        return None;
    }
    let below = items
        .iter()
        .enumerate()
        .find(|(i, other)| *i != index && item.stands_on(other))?
        .1;
    let tops: Vec<_> = below.parts().into_iter().filter(|p| p.supports).collect();
    let past = item
        .corners()
        .iter()
        .map(|&corner| {
            let p = below.to_local(corner);
            tops.iter()
                .map(|t| {
                    let x = (t.min.x - p.x).max(p.x - t.max.x).max(0.0);
                    let z = (t.min.z - p.y).max(p.y - t.max.z).max(0.0);
                    x.hypot(z)
                })
                .fold(f64::INFINITY, f64::min)
        })
        .fold(0.0, f64::max);
    (past > 0.005).then_some(past)
}
