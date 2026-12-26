use std::f64::consts::FRAC_PI_2;

use geometry::RoomShape;
use glam::{DVec2, DVec3};

use crate::{
    fit::{Obstacle, Sweep, Verdict, check_fit},
    item::{Accuracy, DoorSwing, EPS, Item},
    kind::Mount,
    model::Size,
};

/// Only used where uncertainty plays no part.
const NO_ERROR: Accuracy<'static> = Accuracy {
    corner_m: 0.0,
    scale: 0.0,
    ceiling_m: 0.0,
    item_m: 0.0,
    typed_walls: &[],
    guessed_walls: &[],
};

/// Furniture further apart than this does not line up with each other.
const ALIGN_WITHIN_M: f64 = 2.0;

/// The result of a drag.
#[derive(Debug, Clone, PartialEq)]
pub struct Placed {
    /// All items, in the same order. Things on a moved desk moved along.
    pub items: Vec<Item>,
    /// It clicked onto a wall, a corner or other furniture.
    pub snapped: bool,
}

/// The result of adding an item.
#[derive(Debug, Clone, PartialEq)]
pub struct Added {
    /// All items. The new one is last.
    pub items: Vec<Item>,
    /// False when no free place was found. The item is in the middle then.
    pub found: bool,
}

/// Moves an item to a point on the floor. Within `tolerance` metres it clicks
/// onto walls and furniture. A deeper overlap is kept, so the user can see
/// whether the item would fit there.
pub fn place_item(
    room: &RoomShape,
    items: &[Item],
    index: usize,
    to: DVec2,
    tolerance: f64,
) -> Placed {
    let before = items[index];
    if before.locked {
        return Placed {
            items: items.to_vec(),
            snapped: false,
        };
    }
    let mut next = items.to_vec();
    let riders = riders(items, index);
    let mut snapped = false;
    if before.kind.mount() == Mount::Wall {
        next[index] = on_wall(room, before, to);
        snapped = true;
    } else {
        set_centre(&mut next[index], to);
    }
    rest(&mut next, index, &riders);
    snapped |= slide_clear(room, &mut next, index, &riders, tolerance, tolerance);
    if !snapped {
        snapped = line_up(&mut next, index, &riders, tolerance);
    }
    rest(&mut next, index, &riders);
    carry(&mut next, items, index, &riders);
    Placed {
        items: next,
        snapped,
    }
}

/// Turns an item by quarter turns, counter-clockwise from above. The result
/// is in line with the nearest wall.
pub fn turn_item(room: &RoomShape, items: &[Item], index: usize, turns: i32) -> Vec<Item> {
    let before = items[index];
    if before.locked {
        return items.to_vec();
    }
    let (a, b) = room.wall(room.nearest_wall(before.centre()).0);
    let wall = -(b - a).to_angle();
    let quarters = ((before.rotation - wall) / FRAC_PI_2).round() + f64::from(turns);
    let mut next = items.to_vec();
    next[index].rotation = tidy(wall + quarters * FRAC_PI_2);
    let riders = riders(items, index);
    // A turned item may reach into a wall it was standing against.
    let reach = (before.size.width - before.size.depth).abs() / 2.0 + 0.02;
    slide_clear(room, &mut next, index, &riders, reach, 0.0);
    carry(&mut next, items, index, &riders);
    next
}

/// Changes the size of an item. Sides that touch something keep touching it.
pub fn resize_item(room: &RoomShape, items: &[Item], index: usize, size: Size) -> Vec<Item> {
    let before = items[index];
    let sides = Sweep::new(room, items, index).gaps;
    let shift = |low: usize, grow: f64| {
        let touches = |side: usize| sides[side].slide.abs() < 1e-3;
        match (touches(low), touches(low + 1)) {
            (true, false) => grow / 2.0,
            (false, true) => -grow / 2.0,
            _ => 0.0,
        }
    };
    let local = DVec2::new(
        shift(0, size.width - before.size.width),
        shift(2, size.depth - before.size.depth),
    );
    let riders = riders(items, index);
    let mut next = items.to_vec();
    next[index].size = size;
    set_centre(&mut next[index], before.to_floor(local));
    for &rider in &riders {
        rest(&mut next, rider, &[]);
    }
    next
}

/// Removes an item. What stood on it goes to whatever is below.
pub fn remove_item(items: &[Item], index: usize) -> Vec<Item> {
    let riders = riders(items, index);
    let mut next = items.to_vec();
    next.remove(index);
    for rider in riders {
        rest(
            &mut next,
            if rider > index { rider - 1 } else { rider },
            &[],
        );
    }
    next
}

/// Adds an item in the first good place: against a wall, clear of doors and
/// windows. Things for a desk go on one if there is one.
pub fn add_item(room: &RoomShape, doors: &[DoorSwing], items: &[Item], item: Item) -> Added {
    let index = items.len();
    let with = |candidate: Item| {
        let mut all = items.to_vec();
        all.push(candidate);
        all
    };
    let mut second_best = None;
    for candidate in candidates(room, items, item) {
        let mut all = with(candidate);
        rest(&mut all, index, &[]);
        let report = check_fit(room, doors, &all, index, NO_ERROR);
        if report.overlap.is_some()
            || report.blocks_door.is_some()
            || report.verdict == Verdict::TooBig
        {
            continue;
        }
        if report.covers_window.is_none() && report.sticks_out.is_none() {
            return Added {
                items: all,
                found: true,
            };
        }
        second_best.get_or_insert(all);
    }
    if let Some(items) = second_best {
        return Added { items, found: true };
    }
    let mut middle = item;
    set_centre(&mut middle, middle_of(room));
    Added {
        items: with(middle),
        found: false,
    }
}

/// Places worth trying for a new item, best first.
fn candidates(room: &RoomShape, items: &[Item], item: Item) -> Vec<Item> {
    let mut found = Vec::new();
    if item.kind.lies_flat() {
        let mut middle = item;
        set_centre(&mut middle, middle_of(room));
        found.push(middle);
    }
    if item.kind.mount() == Mount::Surface {
        for desk in items {
            for top in desk.parts().iter().filter(|p| p.supports) {
                let (low, high) = (top.min.x, top.max.x);
                let steps = 10;
                // From the middle outwards, near the back edge first.
                for deep in [0.0, 0.5, 1.0] {
                    for i in 0..=steps {
                        let side = if i % 2 == 0 { 1.0 } else { -1.0 };
                        let across = side * f64::from((i + 1) / 2) / f64::from(steps);
                        let half = item.size.depth / 2.0;
                        let from = top.min.z + half + 0.02;
                        let to = (top.max.z - half).max(from);
                        let local = DVec2::new(
                            f64::midpoint(low, high) + across * (high - low),
                            from + (to - from) * deep,
                        );
                        let mut candidate = item;
                        candidate.rotation = desk.rotation;
                        set_centre(&mut candidate, desk.to_floor(local));
                        found.push(candidate);
                    }
                }
            }
        }
    }
    let mut walls: Vec<_> = (0..room.corners.len()).collect();
    walls.sort_by(|a, b| room.wall_length(*b).total_cmp(&room.wall_length(*a)));
    for wall in walls {
        let (start, end) = room.wall(wall);
        let along = (end - start).normalize_or_zero();
        let inwards = room.wall_inwards(wall);
        let space = room.wall_length(wall) - item.size.width;
        if space < -EPS {
            continue;
        }
        let steps = (space / 0.1).floor() as u32;
        for i in 0..=steps + 1 {
            let u = (f64::from(i) * 0.1).min(space.max(0.0)) + item.size.width / 2.0;
            let mut candidate = item;
            candidate.rotation = tidy(inwards.x.atan2(inwards.y));
            set_centre(
                &mut candidate,
                start + along * u + inwards * item.size.depth / 2.0,
            );
            found.push(candidate);
        }
    }
    if item.kind.mount() != Mount::Wall {
        found.extend(open_floor(room, item));
    }
    found
}

/// A grid over the whole floor, both ways round.
fn open_floor(room: &RoomShape, item: Item) -> Vec<Item> {
    let low = room.corners.iter().copied().reduce(DVec2::min);
    let high = room.corners.iter().copied().reduce(DVec2::max);
    let (Some(low), Some(high)) = (low, high) else {
        return Vec::new();
    };
    let count = |length: f64| (length / 0.1).ceil() as u32;
    let mut found = Vec::new();
    for rotation in [0.0, FRAC_PI_2] {
        for i in 0..=count(high.x - low.x) {
            for j in 0..=count(high.y - low.y) {
                let p = low + DVec2::new(f64::from(i), f64::from(j)) * 0.1;
                if room.contains(p) {
                    let mut candidate = item;
                    candidate.rotation = rotation;
                    set_centre(&mut candidate, p);
                    found.push(candidate);
                }
            }
        }
    }
    found
}

/// A point inside the room, near its middle.
fn middle_of(room: &RoomShape) -> DVec2 {
    let mean = room.corners.iter().sum::<DVec2>() / room.corners.len() as f64;
    if room.contains(mean) {
        return mean;
    }
    let first = (room.corners[0] + room.corners[1]) / 2.0;
    first + room.wall_inwards(0) * 0.5
}

fn set_centre(item: &mut Item, to: DVec2) {
    item.position = DVec3::new(to.x, item.position.y, to.y);
}

/// Keeps angles between -180 and 180 degrees, and exact at quarter turns.
fn tidy(angle: f64) -> f64 {
    let full = std::f64::consts::TAU;
    let wrapped = angle - (angle / full).round() * full;
    let quarters = (wrapped / FRAC_PI_2).round();
    if (wrapped - quarters * FRAC_PI_2).abs() < 1e-9 {
        quarters * FRAC_PI_2
    } else {
        wrapped
    }
}

/// Indices of the things that stand on an item.
fn riders(items: &[Item], index: usize) -> Vec<usize> {
    (0..items.len())
        .filter(|&i| i != index && items[i].stands_on(&items[index]))
        .collect()
}

/// Puts a desk thing at the height of whatever is below it.
fn rest(items: &mut [Item], index: usize, ignored: &[usize]) {
    let item = items[index];
    if item.kind.mount() != Mount::Surface {
        return;
    }
    items[index].position.y = items
        .iter()
        .enumerate()
        .filter(|(i, other)| {
            *i != index && !ignored.contains(i) && other.kind.mount() != Mount::Surface
        })
        .filter_map(|(_, other)| other.surface_under(item.centre()))
        .fold(0.0, f64::max);
}

/// Moves and turns the riders the way their item went.
fn carry(next: &mut [Item], before: &[Item], index: usize, riders: &[usize]) {
    for &rider in riders {
        let local = before[index].to_local(before[rider].centre());
        let to = next[index].to_floor(local);
        set_centre(&mut next[rider], to);
        next[rider].rotation =
            tidy(before[rider].rotation + next[index].rotation - before[index].rotation);
        next[rider].position.y =
            before[rider].position.y + next[index].position.y - before[index].position.y;
    }
}

/// Slides an item out of overlaps up to `push` metres deep, and closes gaps up
/// to `pull` metres. Returns whether it touches something because of that.
fn slide_clear(
    room: &RoomShape,
    items: &mut [Item],
    index: usize,
    riders: &[usize],
    push: f64,
    pull: f64,
) -> bool {
    let mut moved = false;
    let whole_centimetres = !near_anything(room, items, index, riders, push, pull);
    if whole_centimetres {
        let p = items[index].centre() * 100.0;
        set_centre(&mut items[index], p.round() / 100.0);
        return false;
    }
    for axis in 0..2 {
        let sides = sweep_without(room, items, index, riders).gaps;
        let (low, high) = (sides[axis * 2], sides[axis * 2 + 1]);
        let wanted = |slide: f64| {
            if slide < 0.0 {
                -slide <= push
            } else {
                slide <= pull
            }
        };
        let shift = [-low.slide, high.slide]
            .into_iter()
            .zip([low, high])
            .filter(|(_, side)| side.gap.obstacle != Obstacle::Nothing && wanted(side.slide))
            .map(|(shift, _)| shift)
            .min_by(|a, b| a.abs().total_cmp(&b.abs()));
        let item = items[index];
        let along = item.axes()[axis];
        if let Some(shift) = shift {
            set_centre(&mut items[index], item.centre() + along * shift);
            moved = true;
        } else if along.x.abs() < 1e-9 || along.y.abs() < 1e-9 {
            // The free direction still lands on whole centimetres.
            let c = item.centre();
            let round = |v: f64| (v * 100.0).round() / 100.0;
            let to = if along.x.abs() > 0.5 {
                DVec2::new(round(c.x), c.y)
            } else {
                DVec2::new(c.x, round(c.y))
            };
            set_centre(&mut items[index], to);
        }
    }
    moved
}

fn near_anything(
    room: &RoomShape,
    items: &[Item],
    index: usize,
    riders: &[usize],
    push: f64,
    pull: f64,
) -> bool {
    sweep_without(room, items, index, riders)
        .gaps
        .iter()
        .any(|s| (-push..=pull).contains(&s.slide))
}

/// Looks around as if the riders were not there, since they come along.
fn sweep_without(room: &RoomShape, items: &[Item], index: usize, riders: &[usize]) -> Sweep {
    let mut others = vec![items[index]];
    others.extend(
        items
            .iter()
            .enumerate()
            .filter(|(i, _)| *i != index && !riders.contains(i))
            .map(|(_, item)| *item),
    );
    Sweep::new(room, &others, 0)
}

/// Lines up edges or middles with nearby furniture that is turned the same way.
fn line_up(items: &mut [Item], index: usize, riders: &[usize], tolerance: f64) -> bool {
    let mut lined_up = false;
    for axis in 0..2 {
        let item = items[index];
        let along = item.axes()[axis];
        let reach = item.half()[axis];
        let shift = items
            .iter()
            .enumerate()
            .filter(|(i, other)| {
                *i != index
                    && !riders.contains(i)
                    && other.centre().distance(item.centre()) < ALIGN_WITHIN_M
            })
            .filter_map(|(_, other)| {
                let [x, z] = other.axes();
                let theirs = if x.dot(along).abs() > 1.0 - 1e-9 {
                    other.half().x
                } else if z.dot(along).abs() > 1.0 - 1e-9 {
                    other.half().y
                } else {
                    return None;
                };
                let apart = (other.centre() - item.centre()).dot(along);
                [apart, apart + theirs - reach, apart - theirs + reach]
                    .into_iter()
                    .min_by(|a, b| a.abs().total_cmp(&b.abs()))
            })
            .min_by(|a, b| a.abs().total_cmp(&b.abs()))
            .filter(|shift| shift.abs() <= tolerance);
        if let Some(shift) = shift {
            set_centre(&mut items[index], item.centre() + along * shift);
            lined_up = true;
        }
    }
    lined_up
}

/// Hangs an item on the wall nearest to a point, facing the room.
fn on_wall(room: &RoomShape, item: Item, to: DVec2) -> Item {
    let (wall, _) = room.nearest_wall(to);
    let (start, end) = room.wall(wall);
    let along = (end - start).normalize_or_zero();
    let inwards = room.wall_inwards(wall);
    let half = item.size.width / 2.0;
    let length = room.wall_length(wall);
    let u = ((to - start).dot(along) * 100.0).round() / 100.0;
    let u = if length > 2.0 * half {
        u.clamp(half, length - half)
    } else {
        length / 2.0
    };
    let mut hung = item;
    hung.rotation = tidy(inwards.x.atan2(inwards.y));
    set_centre(
        &mut hung,
        start + along * u + inwards * item.size.depth / 2.0,
    );
    hung
}
