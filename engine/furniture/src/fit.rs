use geometry::{GUESSED_M, RoomShape, TYPED_M};
use glam::DVec2;

use crate::{
    item::{Accuracy, DoorSwing, EPS, Item, rectangle, root_sum_square},
    kind::Mount,
    model::Part,
};

/// Walls this close to square are square: 1 mm per metre.
const SQUARE: f64 = 0.001;

/// Space in front of a door or passage that must stay free. Design assumption.
const DOOR_ZONE_M: f64 = 0.6;

/// Furniture this close to a window's wall stands in front of it. Design
/// assumption.
const WINDOW_ZONE_M: f64 = 0.3;

/// With more than this above an item, people only care about the floor. Design
/// assumption.
const HEIGHT_MATTERS_M: f64 = 0.5;

/// An overlap up to this deep looks like an attempt to use that space, so the
/// answer is about that space. Anything deeper was dropped on top. Design
/// assumption.
const SHALLOW_M: f64 = 0.3;

/// Reaching this far into something overhead looks like an attempt to stand
/// under it. Design assumption.
const ALMOST_UNDER_M: f64 = 0.15;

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
    /// When the answer is [`Verdict::Tight`]: the wall whose exact length would
    /// give a clearer one.
    pub settled_by: Option<usize>,
}

/// Checks item `index` against the room and everything in it.
pub fn check_fit(
    room: &RoomShape,
    doors: &[DoorSwing],
    items: &[Item],
    index: usize,
    accuracy: Accuracy<'_>,
) -> FitReport {
    let item = &items[index];
    let sweep = Sweep::new(room, items, index);
    let mut worst = (f64::INFINITY, Axis::Width, 0.0, 0.0, None);
    let mut consider = |axis: Axis, margin: f64, uncertainty: f64, spanning: Option<usize>| {
        if margin - uncertainty < worst.0 {
            worst = (margin - uncertainty, axis, margin, uncertainty, spanning);
        }
    };
    for (axis, sides, size) in [
        (Axis::Width, [0, 1], item.size.width),
        (Axis::Depth, [2, 3], item.size.depth),
    ] {
        let sides = sides.map(|s| sweep.gaps[s]);
        let margin = sides[0].gap.distance + sides[1].gap.distance;
        let along = item.axes()[usize::from(axis == Axis::Depth)];
        let spanning = spanning_walls(room, along, sides.map(|side| side.gap.obstacle));
        let typed = root_sum_square(&[TYPED_M, accuracy.item_m]);
        if spanning.iter().any(|w| accuracy.typed_walls.contains(w)) {
            consider(axis, margin, typed, None);
            continue;
        }
        let mut errors = vec![accuracy.item_m];
        let mut touches_wall = false;
        for side in sides {
            match side.gap.obstacle {
                Obstacle::Wall(wall) => {
                    errors.push(accuracy.corner_m);
                    if accuracy.guessed_walls.contains(&wall) {
                        errors.push(GUESSED_M);
                    }
                    touches_wall = true;
                }
                Obstacle::Item(_) => errors.push(accuracy.item_m),
                Obstacle::Nothing => {}
            }
        }
        if touches_wall {
            errors.push(accuracy.scale * (margin + size).max(0.0));
        }
        let uncertainty = root_sum_square(&errors);
        // Pointless when the room is already known as well as a tape can tell.
        let nearest = spanning
            .into_iter()
            .filter(|_| typed < uncertainty - EPS)
            .min_by(|a, b| {
                let from_item = |w: &usize| distance_to_wall(room, *w, item.centre());
                from_item(a).total_cmp(&from_item(b))
            });
        consider(axis, margin, uncertainty, nearest);
    }
    let mut above = room_above(room, items, index);
    if let Some(headroom) = sweep.too_tall_by.map(|by| -by)
        && headroom < above.0
    {
        above = (headroom, false);
    }
    let error = if above.1 {
        accuracy.ceiling_m
    } else {
        accuracy.item_m
    };
    let doubt = root_sum_square(&[error, accuracy.item_m]);
    if above.0 - doubt < HEIGHT_MATTERS_M {
        consider(Axis::Height, above.0, doubt, None);
    }

    let (_, axis, margin, uncertainty, spanning) = worst;
    let verdict = Verdict::of(margin, uncertainty);
    FitReport {
        axis,
        margin,
        uncertainty,
        verdict,
        gaps: sweep.gaps.map(|side| side.gap),
        overlap: sweep.overlap(room, item),
        blocks_door: blocked_door(room, doors, item),
        covers_window: covered_window(room, item),
        sticks_out: sticks_out(items, index),
        settled_by: spanning.filter(|_| verdict == Verdict::Tight),
    }
}

/// Walls that run straight from one of two obstacles to the other, square to
/// both and along `along`. The length of such a wall is exactly the space
/// between the obstacles.
fn spanning_walls(room: &RoomShape, along: DVec2, ends: [Obstacle; 2]) -> Vec<usize> {
    let [Obstacle::Wall(a), Obstacle::Wall(b)] = ends else {
        return Vec::new();
    };
    let count = room.corners.len();
    let direction = |w: usize| {
        let (from, to) = room.wall(w);
        (to - from).normalize_or_zero()
    };
    (0..count)
        .filter(|&w| {
            let (before, after) = ((w + count - 1) % count, (w + 1) % count);
            let joins = (before, after) == (a, b) || (before, after) == (b, a);
            joins
                && direction(w).perp_dot(along).abs() < SQUARE
                && direction(a).dot(along).abs() < SQUARE
                && direction(b).dot(along).abs() < SQUARE
        })
        .collect()
}

fn distance_to_wall(room: &RoomShape, wall: usize, from: DVec2) -> f64 {
    let (start, end) = room.wall(wall);
    (end - start)
        .normalize_or_zero()
        .perp_dot(from - start)
        .abs()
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
        .flat_map(|(_, other)| other.parts().into_iter().map(move |part| (other, part)))
        .filter(|(_, part)| part.solid)
        .filter_map(|(other, theirs)| {
            let gap = other.position.y + theirs.min.y - item.top();
            let overhead = gap > -EPS
                && own
                    .iter()
                    .any(|mine| mine.solid && footprints_meet(item, mine, other, &theirs));
            overhead.then_some(gap)
        })
        .fold(f64::INFINITY, f64::min);
    (ceiling.min(others), ceiling <= others)
}

fn ignores(a: &Item, b: &Item) -> bool {
    [a, b]
        .iter()
        .any(|item| item.kind.lies_flat() || item.kind.is_glued_on())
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
    /// Set when it would fit under something if it were this much lower.
    pub(crate) too_tall_by: Option<f64>,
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
        let mut limits = wall_limits(room, item, &own);
        let mut inside = Vec::new();
        let mut too_tall_by: Option<f64> = None;
        for (i, other) in items.iter().enumerate() {
            if i == index || ignores(item, other) {
                continue;
            }
            let meeting = Meeting::new(item, &own, other, Obstacle::Item(i));
            if let Some(by) = meeting.almost_under(item) {
                too_tall_by = Some(too_tall_by.map_or(by, |known| known.max(by)));
            } else if meeting.is_overlap() {
                inside.push(meeting);
            } else {
                limits.extend(meeting.limits());
            }
        }
        // Where the clear obstacles leave room decides which way out counts.
        let free = [0, 1, 2, 3].map(|side| nearest(&limits, side).map_or(FAR, |l| l.slide));
        limits.extend(inside.iter().map(|meeting| meeting.way_out(item, free)));
        let gaps = [0, 1, 2, 3].map(|side| {
            nearest(&limits, side).map_or_else(|| nothing(item, side), |l| l.measured(item))
        });
        Self { gaps, too_tall_by }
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
            .min_by(|a, b| a.slide.total_cmp(&b.slide))
            .map(|side| Overlap {
                by: -side.slide,
                with: side.gap.obstacle,
            })
    }
}

fn nearest(limits: &[Limit], side: usize) -> Option<&Limit> {
    limits
        .iter()
        .filter(|l| l.side == side)
        .min_by(|a, b| a.slide.total_cmp(&b.slide))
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

/// Limits from the walls. Each wall counts once, for the part it stops first.
fn wall_limits(room: &RoomShape, item: &Item, own: &[Part]) -> Vec<Limit> {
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
            found[axis] = own
                .iter()
                .filter_map(|part| wall_limit(item, &line, axis, facing, part, wall))
                .min_by(|a, b| a.slide.total_cmp(&b.slide));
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
    found.into_iter().flatten().flatten().collect()
}

fn wall_limit(
    item: &Item,
    line: &[DVec2; 2],
    axis: usize,
    facing: f64,
    part: &Part,
    wall: usize,
) -> Option<Limit> {
    let own = part_range(part, axis);
    let (low, high, across) = clipped(line, axis, part_range(part, 1 - axis))?;
    // A wall that faces left limits movement to the right. One that lies
    // completely behind the item belongs to another arm of the room.
    let half = item.half()[axis];
    let (side, slide, face, behind) = if facing < 0.0 {
        (1, low - own.1, own.1, high <= -half + EPS)
    } else {
        (0, own.0 - high, own.0, low >= half - EPS)
    };
    (!behind).then_some(Limit {
        side: axis * 2 + side,
        slide,
        slant: facing.abs(),
        across,
        face,
        obstacle: Obstacle::Wall(wall),
    })
}

/// Everything between an item and one other item, in the first one's axes.
struct Meeting {
    obstacle: Obstacle,
    /// Straight distance per metre of sliding, never overstated.
    slant: f64,
    /// Pairs of parts at the same height that face each other, per axis.
    pairs: [Vec<Pair>; 2],
}

/// Two parts in the same strip along an axis.
#[derive(Debug, Clone, Copy)]
struct Pair {
    own: (f64, f64),
    theirs: (f64, f64),
    across: f64,
    /// From the top of the whole item up to the bottom of their part.
    headroom: f64,
}

impl Pair {
    fn overlaps_after(&self, shift: f64) -> bool {
        self.own.0 + shift < self.theirs.1 - EPS && self.own.1 + shift > self.theirs.0 + EPS
    }
}

impl Meeting {
    fn new(item: &Item, own: &[Part], other: &Item, obstacle: Obstacle) -> Self {
        let mut pairs = [Vec::new(), Vec::new()];
        for theirs in other.parts().iter().filter(|p| p.solid) {
            let bottom = other.position.y + theirs.min.y - item.position.y;
            let top = other.position.y + theirs.max.y - item.position.y;
            let shape = footprint(theirs).map(|p| item.to_local(other.to_floor(p)));
            for mine in own {
                if top <= mine.min.y + EPS || bottom >= mine.max.y - EPS {
                    continue;
                }
                for (axis, pairs) in pairs.iter_mut().enumerate() {
                    let strip = part_range(mine, 1 - axis);
                    if let Some((low, high, across)) = clipped(&shape, axis, strip) {
                        pairs.push(Pair {
                            own: part_range(mine, axis),
                            theirs: (low, high),
                            across,
                            headroom: bottom - item.size.height,
                        });
                    }
                }
            }
        }
        let turn = (item.rotation - other.rotation).sin_cos();
        Self {
            obstacle,
            slant: turn.0.abs().max(turn.1.abs()),
            pairs,
        }
    }

    /// Two convex parts overlap exactly when their ranges do within a strip.
    fn is_overlap(&self) -> bool {
        self.pairs[0].iter().any(|p| p.overlaps_after(0.0))
    }

    /// How much lower the item would have to be to stand under the other one,
    /// if that is all that is in the way.
    fn almost_under(&self, item: &Item) -> Option<f64> {
        // Beside it with only an edge in the way, it should move instead.
        let is_under = self.pairs.iter().all(|pairs| {
            pairs
                .iter()
                .any(|p| p.theirs.0 < 0.0 && p.theirs.1 > 0.0 && p.overlaps_after(0.0))
        });
        if !is_under {
            return None;
        }
        let reach = ALMOST_UNDER_M.min(item.size.height / 2.0);
        let mut deepest: Option<f64> = None;
        for pair in self.pairs[0].iter().filter(|p| p.overlaps_after(0.0)) {
            if -pair.headroom > reach {
                return None;
            }
            deepest = Some(deepest.map_or(-pair.headroom, |d| d.max(-pair.headroom)));
        }
        deepest
    }

    /// Limits from an item that is somewhere beside this one.
    fn limits(&self) -> Vec<Limit> {
        let mut limits = Vec::new();
        for (axis, pairs) in self.pairs.iter().enumerate() {
            for pair in pairs {
                let (side, slide, face) = if pair.theirs.1 <= pair.own.0 + EPS {
                    (0, pair.own.0 - pair.theirs.1, pair.own.0)
                } else {
                    (1, pair.theirs.0 - pair.own.1, pair.own.1)
                };
                limits.push(Limit {
                    side: axis * 2 + side,
                    slide,
                    slant: self.slant,
                    across: pair.across,
                    face,
                    obstacle: self.obstacle,
                });
            }
        }
        limits
    }

    /// How far the whole item has to slide in one direction to be clear, and
    /// the last pair that was in the way.
    fn exit(&self, axis: usize, forwards: bool) -> Option<(f64, Pair)> {
        let mut shift = 0.0;
        let mut last = None;
        // Getting clear of one part can run into the next.
        while let Some((next, pair)) = self.pairs[axis]
            .iter()
            .filter(|p| p.overlaps_after(shift))
            .map(|p| {
                let clear = if forwards {
                    p.theirs.1 - p.own.0
                } else {
                    p.theirs.0 - p.own.1
                };
                (clear, *p)
            })
            .max_by(|a, b| a.0.abs().total_cmp(&b.0.abs()))
        {
            shift = next;
            last = Some(pair);
        }
        last.map(|pair| (shift.abs(), pair))
    }

    /// The way out of an overlap that says most about the space. `free` is how
    /// far the item could slide each way if this one were not there.
    fn way_out(&self, item: &Item, free: [f64; 4]) -> Limit {
        let half = item.half();
        // Leaving forwards along an axis means this item limits the low side.
        let mut ways: Vec<_> = (0..4)
            .filter_map(|side| {
                let (axis, forwards) = (side / 2, side % 2 == 0);
                let (distance, pair) = self.exit(axis, forwards)?;
                let limit = Limit {
                    side,
                    slide: -distance,
                    slant: 1.0,
                    across: pair.across,
                    face: if forwards { pair.own.0 } else { pair.own.1 },
                    obstacle: self.obstacle,
                };
                let opposite = side ^ 1;
                Some((limit, free[opposite] - distance >= -EPS))
            })
            .collect();
        ways.sort_by(|a, b| b.0.slide.total_cmp(&a.0.slide));
        let (shortest, leads_somewhere) = ways[0];
        let shallow = SHALLOW_M.min(half[shortest.side / 2]);
        if leads_somewhere || -shortest.slide <= shallow {
            return shortest;
        }
        ways.iter()
            .find(|(_, leads_somewhere)| *leads_somewhere)
            .map_or(shortest, |(limit, _)| *limit)
    }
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
