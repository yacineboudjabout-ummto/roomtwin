use std::fmt;

use geometry::RoomShape;
use glam::DVec2;

use crate::{
    cells::{Side, outline},
    lines::{Line, add_line, add_steps, find_lines, main_direction, spots, square_up},
    map::{DepthMap, FREE_M},
};

/// Walls are looked for above most furniture, in metres above the floor.
const BAND_FROM_M: f64 = 1.2;

/// Below a ceiling of unknown height.
const BAND_TO_M: f64 = 2.3;

/// Less than this was seen of a weak wall, as a share of its length.
const WEAK: f64 = 0.35;

/// Of what stands above the floor, at least this share must be above the
/// furniture.
const LOOKED_UP: f64 = 0.15;

/// The user walks inside the room, apart from stepping in and out. An outline
/// that leaves out more of the way than this is wrong.
const WALKED_INSIDE: f64 = 0.8;

/// Shorter sides are noise between two walls, in metres.
const MIN_SIDE_M: f64 = 0.18;

/// How far a corner between two seen walls may be off. Design assumption.
const SEEN_CORNER_M: f64 = 0.03;

/// The target of the specification for scans, not a measured value.
const SCALE_ERROR: f64 = 0.03;

/// Upright surface found by the phone itself, seen from above.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct WallPlane {
    /// One end, as x and z.
    pub from: DVec2,
    /// The other end.
    pub to: DVec2,
}

/// What the phone knows apart from depth.
#[derive(Debug, Clone, PartialEq)]
pub struct Surroundings {
    /// Height of the floor.
    pub floor: f64,
    /// Upright surfaces.
    pub walls: Vec<WallPlane>,
    /// Height of the ceiling, if the phone found one.
    pub ceiling: Option<f64>,
}

/// One side of a found room.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct WallFound {
    /// Share of its length where a wall was really seen.
    pub seen: f64,
}

impl WallFound {
    /// Mostly a guess, for the user to check.
    pub fn is_weak(&self) -> bool {
        self.seen < WEAK
    }
}

/// A room in the phone's own world.
#[derive(Debug, Clone, PartialEq)]
pub struct Found {
    /// As x and z, counter-clockwise.
    pub corners: Vec<DVec2>,
    /// Wall `i` runs from corner `i` to the next.
    pub walls: Vec<WallFound>,
    /// Above the floor. None when it was not seen.
    pub ceiling: Option<f64>,
    /// Of corners between walls that were seen, in metres. Weak walls may be off
    /// by [`geometry::GUESSED_M`].
    pub corner_uncertainty: f64,
    /// Share of every length.
    pub scale_uncertainty: f64,
}

/// Why there is no room.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NoRoom {
    /// The user has to look around more.
    NotEnoughSeen,
    /// Only furniture and floor were seen. Walls are recognised above them.
    LookHigher,
    /// The walls do not form a closed room.
    NotClosed,
}

impl fmt::Display for NoRoom {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::NotEnoughSeen => write!(f, "too little of the room was seen"),
            Self::LookHigher => write!(f, "nothing was seen above the furniture"),
            Self::NotClosed => write!(f, "the walls do not form a closed room"),
        }
    }
}

impl std::error::Error for NoRoom {}

/// Finds the room around the camera.
pub fn find_room(map: &DepthMap, around: &Surroundings) -> Result<Found, NoRoom> {
    let above = |y: f64| y - around.floor;
    let top = around
        .ceiling
        .map_or(BAND_TO_M, |c| (above(c) - 0.12).min(BAND_TO_M));
    let band = map
        .points()
        .filter(|(p, _)| (BAND_FROM_M..top).contains(&above(p.y)))
        .map(|(p, trust)| (DVec2::new(p.x, p.z), trust));
    let (low, high) = map
        .points()
        .fold((0.0, 0.0), |(low, high), (p, trust)| match above(p.y) {
            h if h > BAND_FROM_M => (low, high + trust),
            h if h > 0.15 => (low + trust, high),
            _ => (low, high),
        });
    if low > 500.0 && high < low * LOOKED_UP {
        return Err(NoRoom::LookHigher);
    }
    let mut lines = find_lines(spots(band));
    for wall in &around.walls {
        if let Some(line) = Line::through(wall.from, wall.to)
            && line.seen() > 0.3
        {
            add_line(&mut lines, line);
        }
    }
    let main = main_direction(&lines).ok_or(NoRoom::NotEnoughSeen)?;
    let mut lines = square_up(lines, main);
    add_steps(&mut lines);
    // What is seen through a door says nothing about this room.
    let mut free: Vec<_> = map
        .free()
        .filter(|(at, from)| !lines.iter().any(|line| line.is_crossed_by(*from, *at)))
        .map(|(at, _)| at)
        .collect();
    free.sort_by(|a, b| a.x.total_cmp(&b.x).then(a.y.total_cmp(&b.y)));
    if lines.len() < 2 || free.len() < 100 {
        return Err(NoRoom::NotEnoughSeen);
    }
    guess_missing(&mut lines, &free, main);

    let sides = tidy(outline(&lines, &free, map.path()), &lines);
    let sides = simplified(sides, &lines, &free, map.path());
    if sides.len() < 3 {
        return Err(NoRoom::NotClosed);
    }
    let corners: Vec<_> = sides.iter().map(|s| s.from).collect();
    let shape = RoomShape {
        corners,
        ceiling_height: 2.5,
        openings: Vec::new(),
    };
    shape.check().map_err(|_| NoRoom::NotClosed)?;
    let corners = shape.corners;
    if share_inside(&corners, map.path()) < WALKED_INSIDE {
        return Err(NoRoom::NotClosed);
    }
    let walls: Vec<_> = (0..sides.len())
        .map(|i| {
            let line = &lines[sides[i].line];
            let (a, b) = (corners[i], corners[(i + 1) % corners.len()]);
            WallFound {
                seen: (line.seen_between(line.place(a), line.place(b)) / a.distance(b)).min(1.0),
            }
        })
        .collect();
    if walls.iter().filter(|w| !w.is_weak()).count() < 2 {
        return Err(NoRoom::NotEnoughSeen);
    }
    let ceiling = around
        .ceiling
        .map(above)
        .or_else(|| ceiling_above(map, around.floor, &corners));
    Ok(Found {
        corner_uncertainty: SEEN_CORNER_M,
        corners,
        walls,
        ceiling,
        scale_uncertainty: SCALE_ERROR,
    })
}

/// Where no wall was seen on one side, the room ends where the view ended.
fn guess_missing(lines: &mut Vec<Line>, free: &[DVec2], main: f64) {
    for turn in 0..4 {
        let out = DVec2::from_angle(main + f64::from(turn) * std::f64::consts::FRAC_PI_2);
        let mut reach: Vec<_> = free.iter().map(|p| p.dot(out)).collect();
        reach.sort_by(f64::total_cmp);
        // A few lines of sight pass through doors or are simply wrong.
        let limit = reach[(reach.len() - 1) * 98 / 100] + 0.06;
        let is_known = lines
            .iter()
            .any(|line| line.along.dot(out).abs() < 0.1 && line.point.dot(out) > limit - 0.35);
        if !is_known {
            lines.push(Line {
                point: out * limit,
                along: out.perp(),
                pieces: Vec::new(),
            });
        }
    }
}

/// Where two lines meet.
fn meeting(a: &Line, b: &Line) -> Option<DVec2> {
    let cross = a.along.perp_dot(b.along);
    (cross.abs() > 0.1).then(|| a.point + a.along * ((b.point - a.point).perp_dot(b.along) / cross))
}

/// What an extra corner has to be worth. In metres of unseen wall, like every
/// cost below. Most rooms have four. Design assumptions, tuned on the first
/// five real scans.
const CORNER: f64 = 0.45;

/// Slanted walls are rare. Added for each one.
const SLANTED: f64 = 0.5;

/// Per square metre that was looked through, but is left out.
const LEFT_OUT: f64 = 1.5;

/// Per square metre that is counted in, but was never looked through.
const NEVER_SEEN: f64 = 0.35;

/// How badly an outline explains what was seen. None when it cannot be a room.
fn cost(sides: &[Side], lines: &[Line], free: &[DVec2], share: f64, path: &[DVec2]) -> Option<f64> {
    let n = sides.len();
    if n < 3 {
        return None;
    }
    let corners: Vec<_> = sides.iter().map(|s| s.from).collect();
    let area = (0..n)
        .map(|i| corners[i].perp_dot(corners[(i + 1) % n]) / 2.0)
        .sum::<f64>();
    if area < 1.0 || share_inside(&corners, path) < WALKED_INSIDE {
        return None;
    }
    let mut total = 0.0;
    let main = lines[sides[0].line].along;
    for i in 0..n {
        let line = &lines[sides[i].line];
        let (a, b) = (corners[i], corners[(i + 1) % n]);
        let length = a.distance(b);
        if length < MIN_SIDE_M || (0..n).any(|j| cross(a, b, corners[j], corners[(j + 1) % n])) {
            return None;
        }
        let seen = line.seen_between(line.place(a), line.place(b)).min(length);
        total += CORNER + (length - seen);
        let turn = line.along.perp_dot(main).abs();
        if turn > 0.1 && turn < 0.995 {
            total += SLANTED;
        }
    }
    let inside = free.iter().filter(|p| is_inside(&corners, **p)).count() as f64 * share;
    let outside = free.len() as f64 * share - inside;
    Some(total + LEFT_OUT * outside + NEVER_SEEN * (area - inside).max(0.0))
}

/// Do two sides cross anywhere but at a shared corner?
fn cross(a: DVec2, b: DVec2, c: DVec2, d: DVec2) -> bool {
    let side = |a: DVec2, b: DVec2, p: DVec2| (b - a).perp_dot(p - a);
    side(a, b, c) * side(a, b, d) < -1e-9 && side(c, d, a) * side(c, d, b) < -1e-9
}

/// Replaces groups of sides by one wall, or by none, as long as that explains
/// what was seen better. Noise and furniture otherwise leave notches behind.
fn simplified(mut sides: Vec<Side>, lines: &[Line], free: &[DVec2], path: &[DVec2]) -> Vec<Side> {
    // A thousand squares say as much as all of them.
    let step = (free.len() / 1000).max(1);
    let few: Vec<_> = free.iter().step_by(step).copied().collect();
    let share = FREE_M * FREE_M * free.len() as f64 / few.len().max(1) as f64;
    let Some(mut least) = cost(&sides, lines, &few, share, path) else {
        return sides;
    };
    loop {
        let n = sides.len();
        let mut best = None;
        for start in 0..n {
            for gone in 1..n.saturating_sub(1) {
                let kept: Vec<_> = (0..n - gone)
                    .map(|i| sides[(start + gone + i) % n].line)
                    .collect();
                for instead in std::iter::once(None).chain((0..lines.len()).map(Some)) {
                    let mut walls = kept.clone();
                    walls.extend(instead);
                    let Some(next) = joined_at_corners(&walls, lines) else {
                        continue;
                    };
                    if let Some(total) = cost(&next, lines, &few, share, path)
                        && total < least - 1e-9
                    {
                        (least, best) = (total, Some(next));
                    }
                }
            }
        }
        match best {
            Some(better) => sides = better,
            None => return sides,
        }
    }
}

/// The outline that these walls form, in this order.
fn joined_at_corners(walls: &[usize], lines: &[Line]) -> Option<Vec<Side>> {
    let n = walls.len();
    (0..n)
        .map(|i| {
            let (before, line) = (walls[(i + n - 1) % n], walls[i]);
            let from = meeting(&lines[before], &lines[line])?;
            Some(Side { line, from })
        })
        .collect()
}

/// Removes tiny steps between walls that noise has cut into the outline.
fn tidy(mut sides: Vec<Side>, lines: &[Line]) -> Vec<Side> {
    loop {
        let n = sides.len();
        if n < 4 {
            return sides;
        }
        let length = |i: usize| sides[i].from.distance(sides[(i + 1) % n].from);
        let Some(shortest) = (0..n).min_by(|a, b| length(*a).total_cmp(&length(*b))) else {
            return sides;
        };
        if length(shortest) >= MIN_SIDE_M {
            return sides;
        }
        let (before, after) = ((shortest + n - 1) % n, (shortest + 1) % n);
        let mut gone = vec![shortest];
        if sides[before].line != sides[after].line
            && meeting(&lines[sides[before].line], &lines[sides[after].line]).is_none()
        {
            // A step between two parallel walls: the longer one wins.
            gone.push(if length(before) < length(after) {
                before
            } else {
                after
            });
        }
        let mut kept: Vec<Side> = (0..n)
            .filter(|i| !gone.contains(i))
            .map(|i| sides[i])
            .collect();
        kept.dedup_by_key(|s| s.line);
        if kept.len() > 1 && kept[0].line == kept[kept.len() - 1].line {
            kept.pop();
        }
        let m = kept.len();
        for i in 0..m {
            let (previous, this) = (kept[(i + m - 1) % m].line, kept[i].line);
            match meeting(&lines[previous], &lines[this]) {
                Some(corner) => kept[i].from = corner,
                None => return sides,
            }
        }
        sides = kept;
    }
}

/// The height where a level surface covers a good part of the room.
fn ceiling_above(map: &DepthMap, floor: f64, corners: &[DVec2]) -> Option<f64> {
    const LAYER_M: f64 = 0.04;
    let is_well_inside = |p: DVec2| is_inside(corners, p) && distance_to_edge(corners, p) > 0.15;
    let heights: Vec<_> = map
        .points()
        .filter(|(p, _)| p.y - floor > 1.9 && is_well_inside(DVec2::new(p.x, p.z)))
        .map(|(p, trust)| (p.y - floor, trust))
        .collect();
    let near = |height: f64| {
        let layer = move |(h, _): &&(f64, f64)| (h - height).abs() < LAYER_M * 1.5;
        heights.iter().filter(layer)
    };
    let trust = |height: f64| near(height).map(|(_, trust)| trust).sum::<f64>();
    let best = (0..150)
        .map(|i| 1.9 + f64::from(i) * LAYER_M)
        .max_by(|a, b| trust(*a).total_cmp(&trust(*b)))?;
    let total = trust(best);
    // A real ceiling is a thin layer. Blur is as dense a little above or below.
    let around = [-4.0, -3.0, 3.0, 4.0].map(|i| trust(best + i * LAYER_M));
    let is_thin = total > 2.0 * around.into_iter().fold(0.0, f64::max);
    // Well seen over a quarter of a square metre.
    (total > 150.0 && is_thin).then(|| near(best).map(|(h, t)| h * t).sum::<f64>() / total)
}

fn is_inside(corners: &[DVec2], p: DVec2) -> bool {
    let n = corners.len();
    let crossings = (0..n).filter(|&i| {
        let (a, b) = (corners[i], corners[(i + 1) % n]);
        (a.y > p.y) != (b.y > p.y) && p.x < a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x)
    });
    crossings.count() % 2 == 1
}

fn distance_to_edge(corners: &[DVec2], p: DVec2) -> f64 {
    let n = corners.len();
    (0..n)
        .map(|i| {
            let (a, b) = (corners[i], corners[(i + 1) % n]);
            let t = ((p - a).dot(b - a) / a.distance_squared(b)).clamp(0.0, 1.0);
            p.distance(a + (b - a) * t)
        })
        .fold(f64::INFINITY, f64::min)
}

/// How much of the way lies in the room.
fn share_inside(corners: &[DVec2], path: &[DVec2]) -> f64 {
    let inside = path.iter().filter(|p| is_inside(corners, **p)).count();
    inside as f64 / path.len().max(1) as f64
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_way_through_a_room_is_measured() {
        let square = [(0.0, 0.0), (2.0, 0.0), (2.0, 2.0), (0.0, 2.0)].map(DVec2::from);
        let path = [(1.0, 1.0), (0.5, 1.5), (1.9, 0.1), (3.0, 1.0)].map(DVec2::from);
        assert!((share_inside(&square, &path) - 0.75).abs() < 1e-12);
        assert_eq!(share_inside(&square, &[]), 0.0);
        assert!((distance_to_edge(&square, DVec2::new(0.5, 1.0)) - 0.5).abs() < 1e-12);
    }
}
