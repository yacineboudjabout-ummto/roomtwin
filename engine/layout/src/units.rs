use std::f64::consts::PI;

use furniture::{Item, ItemKind, Mount, screen_of};
use glam::{DVec2, DVec3};

use crate::{
    config,
    shapes::{axes, blocks, floor_point, hangs, is_desk, is_out_of_the_way, is_table, tops},
};

/// One item of a unit, seen from its main item.
#[derive(Debug, Clone, Copy)]
struct Member {
    item: usize,
    offset: DVec2,
    height: f64,
    turn: f64,
}

/// Things that belong together and move as one.
#[derive(Debug, Clone)]
pub(crate) struct Unit {
    /// The desk, table, bed and so on.
    pub(crate) main: usize,
    members: Vec<Member>,
    /// Contains something locked.
    pub(crate) is_fixed: bool,
    /// Hangs on a wall.
    pub(crate) hangs: bool,
}

/// Where the main item of a unit stands.
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct Pose {
    pub(crate) at: DVec2,
    pub(crate) rotation: f64,
}

impl Unit {
    /// Puts all items of the unit in their places.
    pub(crate) fn put(&self, pose: Pose, items: &mut [Item]) {
        if self.is_fixed {
            return;
        }
        let [x, z] = axes(pose.rotation);
        for m in &self.members {
            let at = pose.at + x * m.offset.x + z * m.offset.y;
            let item = &mut items[m.item];
            item.position = DVec3::new(at.x, m.height, at.y);
            item.rotation = tidy(pose.rotation + m.turn);
        }
    }

    pub(crate) fn items(&self) -> impl Iterator<Item = usize> {
        self.members.iter().map(|m| m.item)
    }
}

/// Keeps angles between -180 and 180 degrees, and exact at quarter turns.
pub(crate) fn tidy(angle: f64) -> f64 {
    let quarter = PI / 2.0;
    let wrapped = angle - (angle / (2.0 * PI)).round() * 2.0 * PI;
    let quarters = (wrapped / quarter).round();
    if (wrapped - quarters * quarter).abs() < 1e-9 {
        quarters * quarter
    } else {
        wrapped
    }
}

/// Which items belong to which main item. Every item is in exactly one group,
/// with the main item first.
pub(crate) fn groups(items: &[Item]) -> Vec<Vec<usize>> {
    let mut host: Vec<Option<usize>> = vec![None; items.len()];
    let nearest = |i: usize, wanted: &dyn Fn(usize) -> bool| {
        (0..items.len())
            .filter(|&j| j != i && wanted(j))
            .min_by(|&a, &b| {
                let away = |j: usize| floor_point(&items[i]).distance(floor_point(&items[j]));
                away(a).total_cmp(&away(b))
            })
    };
    let covers = |j: usize, p: DVec2| blocks(&items[j]).iter().any(|b| b.distance(p) < 0.02);
    let mut seated = vec![0; items.len()];
    for (i, item) in items.iter().enumerate() {
        let at = floor_point(item);
        host[i] = match item.kind {
            // What stands on something goes where it goes.
            _ if item.kind.mount() == Mount::Surface => (0..items.len())
                .filter(|&j| j != i && items[j].kind.mount() == Mount::Floor && covers(j, at))
                .filter(|&j| {
                    !items[j].kind.lies_flat()
                        && (item.kind.is_glued_on() || item.position.y > 0.05)
                        && item.position.y <= items[j].position.y + items[j].size.height + 0.05
                })
                .min_by(|&a, &b| {
                    // Its top is where the thing stands.
                    let off = |j: usize| {
                        let top = items[j].position.y + items[j].size.height;
                        (top - item.position.y).abs()
                    };
                    off(a).total_cmp(&off(b))
                }),
            // A locked chair is not pulled along by its desk.
            _ if item.locked => None,
            ItemKind::OfficeChair => nearest(i, &|j| is_desk(items[j].kind) && seated[j] == 0),
            ItemKind::DiningChair | ItemKind::Stool => nearest(i, &|j| {
                is_table(items[j].kind) && seated[j] < seats(&items[j], items)
            }),
            ItemKind::CoffeeTable => {
                nearest(i, &|j| items[j].kind == ItemKind::Sofa && seated[j] == 0)
            }
            ItemKind::Rug => nearest(i, &|j| {
                matches!(items[j].kind, ItemKind::Bed | ItemKind::Sofa)
                    && covers_loosely(&items[j], item)
            }),
            _ => None,
        };
        if let Some(j) = host[i]
            && item.kind != ItemKind::Rug
            && item.kind.mount() != Mount::Surface
        {
            seated[j] += 1;
        }
    }
    (0..items.len())
        .filter(|&i| host[i].is_none())
        .map(|main| {
            let mut group = vec![main];
            // A monitor stands on a desk; nothing stands on a monitor.
            group.extend((0..items.len()).filter(|&i| host[i] == Some(main)));
            group
        })
        .collect()
}

/// How many chairs have space along both long sides of a table.
fn seats(table: &Item, items: &[Item]) -> usize {
    let widest = items
        .iter()
        .filter(|i| matches!(i.kind, ItemKind::DiningChair | ItemKind::Stool))
        .map(|i| i.size.width)
        .fold(0.3, f64::max);
    2 * ((table.size.width / (widest + 0.01)) as usize).max(1)
}

fn covers_loosely(item: &Item, rug: &Item) -> bool {
    let reach = (rug.size.width + rug.size.depth) / 2.0;
    floor_point(item).distance(floor_point(rug)) < reach
}

/// The front edge of a desk or table, and where a person sits at it, in its own
/// axes.
pub(crate) fn seat(desk: &Item) -> (f64, f64) {
    let half = desk.size.depth / 2.0;
    let tops = tops(desk);
    let widest = tops
        .iter()
        .max_by(|a, b| (a.1.x - a.0.x).total_cmp(&(b.1.x - b.0.x)));
    let Some(main) = widest.filter(|_| crate::shapes::is_corner_desk(desk.kind)) else {
        return (0.0, half);
    };
    // Beside the short arm of an L.
    let (mut left, mut right) = (main.0.x, main.1.x);
    for arm in tops.iter().filter(|t| t.1.y > main.1.y + 0.05) {
        if arm.0.x <= left + 0.05 {
            left = arm.1.x;
        } else {
            right = arm.0.x;
        }
    }
    (f64::midpoint(left, right), main.1.y)
}

/// Turns groups into units, with chairs at their desks and screens at a good
/// distance.
pub(crate) fn units(items: &[Item]) -> Vec<Unit> {
    groups(items)
        .into_iter()
        .map(|group| {
            let main = &items[group[0]];
            let is_fixed = group.iter().any(|&i| items[i].locked)
                // A rug or ceiling strip that belongs to nothing stays.
                || is_out_of_the_way(main)
                // Something for a desk that floats without one.
                || (main.kind.mount() == Mount::Surface && main.position.y > 0.05);
            let [x, z] = axes(main.rotation);
            let chairs: Vec<_> = group[1..]
                .iter()
                .copied()
                .filter(|&i| {
                    items[i].kind.mount() == Mount::Floor && items[i].kind != ItemKind::Rug
                })
                .collect();
            let members = group
                .iter()
                .map(|&i| {
                    let item = &items[i];
                    let d = floor_point(item) - floor_point(main);
                    let mut member = Member {
                        item: i,
                        offset: DVec2::new(d.dot(x), d.dot(z)),
                        height: item.position.y,
                        turn: tidy(item.rotation - main.rotation),
                    };
                    if let Some(place) = chairs.iter().position(|&c| c == i) {
                        (member.offset, member.turn) = beside(main, item, place, chairs.len());
                        member.height = 0.0;
                    } else if item.kind == ItemKind::Rug {
                        (member.offset, member.turn) = under(item, member.turn);
                    } else if screen_of(item).is_some() && is_desk(main.kind) {
                        member.offset = at_good_distance(main, item, member.offset, member.turn);
                    }
                    member
                })
                .collect();
            Unit {
                main: group[0],
                members,
                is_fixed,
                hangs: hangs(main),
            }
        })
        .collect()
}

/// A rug starts under the middle of a bed or sofa and reaches out in front.
fn under(rug: &Item, turn: f64) -> (DVec2, f64) {
    let quarters = (turn / (PI / 2.0)).round();
    let is_across = quarters.rem_euclid(2.0) > 0.5;
    let reach = if is_across {
        rug.size.width
    } else {
        rug.size.depth
    };
    (DVec2::new(0.0, reach / 2.0), tidy(quarters * PI / 2.0))
}

/// Where the chair with this number goes, and how it is turned.
fn beside(main: &Item, seat_item: &Item, place: usize, count: usize) -> (DVec2, f64) {
    let depth = seat_item.size.depth / 2.0;
    if main.kind == ItemKind::Sofa {
        let ahead = main.size.depth / 2.0 + config::SOFA_TABLE_M + depth;
        return (DVec2::new(0.0, ahead), 0.0);
    }
    if is_desk(main.kind) {
        let (x, front) = seat(main);
        return (DVec2::new(x, front + depth + 0.01), PI);
    }
    // Along both long sides of a table, front first.
    let is_front = place.is_multiple_of(2);
    let on_side = if is_front {
        count.div_ceil(2)
    } else {
        count / 2
    };
    let x = ((place / 2) as f64 + 0.5) / on_side as f64 - 0.5;
    let away = main.size.depth / 2.0 + depth + 0.01;
    let side = if is_front { 1.0 } else { -1.0 };
    (
        DVec2::new(x * main.size.width, away * side),
        if is_front { PI } else { 0.0 },
    )
}

/// Eye to screen, for someone at the desk.
pub(crate) fn screen_distance(desk: &Item, screen: &Item) -> Option<f64> {
    let glass = screen_of(screen)?.middle;
    let [_, z] = axes(desk.rotation);
    let ahead = (DVec2::new(glass.x, glass.z) - floor_point(desk)).dot(z);
    Some(seat(desk).1 - ahead + config::EYES_BEHIND_EDGE_M)
}

/// The good range for a screen of this width.
pub(crate) fn good_range(width: f64) -> (f64, f64) {
    let near = (width * config::SCREEN_WIDTHS).max(config::SCREEN_NEAR_M);
    (near, config::SCREEN_FAR_M.max(near))
}

/// Slides a screen back or forth on its desk, as far as the desk allows.
fn at_good_distance(desk: &Item, screen: &Item, offset: DVec2, turn: f64) -> DVec2 {
    if turn.abs() > 0.01 || crate::shapes::is_corner_desk(desk.kind) {
        return offset;
    }
    let mut flat = *screen;
    flat.position = desk.position + DVec3::new(0.0, desk.size.height, offset.y);
    flat.rotation = 0.0;
    let mut straight = *desk;
    straight.rotation = 0.0;
    let Some(distance) = screen_distance(&straight, &flat) else {
        return offset;
    };
    let (near, far) = good_range(screen.size.width);
    let wanted = distance.clamp(near, far) - distance;
    let limit = ((desk.size.depth - screen.size.depth) / 2.0 - 0.02).max(0.0);
    DVec2::new(offset.x, (offset.y - wanted).clamp(-limit, limit))
}
