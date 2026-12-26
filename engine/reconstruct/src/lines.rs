use std::f64::consts::{FRAC_PI_2, PI};

use glam::DVec2;

use crate::map::FixedMap;

/// Points this close to a line belong to it, in metres.
const NEAR_M: f64 = 0.05;

/// Less trusted spots are noise.
const MIN_TRUST: f64 = 1.0;

/// A wall piece has at least this much trust per metre.
const MIN_DENSITY: f64 = 25.0;

/// Depth blurs a wall over up to this distance to each side, in metres.
const BLUR_M: f64 = 0.15;

/// A wall piece is at least this long, in metres.
const MIN_PIECE_M: f64 = 0.35;

/// Holes shorter than this, such as doors, do not end a piece.
const MAX_HOLE_M: f64 = 0.3;

/// Holes up to this wide are doors and passages. Wider ones join two rooms.
const MAX_OPENING_M: f64 = 1.4;

/// Two lines are the same wall when they differ by less than this.
const SAME_ANGLE: f64 = 0.1;
const SAME_PLACE_M: f64 = 0.15;

/// Echoes of a blurry wall lie up to this far from it, in metres.
const ECHO_M: f64 = 0.35;

/// Walls this close to a right angle are meant to have one: 5 degrees.
const SQUARE_WITHIN: f64 = 0.09;

const MAX_LINES: usize = 14;

/// Part of a wall seen from above: how many heights it was seen at.
#[derive(Debug, Clone, Copy)]
pub(crate) struct Spot {
    pub(crate) at: DVec2,
    pub(crate) weight: f64,
}

/// An endless line with the stretches where a wall was seen.
#[derive(Debug, Clone)]
pub(crate) struct Line {
    pub(crate) point: DVec2,
    /// Length 1.
    pub(crate) along: DVec2,
    /// Seen from one place on the line to another, in metres from `point`.
    pub(crate) pieces: Vec<(f64, f64)>,
}

impl Line {
    pub(crate) fn through(from: DVec2, to: DVec2) -> Option<Self> {
        Some(Self {
            point: from,
            along: (to - from).try_normalize()?,
            pieces: vec![(0.0, from.distance(to))],
        })
    }

    /// Positive on the left.
    pub(crate) fn side(&self, p: DVec2) -> f64 {
        self.along.perp_dot(p - self.point)
    }

    pub(crate) fn place(&self, p: DVec2) -> f64 {
        self.along.dot(p - self.point)
    }

    pub(crate) fn seen(&self) -> f64 {
        self.pieces.iter().map(|(from, to)| to - from).sum()
    }

    /// How much of the stretch between two places was seen, in metres.
    pub(crate) fn seen_between(&self, a: f64, b: f64) -> f64 {
        let (low, high) = (a.min(b), a.max(b));
        self.pieces
            .iter()
            .map(|(from, to)| (to.min(high) - from.max(low)).max(0.0))
            .sum()
    }

    /// Passes from one side of this wall to the other, through the wall itself
    /// or through a door in it.
    pub(crate) fn is_crossed_by(&self, from: DVec2, to: DVec2) -> bool {
        let (a, b) = (self.side(from), self.side(to));
        if a * b >= 0.0 {
            return false;
        }
        let place = self.place(from + (to - from) * (a / (a - b)));
        joined(self.pieces.clone(), MAX_OPENING_M)
            .iter()
            .any(|(start, end)| place > *start && place < *end)
    }

    /// Blur makes a second line right beside the same stretch of wall. A real
    /// step in a wall begins where the other part ends.
    fn is_echo_of(&self, wall: &Self) -> bool {
        let (Some(first), Some(last)) = (self.pieces.first(), self.pieces.last()) else {
            return false;
        };
        let ends = [first.0, last.1].map(|t| self.point + self.along * t);
        let away = (wall.side(ends[0]) + wall.side(ends[1])).abs() / 2.0;
        let beside = wall.seen_between(wall.place(ends[0]), wall.place(ends[1]));
        self.along.perp_dot(wall.along).abs() < 0.2
            && away > SAME_PLACE_M
            && away < ECHO_M
            && beside > 0.5 * ends[0].distance(ends[1])
    }

    fn is_same_wall(&self, other: &Self) -> bool {
        let Some((from, to)) = other.pieces.first().zip(other.pieces.last()) else {
            return false;
        };
        let ends = [from.0, to.1].map(|t| self.side(other.point + other.along * t).abs());
        self.along.perp_dot(other.along).abs() < SAME_ANGLE
            && (ends[0] + ends[1]) / 2.0 < SAME_PLACE_M
    }

    /// Points somewhere else without moving the wall.
    fn turned_to(&self, along: DVec2) -> Self {
        let seen = self.seen().max(1e-9);
        let middle = self
            .pieces
            .iter()
            .map(|(from, to)| (to - from) * (from + to) / 2.0)
            .sum::<f64>()
            / seen;
        let sign = if along.dot(self.along) < 0.0 {
            -1.0
        } else {
            1.0
        };
        Self {
            point: self.point + self.along * middle,
            along: along * sign,
            pieces: self
                .pieces
                .iter()
                .map(|(from, to)| (from - middle, to - middle))
                .collect(),
        }
    }
}

/// Gathers points that lie above each other.
pub(crate) fn spots(points: impl Iterator<Item = (DVec2, f64)>) -> Vec<Spot> {
    const SIZE: f64 = 0.05;
    let mut found: FixedMap<[i32; 2], (DVec2, f64)> = FixedMap::default();
    for (p, trust) in points {
        let key = [(p.x / SIZE).floor() as i32, (p.y / SIZE).floor() as i32];
        let (sum, count) = found.entry(key).or_default();
        *sum += p * trust;
        *count += trust;
    }
    let mut spots: Vec<_> = found
        .into_values()
        .filter(|(_, count)| *count >= MIN_TRUST)
        .map(|(sum, count)| Spot {
            at: sum / count,
            weight: count.min(12.0),
        })
        .collect();
    // The order of a hash map is random; results must not be.
    spots.sort_by(|a, b| {
        (a.at.x, a.at.y)
            .partial_cmp(&(b.at.x, b.at.y))
            .unwrap_or(std::cmp::Ordering::Equal)
    });
    spots
}

/// Repeatable pseudo random numbers: the same scan always gives the same room.
struct Dice(u64);

impl Dice {
    fn below(&mut self, limit: usize) -> usize {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        (self.0 % limit as u64) as usize
    }
}

/// Finds walls, longest first.
pub(crate) fn find_lines(mut spots: Vec<Spot>) -> Vec<Line> {
    let mut dice = Dice(0x2545_F491_4F6C_DD1D);
    let mut lines: Vec<Line> = Vec::new();
    while lines.len() < MAX_LINES && spots.len() >= 6 {
        let Some(line) = best_line(&spots, &mut dice) else {
            break;
        };
        spots.retain(|s| {
            let place = line.place(s.at);
            line.side(s.at).abs() > BLUR_M
                || !line
                    .pieces
                    .iter()
                    .any(|(from, to)| place > from - 0.1 && place < to + 0.1)
        });
        // Lines come best first, so an echo never replaces its wall.
        if !lines.iter().any(|wall| line.is_echo_of(wall)) {
            add_line(&mut lines, line);
        }
    }
    lines
}

/// Adds a wall, or joins it with the same wall found before.
pub(crate) fn add_line(lines: &mut Vec<Line>, line: Line) {
    let Some(same) = lines.iter_mut().find(|l| l.is_same_wall(&line)) else {
        lines.push(line);
        return;
    };
    for (from, to) in &line.pieces {
        let ends = [from, to].map(|t| same.place(line.point + line.along * *t));
        same.pieces
            .push((ends[0].min(ends[1]), ends[0].max(ends[1])));
    }
    same.pieces = joined(std::mem::take(&mut same.pieces), 0.0);
}

fn joined(mut pieces: Vec<(f64, f64)>, hole: f64) -> Vec<(f64, f64)> {
    pieces.sort_by(|a, b| a.0.total_cmp(&b.0));
    let mut result: Vec<(f64, f64)> = Vec::new();
    for (from, to) in pieces {
        match result.last_mut() {
            Some(last) if from <= last.1 + hole => last.1 = last.1.max(to),
            _ => result.push((from, to)),
        }
    }
    result
}

/// RANSAC: tries lines through pairs of spots and keeps the one with the most
/// wall on it.
fn best_line(spots: &[Spot], dice: &mut Dice) -> Option<Line> {
    let mut best: Option<(f64, Line)> = None;
    for _ in 0..500 {
        let (a, b) = (dice.below(spots.len()), dice.below(spots.len()));
        let (a, b) = (spots[a].at, spots[b].at);
        if a.distance(b) < 0.25 {
            continue;
        }
        let Some(line) = Line::through(a, b) else {
            continue;
        };
        if let Some((score, line)) = supported(line, spots)
            && best.as_ref().is_none_or(|(most, _)| score > *most)
        {
            best = Some((score, line));
        }
    }
    let (_, mut line) = best?;
    for _ in 0..6 {
        let Some((_, next)) = supported(refined(&line, spots)?, spots) else {
            break;
        };
        line = next;
    }
    Some(line)
}

/// The pieces of a line that have a wall on them, and how much wall that is.
fn supported(line: Line, spots: &[Spot]) -> Option<(f64, Line)> {
    let mut on_it: Vec<_> = spots
        .iter()
        .filter(|s| line.side(s.at).abs() < NEAR_M)
        .map(|s| (line.place(s.at), s.weight))
        .collect();
    on_it.sort_by(|a, b| a.0.total_cmp(&b.0));
    let mut pieces = Vec::new();
    let mut score = 0.0;
    let mut start = 0;
    for i in 1..=on_it.len() {
        if i < on_it.len() && on_it[i].0 - on_it[i - 1].0 <= MAX_HOLE_M {
            continue;
        }
        let piece = &on_it[start..i];
        start = i;
        let (from, to) = (piece[0].0, piece[piece.len() - 1].0);
        let weight: f64 = piece.iter().map(|p| p.1).sum();
        // Long enough, and dense enough not to be scattered noise.
        if to - from >= MIN_PIECE_M && weight / (to - from) > MIN_DENSITY {
            pieces.push((from, to));
            score += weight;
        }
    }
    (!pieces.is_empty()).then_some((score, Line { pieces, ..line }))
}

/// The line that fits its own spots best, by least squares. Spots count less
/// the further away they are, so one side of a blurry wall cannot win.
fn refined(line: &Line, spots: &[Spot]) -> Option<Line> {
    let trust = |s: &Spot| {
        let place = line.place(s.at);
        let off = line.side(s.at) / BLUR_M;
        let on_it = off.abs() < 1.0
            && line
                .pieces
                .iter()
                .any(|(from, to)| place >= *from && place <= *to);
        if on_it {
            s.weight * (1.0 - off * off).powi(2)
        } else {
            0.0
        }
    };
    let total: f64 = spots.iter().map(trust).sum();
    let middle = spots.iter().map(|s| s.at * trust(s)).sum::<DVec2>() / total;
    let (mut xx, mut xy, mut yy) = (0.0, 0.0, 0.0);
    for s in spots {
        let (d, trust) = (s.at - middle, trust(s));
        xx += trust * d.x * d.x;
        xy += trust * d.x * d.y;
        yy += trust * d.y * d.y;
    }
    let along = DVec2::from_angle(0.5 * (2.0 * xy).atan2(xx - yy));
    (total > 0.0 && along.is_finite()).then_some(Line {
        point: middle,
        along,
        pieces: vec![],
    })
}

/// The direction most walls follow, between 0 and a quarter turn.
pub(crate) fn main_direction(lines: &[Line]) -> Option<f64> {
    let quarter = |line: &Line| line.along.to_angle().rem_euclid(FRAC_PI_2);
    let apart = |a: f64, b: f64| {
        let d = (a - b).rem_euclid(FRAC_PI_2);
        if d > FRAC_PI_2 / 2.0 {
            d - FRAC_PI_2
        } else {
            d
        }
    };
    let agreeing = |main: f64| {
        lines
            .iter()
            .filter(move |l| apart(quarter(l), main).abs() < SQUARE_WITHIN)
    };
    let best = lines.iter().map(quarter).max_by(|a, b| {
        let seen = |main: f64| agreeing(main).map(Line::seen).sum::<f64>();
        seen(*a).total_cmp(&seen(*b))
    })?;
    // Long walls know their direction much better than short ones.
    let weight = |l: &Line| l.seen().powi(3);
    let total: f64 = agreeing(best).map(weight).sum();
    let mean: f64 = agreeing(best)
        .map(|l| apart(quarter(l), best) * weight(l))
        .sum();
    Some((best + mean / total).rem_euclid(PI))
}

/// Turns walls that are nearly square exactly square. Slanted ones stay.
pub(crate) fn square_up(lines: Vec<Line>, main: f64) -> Vec<Line> {
    let mut result = Vec::new();
    for line in lines {
        let off = line.along.to_angle() - main;
        let quarters = (off / FRAC_PI_2).round();
        let square = (off - quarters * FRAC_PI_2).abs() < SQUARE_WITHIN;
        let line = if square {
            line.turned_to(DVec2::from_angle(main + quarters * FRAC_PI_2))
        } else {
            line
        };
        // Straightening can reveal that two pieces are one wall.
        add_line(&mut result, line);
    }
    result
}

/// Joins parallel walls where one ends and the other begins a little further
/// back. The face between them is often too narrow to be seen as a wall.
pub(crate) fn add_steps(lines: &mut Vec<Line>) {
    let mut steps = Vec::new();
    for (i, a) in lines.iter().enumerate() {
        for b in &lines[i + 1..] {
            let apart = a.side(b.point).abs();
            if a.along.perp_dot(b.along).abs() > 0.02 || !(SAME_PLACE_M..0.7).contains(&apart) {
                continue;
            }
            let ends = |line: &Line| -> Vec<f64> {
                let along = |t: f64| a.place(line.point + line.along * t);
                line.pieces
                    .iter()
                    .flat_map(|(from, to)| [along(*from), along(*to)])
                    .collect()
            };
            for one in ends(a) {
                for other in ends(b) {
                    let (from, to) = (a.point + a.along * one, a.point + a.along * other);
                    // Each wall must stop where the other goes on.
                    let overlap = a.seen_between(one - 0.4, one + 0.4)
                        + b.seen_between(b.place(from) - 0.4, b.place(from) + 0.4);
                    if from.distance(to) < 0.3 && overlap < 1.0 {
                        let foot = (from + to) / 2.0;
                        let across = a.along.perp() * a.side(b.point).signum();
                        steps.extend(Line::through(foot, foot + across * apart));
                    }
                }
            }
        }
    }
    for step in steps {
        if !lines.iter().any(|line| line.is_same_wall(&step)) {
            lines.push(step);
        }
    }
}
