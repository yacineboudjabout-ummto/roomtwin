use std::{collections::VecDeque, fmt};

use geometry::{RoomError, RoomShape, TYPED_M, Winding, winding};
use glam::{DVec2, DVec3};
use reconstruct::{Found, Surroundings, WallPlane};

use crate::{
    frame::{Frame, Plane, Ray, Tracking, Upright},
    record::{Event, Recorder},
    refine::straighten,
};

/// How far a steady hand is off, in radians: 0.4 degrees. Design assumption,
/// to be checked against real rooms.
const AIM_ERROR: f64 = 0.007;

/// How far the found floor may be off, in metres. Design assumption.
const FLOOR_ERROR_M: f64 = 0.01;

/// How far the phone's idea of a metre may be off before calibration. The
/// target of the specification for scans, not a measured value.
const SCALE_ERROR: f64 = 0.03;

/// How far a ceiling seen in depth images may be off, in metres. Design
/// assumption.
const DEPTH_CEILING_M: f64 = 0.03;

/// A mark less certain than this is refused, in metres. About 5 m away. Its
/// margin is shown, so the user decides whether to step closer.
const WORST_CORNER_M: f64 = 0.12;

/// Smaller level surfaces are noise.
const MIN_FLOOR_M2: f64 = 0.3;

/// Surfaces smaller than this share of the largest one are not the floor.
const FLOOR_SHARE: f64 = 0.1;

/// False surfaces, such as reflections, appear this close below the real floor,
/// in metres. Beds and tables are further above it.
const FALSE_FLOOR_M: f64 = 0.2;

/// The camera is held at least this far above the floor.
const MIN_CAMERA_HEIGHT_M: f64 = 0.5;

/// Aiming this close to the first corner closes the room.
const CLOSE_WITHIN_M: f64 = 0.2;

/// Two corners cannot be closer than this.
const MIN_WALL_M: f64 = 0.1;

/// The line of sight must pass this close to the line above a corner.
const ABOVE_CORNER_M: f64 = 0.15;

/// A ceiling lower than this is a wrong aim.
const MIN_CEILING_M: f64 = 1.5;

/// A ceiling higher than this too. Homes have none, and halls are typed.
const MAX_CEILING_M: f64 = 6.0;

/// A surface overhead must be this large to be the ceiling, and not the top of a
/// door, in square metres. Design assumption.
const CEILING_M2: f64 = 1.5;

/// How far a ceiling that the phone found may be off, in metres. Design
/// assumption.
const FOUND_CEILING_M: f64 = 0.03;

/// A mark is the average over this long, in seconds.
const STEADY_S: f64 = 0.3;

/// Pressing the button shakes the phone, so a mark may use the steadiest
/// moment of this long before it, in seconds...
const BEFORE_PRESS_S: f64 = 0.4;

/// ...as long as the phone still points nearly the same way, in radians.
const STILL_AIMED: f64 = 0.05;

/// A new instruction must hold this long before it replaces the last one.
const HINT_S: f64 = 0.15;

/// The one thing the user should do now.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[allow(missing_docs)] // The names say it all.
pub enum Hint {
    MoveSlowly,
    SlowDown,
    TooDark,
    TooPlain,
    Lost,
    FindFloor,
    PointAtFloor,
    StepCloser,
    HoldStill,
    MarkCorner,
    CloseRoom,
    PointAtCeiling,
    AimAboveCorner,
    MarkCeiling,
    Finished,
}

/// Where a corner would be if it were marked now.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Aim {
    /// On the floor.
    pub point: DVec3,
    /// How far it may be off, in metres.
    pub uncertainty: f64,
    /// Marking now would close the room.
    pub closes: bool,
    /// Length of the wall from the last corner to here.
    pub wall: Option<f64>,
    /// How far that length may be off, in metres. Zero without a wall.
    pub wall_uncertainty: f64,
}

/// Where the ceiling would be if it were marked now.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CeilingAim {
    /// The place on the floor right below it.
    pub foot: DVec3,
    /// Above the floor, in metres.
    pub height: f64,
    /// How far it may be off, in metres.
    pub uncertainty: f64,
}

/// What to show for one camera image.
#[derive(Debug, Clone, PartialEq)]
pub struct View {
    /// One instruction at a time.
    pub hint: Hint,
    /// Set while corners are being marked and the floor is in view.
    pub aim: Option<Aim>,
    /// Set while the ceiling is being measured.
    pub ceiling: Option<CeilingAim>,
    /// Marked corners, corrected by the phone.
    pub corners: Vec<DVec3>,
    /// The outline is complete.
    pub closed: bool,
    /// Height of the floor in the phone's world.
    pub floor: Option<f64>,
    /// The phone lost its way after the outline was complete and counts from
    /// somewhere else now. The room is safe, but `corners` cannot be drawn.
    pub is_elsewhere: bool,
}

/// What a mark did.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Marked {
    /// A new corner. The phone should anchor it under this id.
    Corner {
        /// Identifies the corner.
        id: u32,
        /// Where to put the anchor.
        at: DVec3,
    },
    /// The outline is complete.
    Closed,
    /// The ceiling is measured, in metres above the floor.
    Ceiling {
        /// Height above the floor.
        height: f64,
    },
}

/// Why a mark was not accepted.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[allow(missing_docs)]
pub enum Refusal {
    NotTracking,
    NoFloor,
    NotOnFloor,
    Moving,
    TooFar,
    TooClose,
    NotAboveCorner,
    /// The outline would not be a room.
    Room(RoomError),
    /// There is nothing left to mark.
    Finished,
}

/// Why there is no result yet.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ScanError {
    /// The outline is open.
    NotClosed,
    /// The ceiling was neither measured nor typed.
    NoCeiling,
    /// It is not a room.
    Room(RoomError),
}

impl fmt::Display for ScanError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::NotClosed => write!(f, "the outline is not closed"),
            Self::NoCeiling => write!(f, "the ceiling height is not known"),
            Self::Room(error) => error.fmt(f),
        }
    }
}

impl std::error::Error for ScanError {}

/// A measured room. The first corner is at the origin and the first wall runs
/// along x. Corners are counter-clockwise.
#[derive(Debug, Clone, PartialEq)]
pub struct ScannedRoom {
    /// Floor corners.
    pub corners: Vec<DVec2>,
    /// Error of the least certain corner, in metres.
    pub corner_uncertainty: f64,
    /// Relative error of all lengths together.
    pub scale_uncertainty: f64,
    /// Metres.
    pub ceiling_height: f64,
    /// Metres.
    pub ceiling_uncertainty: f64,
}

impl ScannedRoom {
    /// A room found in depth images, in its own axes. A typed ceiling height
    /// replaces a measured one. Its walls keep their order.
    pub fn from_depth(found: &Found, typed_ceiling: Option<f64>) -> Result<Self, ScanError> {
        let (height, uncertainty) = match (typed_ceiling, found.ceiling) {
            (Some(typed), _) => (typed, TYPED_M),
            (None, Some(seen)) => (seen, DEPTH_CEILING_M.hypot(found.scale_uncertainty * seen)),
            (None, None) => return Err(ScanError::NoCeiling),
        };
        let shape = RoomShape {
            corners: from_first_corner(&found.corners),
            ceiling_height: height,
            openings: Vec::new(),
        };
        shape.check().map_err(ScanError::Room)?;
        Ok(Self {
            corners: shape.corners,
            corner_uncertainty: found.corner_uncertainty,
            scale_uncertainty: found.scale_uncertainty,
            ceiling_height: height,
            ceiling_uncertainty: uncertainty,
        })
    }

    /// Makes corners square where the marks cannot tell them from square ones.
    /// A room that is out of square by more than its error is left alone.
    #[must_use]
    pub fn straightened(self) -> Self {
        // Two errors: about 95% of marks are closer than that.
        let corners = straighten(&self.corners, 2.0 * self.corner_uncertainty);
        let corners = from_first_corner(&corners);
        let shape = RoomShape {
            corners,
            ceiling_height: self.ceiling_height,
            openings: Vec::new(),
        };
        match shape.check() {
            Ok(()) => Self {
                corners: shape.corners,
                ..self
            },
            Err(_) => self,
        }
    }
}

/// The same outline with its first corner at the origin and its first wall
/// along x.
fn from_first_corner(corners: &[DVec2]) -> Vec<DVec2> {
    let first = corners.first().copied().unwrap_or_default();
    let along = corners.get(1).map_or(DVec2::X, |c| *c - first);
    let along = along.normalize_or(DVec2::X);
    let turn = DVec2::new(along.x, -along.y);
    corners.iter().map(|c| turn.rotate(*c - first)).collect()
}

/// A marked corner. The line of sight is kept, so the corner can be worked out
/// again when the floor turns out to be lower.
#[derive(Debug, Clone, Copy)]
struct Corner {
    id: u32,
    ray: Ray,
    /// Where it was when it was marked, and how far its anchor moved since.
    anchored: DVec3,
    moved: DVec3,
    /// Where the phone first reported its anchor.
    first_seen: Option<DVec3>,
    uncertainty: f64,
}

#[derive(Debug, Clone, Copy)]
struct Ceiling {
    height: f64,
    uncertainty: f64,
}

/// Turns what the phone sees into a room, one mark at a time.
#[derive(Debug)]
pub struct TapScan {
    corners: Vec<Corner>,
    closed: bool,
    ceiling: Option<Ceiling>,
    floor: Option<Plane>,
    tracking: Tracking,
    /// Recent lines of sight with their time, oldest first.
    recent: VecDeque<(f64, Ray)>,
    latest: Option<Ray>,
    next_id: u32,
    shown: Option<Hint>,
    /// An instruction waiting to be shown, and since when.
    waiting: Option<(Hint, f64)>,
    recorder: Option<Recorder>,
    uprights: Vec<Upright>,
    /// The largest surface that faces down, high above the floor.
    overhead: Option<Plane>,
    /// The marked corners, once the phone counts from somewhere else.
    kept: Option<Vec<DVec3>>,
    /// The user took back a ceiling, so only a mark counts.
    wants_mark: bool,
}

impl TapScan {
    /// Starts an empty scan. With `record`, everything it is told is kept for
    /// [`Self::take_recording`].
    pub fn new(record: bool) -> Self {
        Self {
            corners: Vec::new(),
            closed: false,
            ceiling: None,
            floor: None,
            tracking: Tracking::Starting,
            recent: VecDeque::new(),
            latest: None,
            next_id: 1,
            shown: None,
            waiting: None,
            recorder: record.then(Recorder::default),
            uprights: Vec::new(),
            overhead: None,
            kept: None,
            wants_mark: false,
        }
    }

    /// Number of corners marked so far.
    pub fn corner_count(&self) -> usize {
        self.corners.len()
    }

    /// What was recorded so far, and starts over. Empty when not recording.
    pub fn take_recording(&mut self) -> String {
        self.recorder
            .as_mut()
            .map(Recorder::take)
            .unwrap_or_default()
    }

    fn note(&mut self, event: impl FnOnce() -> Event) {
        if let Some(recorder) = &mut self.recorder {
            recorder.add(&event());
        }
    }

    /// Takes in one camera image and says what to show.
    pub fn on_frame(&mut self, frame: &Frame) -> View {
        self.note(|| Event::Frame(frame.clone()));
        if frame.tracking == Tracking::Good && self.closed {
            match (self.kept.is_some(), self.lost_the_corners(frame)) {
                (false, true) => self.start_elsewhere(),
                // The phone found its way back to the marks.
                (true, false) => self.return_to_marks(),
                _ => {}
            }
        }
        self.tracking = match frame.tracking {
            Tracking::Good if self.kept.is_none() && self.lost_the_corners(frame) => Tracking::Lost,
            tracking => tracking,
        };
        if self.tracking == Tracking::Good {
            self.find_floor(frame);
            self.look_around(frame);
            self.find_ceiling();
            for corner in &mut self.corners {
                // An anchor the phone gave up on keeps its last place.
                if let Some(anchor) = frame.anchors.iter().find(|a| a.id == corner.id) {
                    let first = *corner.first_seen.get_or_insert(anchor.position);
                    corner.moved = anchor.position - first;
                }
            }
            let ray = frame.ray();
            self.latest = Some(ray);
            self.recent.push_back((frame.time, ray));
            while self
                .recent
                .front()
                .is_some_and(|(time, _)| *time < frame.time - STEADY_S - BEFORE_PRESS_S)
            {
                self.recent.pop_front();
            }
        } else {
            self.recent.clear();
            self.latest = None;
        }
        let (now, aim, ceiling) = self.look();
        View {
            hint: self.settle(now, frame.time),
            aim,
            ceiling,
            corners: (0..self.corners.len()).map(|i| self.place(i)).collect(),
            closed: self.closed,
            floor: self.floor.map(|f| f.height),
            is_elsewhere: self.kept.is_some(),
        }
    }

    /// The largest surface near the lowest one. The lowest alone will not do:
    /// phones report small surfaces up to 12 cm below a shiny floor. The largest
    /// alone will not do either: it may be a bed.
    fn find_floor(&mut self, frame: &Frame) {
        let highest = frame.camera.position.y - MIN_CAMERA_HEIGHT_M;
        let level: Vec<_> = frame
            .planes
            .iter()
            .filter(|p| p.faces_up && p.area >= MIN_FLOOR_M2 && p.height < highest)
            .collect();
        let largest = level.iter().map(|p| p.area).fold(0.0, f64::max);
        let lowest = level
            .iter()
            .filter(|p| p.area >= largest * FLOOR_SHARE)
            .map(|p| p.height)
            .fold(f64::INFINITY, f64::min);
        let found = level
            .into_iter()
            .filter(|p| p.height >= lowest && p.height <= lowest + FALSE_FLOOR_M)
            .max_by(|a, b| a.area.total_cmp(&b.area));
        if let Some(found) = found {
            self.floor = Some(*found);
        }
    }

    fn look_around(&mut self, frame: &Frame) {
        self.uprights.clone_from(&frame.uprights);
        let Some(floor) = self.floor else { return };
        self.overhead = frame
            .planes
            .iter()
            .filter(|p| !p.faces_up && p.area >= MIN_FLOOR_M2)
            .filter(|p| p.height - floor.height > MIN_CEILING_M + 0.4)
            .max_by(|a, b| a.area.total_cmp(&b.area))
            .copied()
            .or(self.overhead);
    }

    /// What the phone found by itself, for [`reconstruct::find_room`]. None
    /// until there is a floor.
    pub fn surroundings(&self) -> Option<Surroundings> {
        Some(Surroundings {
            floor: self.floor?.height,
            walls: self
                .uprights
                .iter()
                .map(|u| WallPlane {
                    from: u.from,
                    to: u.to,
                })
                .collect(),
            ceiling: self.overhead.map(|p| p.height),
        })
    }

    /// The phone followed the corners before and now knows none of them. It
    /// calls that good tracking, but it is counting from somewhere else.
    fn lost_the_corners(&self, frame: &Frame) -> bool {
        let mut followed = self
            .corners
            .iter()
            .filter(|c| c.first_seen.is_some())
            .peekable();
        followed.peek().is_some() && followed.all(|c| frame.anchors.iter().all(|a| a.id != c.id))
    }

    /// The outline needs nothing more from the phone. Only the ceiling does, and
    /// that can be measured from any floor.
    fn start_elsewhere(&mut self) {
        self.kept = Some((0..self.corners.len()).map(|i| self.place(i)).collect());
        self.floor = None;
        self.overhead = None;
        self.recent.clear();
    }

    /// What was seen elsewhere counts from another height.
    fn return_to_marks(&mut self) {
        self.kept = None;
        self.floor = None;
        self.overhead = None;
        self.recent.clear();
    }

    /// Takes the ceiling the phone found by itself.
    fn find_ceiling(&mut self) {
        if !self.closed || self.ceiling.is_some() || self.wants_mark {
            return;
        }
        if let (Some(floor), Some(above)) = (self.floor, self.overhead)
            && above.area >= CEILING_M2
        {
            let height = above.height - floor.height;
            self.ceiling = Some(Ceiling {
                height,
                uncertainty: FOUND_CEILING_M
                    .hypot(FLOOR_ERROR_M)
                    .hypot(SCALE_ERROR * height),
            });
        }
    }

    /// Where a corner is now.
    fn place(&self, index: usize) -> DVec3 {
        if let Some(kept) = &self.kept {
            return kept[index];
        }
        let corner = &self.corners[index];
        let height = self.floor.map_or(corner.anchored.y, |f| f.height);
        let mut at = corner.ray.meets_level(height).unwrap_or(corner.anchored) + corner.moved;
        at.y = height;
        at
    }

    /// The best instruction right now, and what is being aimed at.
    fn look(&self) -> (Hint, Option<Aim>, Option<CeilingAim>) {
        let trouble = match self.tracking {
            Tracking::Good => None,
            Tracking::Starting => Some(Hint::MoveSlowly),
            Tracking::TooFast => Some(Hint::SlowDown),
            Tracking::TooDark => Some(Hint::TooDark),
            Tracking::TooPlain => Some(Hint::TooPlain),
            Tracking::Lost => Some(Hint::Lost),
        };
        if let Some(hint) = trouble {
            return (hint, None, None);
        }
        if self.closed {
            return self.look_up();
        }
        let aim = self.latest.and_then(|ray| self.aim_along(ray));
        let hint = match self.try_corner() {
            Ok((_, aim)) if aim.closes => Hint::CloseRoom,
            Ok(_) => Hint::MarkCorner,
            Err(Refusal::NoFloor) => Hint::FindFloor,
            Err(Refusal::NotOnFloor) => Hint::PointAtFloor,
            Err(Refusal::TooFar) => Hint::StepCloser,
            Err(Refusal::Moving) => Hint::HoldStill,
            // Standing on the last corner: go on to the next one.
            Err(_) => Hint::MarkCorner,
        };
        (hint, aim, None)
    }

    fn look_up(&self) -> (Hint, Option<Aim>, Option<CeilingAim>) {
        if self.ceiling.is_some() {
            return (Hint::Finished, None, None);
        }
        match self.try_ceiling() {
            Ok(aim) => (Hint::MarkCeiling, None, Some(aim)),
            Err(Refusal::Moving) => (Hint::HoldStill, None, None),
            Err(Refusal::NotAboveCorner) if self.latest.is_some_and(|ray| ray.along.y > 0.1) => {
                (Hint::AimAboveCorner, None, None)
            }
            Err(_) => (Hint::PointAtCeiling, None, None),
        }
    }

    /// Keeps instructions readable: a new one has to last before it is shown.
    fn settle(&mut self, now: Hint, time: f64) -> Hint {
        let Some(shown) = self.shown else {
            self.shown = Some(now);
            return now;
        };
        if now == shown {
            self.waiting = None;
            return shown;
        }
        match self.waiting {
            Some((hint, since)) if hint == now => {
                if time - since >= HINT_S {
                    self.shown = Some(now);
                    self.waiting = None;
                    return now;
                }
            }
            _ => self.waiting = Some((now, time)),
        }
        shown
    }

    fn aim_along(&self, ray: Ray) -> Option<Aim> {
        let floor = self.floor?;
        let point = ray.meets_level(floor.height)?;
        let up = ray.from.y - floor.height;
        let across = (point - ray.from).with_y(0.0).length();
        let sight = up.hypot(across);
        // Being off by an angle costs more along the line of sight, where it
        // meets the floor at a slant.
        let along = (AIM_ERROR * sight * sight / up).hypot(FLOOR_ERROR_M * across / up);
        let sideways = AIM_ERROR * sight;
        let count = self.corners.len();
        let closes = count >= 3 && self.place(0).distance(point) < CLOSE_WITHIN_M;
        let end = if closes { self.place(0) } else { point };
        let uncertainty = ((along * along + sideways * sideways) / 2.0).sqrt();
        let wall = (count > 0).then(|| self.place(count - 1).distance(end));
        let end_error = if closes {
            self.corners[0].uncertainty
        } else {
            uncertainty
        };
        Some(Aim {
            point: end,
            uncertainty,
            closes,
            wall,
            wall_uncertainty: wall.map_or(0.0, |length| {
                self.corners[count - 1]
                    .uncertainty
                    .hypot(end_error)
                    .hypot(SCALE_ERROR * length)
            }),
        })
    }

    /// The average line of sight over the steadiest moment just now, if the
    /// phone was held still long enough and has not left its target since.
    fn steady(&self) -> Option<Ray> {
        let now = self.recent.back()?.0;
        let latest = self.latest?;
        let mut best: Option<(f64, Ray)> = None;
        for (end, (time, _)) in self.recent.iter().enumerate().rev() {
            if *time < now - BEFORE_PRESS_S {
                break;
            }
            if let Some((wobble, ray)) = self.window_ending_at(end)
                && best.is_none_or(|(least, _)| wobble < least)
            {
                best = Some((wobble, ray));
            }
        }
        best.map(|(_, ray)| ray)
            .filter(|ray| ray.along.angle_between(latest.along) < STILL_AIMED)
    }

    /// The average over [`STEADY_S`], and how far the phone turned from it.
    /// None when it moved too much.
    fn window_ending_at(&self, end: usize) -> Option<(f64, Ray)> {
        let last = self.recent[end].0;
        let start = self
            .recent
            .partition_point(|(time, _)| *time < last - STEADY_S);
        let rays: Vec<_> = self.recent.range(start..=end).map(|(_, r)| *r).collect();
        if rays.len() < 4 || last - self.recent[start].0 < STEADY_S * 0.6 {
            return None;
        }
        let mean = Ray::mean(&rays)?;
        let wobble = rays
            .iter()
            .map(|ray| ray.along.angle_between(mean.along))
            .fold(0.0, f64::max);
        let still =
            wobble < AIM_ERROR * 1.5 && rays.iter().all(|ray| ray.from.distance(mean.from) < 0.04);
        still.then_some((wobble, mean))
    }

    fn try_corner(&self) -> Result<(Ray, Aim), Refusal> {
        if self.tracking != Tracking::Good {
            return Err(Refusal::NotTracking);
        }
        if self.floor.is_none() {
            return Err(Refusal::NoFloor);
        }
        let now = self.latest.and_then(|ray| self.aim_along(ray));
        let now = now.ok_or(Refusal::NotOnFloor)?;
        if now.uncertainty > WORST_CORNER_M && !now.closes {
            return Err(Refusal::TooFar);
        }
        let ray = self.steady().ok_or(Refusal::Moving)?;
        let aim = self.aim_along(ray).ok_or(Refusal::NotOnFloor)?;
        let too_close =
            (0..self.corners.len()).any(|i| self.place(i).distance(aim.point) < MIN_WALL_M);
        if too_close && !aim.closes {
            return Err(Refusal::TooClose);
        }
        Ok((ray, aim))
    }

    fn try_ceiling(&self) -> Result<CeilingAim, Refusal> {
        if self.tracking != Tracking::Good {
            return Err(Refusal::NotTracking);
        }
        let floor = self.floor.ok_or(Refusal::NoFloor)?.height;
        if self.latest.is_none_or(|ray| ray.along.y < 0.0) {
            return Err(Refusal::NotAboveCorner);
        }
        let ray = self.steady().ok_or(Refusal::Moving)?;
        if self.kept.is_some() {
            // There is no corner left to compare with.
            return Err(Refusal::NotAboveCorner);
        }
        let level = ray.along.with_y(0.0);
        let steepness = level.length();
        if steepness < 0.2 {
            // Almost straight up meets a wall only far above the room.
            return Err(Refusal::NotAboveCorner);
        }
        let (t, unsure) = self
            .above_a_corner(&ray, level)
            .or_else(|| self.above_a_wall(&ray, level))
            .ok_or(Refusal::NotAboveCorner)?;
        let at = ray.from + ray.along * t;
        let height = at.y - floor;
        if !(MIN_CEILING_M..=MAX_CEILING_M).contains(&height) {
            return Err(Refusal::NotAboveCorner);
        }
        let across = steepness * t;
        let aiming = AIM_ERROR * t * t / across.max(0.1);
        // A wall that stands a little further away is met a little higher up.
        let placing = unsure * ray.along.y / steepness;
        Ok(CeilingAim {
            foot: at.with_y(floor),
            height,
            uncertainty: aiming
                .hypot(placing)
                .hypot(FLOOR_ERROR_M)
                .hypot(SCALE_ERROR * height),
        })
    }

    /// How far along the line of sight a corner is passed, and how sure the
    /// corner is.
    fn above_a_corner(&self, ray: &Ray, level: DVec3) -> Option<(f64, f64)> {
        (0..self.corners.len())
            .filter_map(|corner| {
                let to = (self.place(corner) - ray.from).with_y(0.0);
                // Where the line of sight passes the line above the corner.
                let t = to.dot(level) / level.length_squared();
                let miss = (level * t - to).length();
                (t > 0.0 && miss < ABOVE_CORNER_M).then_some((corner, t, miss))
            })
            .min_by(|a, b| a.2.total_cmp(&b.2))
            .map(|(corner, t, _)| (t, self.corners[corner].uncertainty))
    }

    /// The same for the wall behind which nothing else of the room is.
    fn above_a_wall(&self, ray: &Ray, level: DVec3) -> Option<(f64, f64)> {
        let flat = |p: DVec3| DVec2::new(p.x, p.z);
        let (from, along) = (flat(ray.from), flat(level));
        let n = self.corners.len();
        (0..n)
            .filter_map(|i| {
                let next = (i + 1) % n;
                let (a, b) = (flat(self.place(i)), flat(self.place(next)));
                let wall = b - a;
                let cross = along.perp_dot(wall);
                if cross.abs() < 1e-9 {
                    return None;
                }
                let t = (a - from).perp_dot(wall) / cross;
                let share = (a - from).perp_dot(along) / cross;
                let unsure = self.corners[i]
                    .uncertainty
                    .max(self.corners[next].uncertainty);
                (t > 0.0 && (0.0..=1.0).contains(&share)).then_some((t, unsure))
            })
            .min_by(|a, b| a.0.total_cmp(&b.0))
    }

    /// Marks what the phone points at: a corner, the first corner again to
    /// close the room, and then the ceiling.
    pub fn mark(&mut self) -> Result<Marked, Refusal> {
        self.note(|| Event::Mark);
        if !self.closed {
            let (ray, aim) = self.try_corner()?;
            if aim.closes {
                self.shape(2.5).check().map_err(Refusal::Room)?;
                self.closed = true;
                return Ok(Marked::Closed);
            }
            let id = self.next_id;
            self.next_id += 1;
            self.corners.push(Corner {
                id,
                ray,
                anchored: aim.point,
                moved: DVec3::ZERO,
                first_seen: None,
                uncertainty: aim.uncertainty,
            });
            return Ok(Marked::Corner { id, at: aim.point });
        }
        if self.ceiling.is_some() {
            return Err(Refusal::Finished);
        }
        let aim = self.try_ceiling()?;
        self.ceiling = Some(Ceiling {
            height: aim.height,
            uncertainty: aim.uncertainty,
        });
        Ok(Marked::Ceiling { height: aim.height })
    }

    /// Takes back the last mark. Returns the id of a removed corner, whose
    /// anchor is no longer needed.
    pub fn undo(&mut self) -> Option<u32> {
        self.note(|| Event::Undo);
        if self.ceiling.take().is_some() {
            self.wants_mark = true;
            return None;
        }
        if self.closed {
            if self.kept.is_some() {
                // New marks would not fit the old ones.
                self.wants_mark = false;
                return None;
            }
            self.closed = false;
            self.wants_mark = false;
            return None;
        }
        self.corners.pop().map(|corner| corner.id)
    }

    /// The outline in the room's own axes.
    fn shape(&self, ceiling_height: f64) -> RoomShape {
        let mut corners: Vec<_> = (0..self.corners.len())
            .map(|i| {
                let p = self.place(i);
                DVec2::new(p.x, p.z)
            })
            .collect();
        if winding(&corners) == Ok(Winding::Clockwise) {
            // The other way round, still starting at the same corner.
            corners[1..].reverse();
        }
        RoomShape {
            corners: from_first_corner(&corners),
            ceiling_height,
            openings: Vec::new(),
        }
    }

    /// The finished room. A typed ceiling height replaces a measured one.
    pub fn result(&self, typed_ceiling: Option<f64>) -> Result<ScannedRoom, ScanError> {
        if !self.closed {
            return Err(ScanError::NotClosed);
        }
        let (height, uncertainty) = match (typed_ceiling, self.ceiling) {
            (Some(typed), _) => (typed, TYPED_M),
            (None, Some(c)) => (c.height, c.uncertainty),
            (None, None) => return Err(ScanError::NoCeiling),
        };
        let shape = self.shape(height);
        shape.check().map_err(ScanError::Room)?;
        Ok(ScannedRoom {
            corners: shape.corners,
            corner_uncertainty: self
                .corners
                .iter()
                .map(|c| c.uncertainty)
                .fold(0.0, f64::max),
            scale_uncertainty: SCALE_ERROR,
            ceiling_height: height,
            ceiling_uncertainty: uncertainty,
        })
    }
}
