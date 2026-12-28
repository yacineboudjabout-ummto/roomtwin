//! A phone sometimes loses its place. When it comes back it counts from
//! somewhere a little else, and the same wall would be drawn twice. So a scan is
//! kept in pieces without jumps, and the pieces are laid on top of each other
//! where their walls and furniture agree.

use std::sync::{Arc, OnceLock};

use glam::{DQuat, DVec2, DVec3};

use crate::{
    map::{DepthImage, DepthMap, FixedMap},
    room::{Found, NoRoom, Surroundings, WallPlane, find_room},
};

/// How far a camera may be from where its last movement leads, one image later,
/// in metres and radians. Hands are slower. Design assumption.
const JUMP_M: f64 = 0.06;
const JUMP_TURN: f64 = 0.09;

/// Images further apart than this say nothing about a jump, in seconds.
const GAP_S: f64 = 0.2;

/// After this long without tracking the phone may be anywhere near, in seconds.
const LOST_S: f64 = 1.0;

/// Fewer points than this cannot be matched.
const MIN_POINTS: usize = 1000;

/// What is compared: above the floor and below lamps, in metres.
const COMPARED_M: std::ops::Range<f64> = 0.25..2.3;

/// A place counts as the same within about this distance, in metres.
const SAME_M: f64 = 0.06;

/// A piece is moved only when this much more of it fits then.
const WORTH_MOVING: f64 = 0.06;

/// Of a piece, at least this share must lie on what is known already.
const MIN_SHARE: f64 = 0.35;

/// Watches the camera for moments that no hand can make.
#[derive(Debug, Clone, Copy, Default)]
pub struct Continuity {
    /// Time, place and direction, and the movement since the one before.
    last: Option<(f64, DVec3, DQuat)>,
    speed: Option<(DVec3, DQuat, f64)>,
    lost_since: Option<f64>,
}

/// The phone lost its place.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Break {
    /// It corrected itself by a little.
    Jump,
    /// It was lost for a while.
    Lost,
}

impl Continuity {
    /// Takes in every camera image. `camera` is None without tracking.
    pub fn follow(&mut self, seconds: f64, camera: Option<(DVec3, DQuat)>) -> Option<Break> {
        let Some((place, turn)) = camera else {
            self.lost_since.get_or_insert(seconds);
            self.speed = None;
            return None;
        };
        if let Some(since) = self.lost_since.take() {
            let had_place = self.last.is_some();
            self.last = Some((seconds, place, turn));
            return had_place.then_some(if seconds - since > LOST_S {
                Break::Lost
            } else {
                Break::Jump
            });
        }
        let before = self.last.replace((seconds, place, turn));
        let (time, from, facing) = before?;
        let pause = seconds - time;
        if pause <= 0.0 || pause > GAP_S {
            self.speed = None;
            return None;
        }
        let (far, turned) = match self.speed {
            Some(_) => (JUMP_M, JUMP_TURN),
            // Its speed is not known yet, so it may just be fast.
            None => (2.0 * JUMP_M, 2.0 * JUMP_TURN),
        };
        let expected = self.speed.map_or((from, facing), |(step, spin, over)| {
            let share = pause / over;
            (
                from + step * share,
                DQuat::IDENTITY.slerp(spin, share) * facing,
            )
        });
        let jumped = place.distance(expected.0) > far || turn.angle_between(expected.1) > turned;
        if jumped {
            self.speed = None;
            return Some(Break::Jump);
        }
        self.speed = Some((place - from, turn * facing.inverse(), pause));
        None
    }
}

/// Where a piece lies: turned around the vertical axis, then moved.
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct Placement {
    pub(crate) turn: f64,
    pub(crate) shift: DVec2,
}

impl Placement {
    const NONE: Self = Self {
        turn: 0.0,
        shift: DVec2::ZERO,
    };

    pub(crate) fn flat(&self, p: DVec2) -> DVec2 {
        DVec2::from_angle(self.turn).rotate(p) + self.shift
    }

    fn undo(&self, p: DVec2) -> DVec2 {
        DVec2::from_angle(-self.turn).rotate(p - self.shift)
    }

    pub(crate) fn apply(&self, p: DVec3) -> DVec3 {
        let flat = self.flat(DVec2::new(p.x, p.z));
        DVec3::new(flat.x, p.y, flat.y)
    }
}

#[derive(Debug, Default)]
struct Piece {
    map: DepthMap,
    /// The phone was lost before it.
    after_loss: bool,
    /// Where it lies on the pieces before it. None when that is not known.
    place: OnceLock<Option<Placement>>,
}

/// Everything a scan has seen, in pieces. Cheap to copy: finished pieces are
/// shared.
#[derive(Debug, Clone, Default)]
pub struct Pieces {
    done: Vec<Arc<Piece>>,
    now: DepthMap,
    after_loss: bool,
}

impl Pieces {
    /// Nothing seen yet.
    pub fn new() -> Self {
        Self::default()
    }

    /// Adds what one image shows.
    pub fn add(&mut self, image: &DepthImage<'_>) {
        self.now.add(image);
    }

    /// What follows counts from somewhere else.
    pub fn start_piece(&mut self, why: Break) {
        if self.now.is_empty() {
            self.after_loss |= why == Break::Lost;
            return;
        }
        self.done.push(Arc::new(Piece {
            map: std::mem::take(&mut self.now),
            after_loss: self.after_loss,
            place: OnceLock::new(),
        }));
        self.after_loss = why == Break::Lost;
    }

    /// Number of pieces with something in them.
    pub fn pieces(&self) -> usize {
        self.done.len() + usize::from(!self.now.is_empty())
    }

    /// Number of separate points in all pieces.
    pub fn len(&self) -> usize {
        self.done.iter().map(|p| p.map.len()).sum::<usize>() + self.now.len()
    }

    /// Nothing seen yet.
    pub fn is_empty(&self) -> bool {
        self.len() == 0
    }

    /// Finds the room around the camera. `around` and the answer are in the
    /// world of the newest piece, as the phone counts now.
    pub fn find_room(&self, around: &Surroundings) -> Result<Found, NoRoom> {
        let (whole, place) = self.joined(around.floor);
        let mut found = find_room(
            &whole,
            &Surroundings {
                floor: around.floor,
                walls: around
                    .walls
                    .iter()
                    .map(|w| WallPlane {
                        from: place.flat(w.from),
                        to: place.flat(w.to),
                    })
                    .collect(),
                ceiling: around.ceiling,
            },
        )?;
        for corner in &mut found.corners {
            *corner = place.undo(*corner);
        }
        Ok(found)
    }

    /// Everything between the floor and the lamps, seen from above, in the world
    /// of the newest piece. For drawings.
    pub fn from_above(&self, floor: f64) -> Vec<DVec2> {
        let (whole, place) = self.joined(floor);
        let points = compared(&whole, floor);
        points.into_iter().map(|(p, _)| place.undo(p)).collect()
    }

    /// All pieces that fit together, and where the newest one lies on them.
    fn joined(&self, floor: f64) -> (DepthMap, Placement) {
        if self.done.is_empty() {
            return (self.now.clone(), Placement::NONE);
        }
        let mut whole = DepthMap::new();
        for piece in &self.done {
            let place = *piece
                .place
                .get_or_init(|| lay(&whole, &piece.map, floor, piece.after_loss));
            join(&mut whole, &piece.map, place);
        }
        let place = lay(&whole, &self.now, floor, self.after_loss);
        if place.is_none() && self.now.len() > whole.len() {
            // Better a new start than a piece in the wrong place.
            return (self.now.clone(), Placement::NONE);
        }
        join(&mut whole, &self.now, place);
        (whole, place.unwrap_or(Placement::NONE))
    }
}

fn join(whole: &mut DepthMap, piece: &DepthMap, place: Option<Placement>) {
    match place {
        Some(place) => whole.absorb(piece, &place),
        None if piece.len() > whole.len() => *whole = piece.clone(),
        None => {}
    }
}

/// Seen from above, with how much each point can be trusted.
fn compared(map: &DepthMap, floor: f64) -> Vec<(DVec2, f64)> {
    let mut points: Vec<_> = map
        .points()
        .filter(|(p, _)| COMPARED_M.contains(&(p.y - floor)))
        .map(|(p, trust)| (DVec2::new(p.x, p.z), trust))
        .collect();
    // The same scan always gives the same room.
    points.sort_by(|a, b| a.0.x.total_cmp(&b.0.x).then(a.0.y.total_cmp(&b.0.y)));
    points
}

/// How near each square is to something known, from 0 to 1.
struct Field {
    size: f64,
    near: FixedMap<[i16; 2], f32>,
}

impl Field {
    fn new(points: &[(DVec2, f64)], size: f64, blur: f64) -> Self {
        // Squares with a single stray point do not count.
        let mut trust: FixedMap<[i16; 2], f64> = FixedMap::default();
        for (p, t) in points {
            *trust.entry(square(*p, size)).or_default() += t;
        }
        let reach = (2.0 * blur / size).ceil() as i16;
        let mut near: FixedMap<[i16; 2], f32> = FixedMap::default();
        for (key, trust) in trust {
            let weight = trust.min(1.0);
            if weight < 0.1 {
                continue;
            }
            for dx in -reach..=reach {
                for dz in -reach..=reach {
                    let away = f64::from(dx).hypot(f64::from(dz)) * size;
                    let value = (weight * (-away * away / (2.0 * blur * blur)).exp()) as f32;
                    let key = [key[0].saturating_add(dx), key[1].saturating_add(dz)];
                    let known = near.entry(key).or_default();
                    *known = known.max(value);
                }
            }
        }
        Self { size, near }
    }

    /// The share of `points` that lies on something known.
    fn score(&self, points: &[(DVec2, f64)], place: &Placement) -> f64 {
        let turn = DVec2::from_angle(place.turn);
        let (mut sum, mut all) = (0.0, 0.0);
        for (p, trust) in points {
            let at = square(turn.rotate(*p) + place.shift, self.size);
            sum += trust * f64::from(self.near.get(&at).copied().unwrap_or(0.0));
            all += trust;
        }
        sum / f64::max(all, 1e-9)
    }
}

fn square(p: DVec2, size: f64) -> [i16; 2] {
    let side = |v: f64| (v / size).floor().clamp(-30_000.0, 30_000.0) as i16;
    [side(p.x), side(p.y)]
}

/// Finds where `piece` lies on `whole`. None when nothing fits well enough.
fn lay(whole: &DepthMap, piece: &DepthMap, floor: f64, after_loss: bool) -> Option<Placement> {
    if whole.is_empty() {
        return Some(Placement::NONE);
    }
    // A jump leaves the piece almost where it belongs.
    let known = compared(whole, floor);
    let new = compared(piece, floor);
    if new.len() < MIN_POINTS || known.len() < MIN_POINTS {
        return None;
    }
    let step = (new.len() / 500).max(1);
    let few: Vec<_> = new.iter().step_by(step).copied().collect();
    let (far, turned) = if after_loss { (1.5, 0.6) } else { (1.2, 0.45) };

    let mut middle = new.iter().map(|(p, _)| *p).sum::<DVec2>() / new.len() as f64;
    if !middle.is_finite() {
        middle = DVec2::ZERO;
    }
    // Turning around its own middle keeps turn and shift apart.
    let around = |turn: f64, move_by: DVec2| Placement {
        turn,
        shift: middle + move_by - DVec2::from_angle(turn).rotate(middle),
    };
    let mut best = (0.0, DVec2::ZERO);
    let mut score = 0.0;
    let mut window = (far, turned);
    for (size, blur, steps) in [(0.1, 0.16, 9), (0.05, 0.08, 4), (0.03, 0.04, 4)] {
        let field = Field::new(&known, size, blur);
        let (centre, reach) = (best, window);
        score = field.score(&few, &around(centre.0, centre.1));
        for t in -steps..=steps {
            let turn = centre.0 + reach.1 * f64::from(t) / f64::from(steps);
            for x in -steps..=steps {
                for z in -steps..=steps {
                    let by = DVec2::new(f64::from(x), f64::from(z)) * reach.0 / f64::from(steps);
                    let found = field.score(&few, &around(turn, centre.1 + by));
                    if found > score + 1e-9 {
                        (score, best) = (found, (turn, centre.1 + by));
                    }
                }
            }
        }
        window = (
            reach.0 / f64::from(steps) * 1.2,
            reach.1 / f64::from(steps) * 1.2,
        );
    }
    let place = around(best.0, best.1);
    let field = Field::new(&known, SAME_M / 2.0, SAME_M);
    let share = field.score(&new, &place);
    // Not worth moving for a little: small pieces fit in many places.
    let stay = field.score(&new, &Placement::NONE);
    if !after_loss && stay > MIN_SHARE && share < stay + WORTH_MOVING {
        return Some(Placement::NONE);
    }
    if share < MIN_SHARE || score <= 0.0 {
        return None;
    }
    Some(place)
}
