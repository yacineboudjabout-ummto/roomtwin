use std::{collections::VecDeque, fmt};

use geometry::{OutlineError, RoomError, RoomShape, Winding, winding};
use glam::{DVec2, DVec3};

use crate::{
    frame::{Frame, Plane, Ray, Tracking},
    record::{Event, Recorder},
};

/// How far a steady hand is off, in radians: 0.4 degrees. Design assumption,
/// to be checked against real rooms.
const AIM_ERROR: f64 = 0.007;

/// How far the found floor may be off, in metres. Design assumption.
const FLOOR_ERROR_M: f64 = 0.01;

/// How far the phone's idea of a metre may be off before calibration. The
/// target of the specification for scans, not a measured value.
const SCALE_ERROR: f64 = 0.03;

/// How far a length read from a tape may be off, in metres.
pub const TYPED_M: f64 = 0.005;

/// A mark less certain than this is refused, in metres.
const WORST_CORNER_M: f64 = 0.05;

/// Smaller level surfaces are noise.
const MIN_FLOOR_M2: f64 = 0.3;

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

/// A mark is the average over this long, in seconds.
const STEADY_S: f64 = 0.3;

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
}

/// Where the ceiling would be if it were marked now.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CeilingAim {
    /// The corner it is above.
    pub corner: usize,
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

/// A marked corner. The line of sight is kept, so the corner can be worked out
/// again when the floor turns out to be lower.
#[derive(Debug, Clone, Copy)]
struct Corner {
    id: u32,
    ray: Ray,
    /// Where its anchor was put, and how far that has moved since.
    anchored: DVec3,
    moved: DVec3,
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
        self.tracking = frame.tracking;
        if frame.tracking == Tracking::Good {
            self.find_floor(frame);
            for corner in &mut self.corners {
                // An anchor the phone gave up on keeps its last place.
                if let Some(anchor) = frame.anchors.iter().find(|a| a.id == corner.id) {
                    corner.moved = anchor.position - corner.anchored;
                }
            }
            let ray = frame.ray();
            self.latest = Some(ray);
            self.recent.push_back((frame.time, ray));
            while self
                .recent
                .front()
                .is_some_and(|(time, _)| *time < frame.time - STEADY_S)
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
        }
    }

    /// The lowest large surface below the camera. Tables are higher.
    fn find_floor(&mut self, frame: &Frame) {
        let highest = frame.camera.position.y - MIN_CAMERA_HEIGHT_M;
        let found = frame
            .planes
            .iter()
            .filter(|p| p.faces_up && p.area >= MIN_FLOOR_M2 && p.height < highest)
            .min_by(|a, b| a.height.total_cmp(&b.height));
        if let Some(found) = found {
            self.floor = Some(*found);
        }
    }

    /// Where a corner is now.
    fn place(&self, index: usize) -> DVec3 {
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
        Some(Aim {
            point: end,
            uncertainty: ((along * along + sideways * sideways) / 2.0).sqrt(),
            closes,
            wall: (count > 0).then(|| self.place(count - 1).distance(end)),
        })
    }

    /// The average line of sight, if the phone was held still long enough.
    fn steady(&self) -> Option<Ray> {
        let first = self.recent.front()?.0;
        let last = self.recent.back()?.0;
        if self.recent.len() < 4 || last - first < STEADY_S * 0.6 {
            return None;
        }
        let rays: Vec<_> = self.recent.iter().map(|(_, ray)| *ray).collect();
        let mean = Ray::mean(&rays)?;
        let still = rays.iter().all(|ray| {
            ray.along.angle_between(mean.along) < AIM_ERROR * 1.5
                && ray.from.distance(mean.from) < 0.04
        });
        still.then_some(mean)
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
        let level = ray.along.with_y(0.0);
        let nearest = (0..self.corners.len())
            .filter_map(|corner| {
                let to = (self.place(corner) - ray.from).with_y(0.0);
                // Where the line of sight passes the line above the corner.
                let t = to.dot(level) / level.length_squared();
                let miss = (level * t - to).length();
                (t > 0.0 && miss < ABOVE_CORNER_M).then_some((corner, t, miss))
            })
            .min_by(|a, b| a.2.total_cmp(&b.2));
        let (corner, t, _) = nearest.ok_or(Refusal::NotAboveCorner)?;
        let height = ray.from.y + ray.along.y * t - floor;
        if height < MIN_CEILING_M {
            return Err(Refusal::NotAboveCorner);
        }
        let sight = t;
        let across = level.length() * t;
        let aiming = AIM_ERROR * sight * sight / across.max(0.1);
        Ok(CeilingAim {
            corner,
            height,
            uncertainty: aiming.hypot(FLOOR_ERROR_M),
        })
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
            return None;
        }
        if self.closed {
            self.closed = false;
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
        let first = corners.first().copied().unwrap_or_default();
        let along = corners.get(1).map_or(DVec2::X, |c| *c - first);
        let turn = along.normalize_or(DVec2::X).conjugate();
        RoomShape {
            corners: corners.iter().map(|c| turn.rotate(*c - first)).collect(),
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
            (None, Some(c)) => (c.height, c.uncertainty.hypot(SCALE_ERROR * c.height)),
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

impl From<OutlineError> for Refusal {
    fn from(error: OutlineError) -> Self {
        Self::Room(error.into())
    }
}

trait Conjugate {
    fn conjugate(self) -> Self;
}

impl Conjugate for DVec2 {
    /// The opposite turn, for a direction used as a rotation.
    fn conjugate(self) -> Self {
        DVec2::new(self.x, -self.y)
    }
}
