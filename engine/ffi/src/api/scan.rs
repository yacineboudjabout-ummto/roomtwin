//! Measuring a room by marking its corners. Called for every camera image, and
//! fast enough for the UI thread.

use std::sync::{Arc, Mutex};

use capture::{
    Anchor, Calibration, CameraPose, Frame, Hint, Marked, Plane, Refusal, ScannedRoom, TapScan,
    Tracking, Upright,
};
use flutter_rust_bridge::frb;
use geometry::{RoomShape, TYPED_M};
use glam::{DQuat, DVec2, DVec3};
use reconstruct::{Found, Pieces, Surroundings, WallFound};

use crate::depth::{self, DepthStore, lock};

use super::{
    failure::{EngineFailure, EngineProblem},
    outline::FloorPoint,
    room::EngineRoom,
};

/// How well the phone knows where it is.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ScanTracking {
    Good,
    Starting,
    TooFast,
    TooDark,
    TooPlain,
    Lost,
}

/// A place in the phone's own world, in metres. Y points up.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanPoint {
    pub x: f64,
    pub y: f64,
    pub z: f64,
}

/// The camera looks along its own negative z axis, with y up. The rotation is
/// a quaternion.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanCamera {
    pub position: ScanPoint,
    pub qx: f64,
    pub qy: f64,
    pub qz: f64,
    pub qw: f64,
    /// Where the middle of the screen is, one metre in front of the camera.
    pub centre_x: f64,
    pub centre_y: f64,
}

/// A level surface.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanPlane {
    pub id: i64,
    pub faces_up: bool,
    pub height: f64,
    pub area: f64,
}

/// An upright flat surface, from one end to the other.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanUpright {
    pub from: FloorPoint,
    pub to: FloorPoint,
}

/// A marked place, kept up to date by the phone.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanAnchor {
    pub id: u32,
    pub position: ScanPoint,
}

/// What the phone reports about one camera image. Never the image.
#[derive(Debug, Clone, PartialEq)]
pub struct ScanReport {
    pub seconds: f64,
    pub tracking: ScanTracking,
    pub camera: ScanCamera,
    pub planes: Vec<ScanPlane>,
    pub anchors: Vec<ScanAnchor>,
    pub uprights: Vec<ScanUpright>,
}

/// The one thing to do now.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ScanHint {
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
pub struct ScanAim {
    pub point: ScanPoint,
    pub uncertainty: f64,
    pub closes: bool,
    /// Length of the wall from the last corner to here.
    pub wall: Option<f64>,
    /// How far that length may be off.
    pub wall_uncertainty: f64,
}

/// Where the ceiling would be if it were marked now.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanCeiling {
    /// The place on the floor right below it.
    pub foot: ScanPoint,
    pub height: f64,
    pub uncertainty: f64,
}

/// What to show for one camera image.
#[derive(Debug, Clone, PartialEq)]
pub struct ScanView {
    pub hint: ScanHint,
    pub aim: Option<ScanAim>,
    pub ceiling: Option<ScanCeiling>,
    pub corners: Vec<ScanPoint>,
    pub closed: bool,
    pub floor: Option<f64>,
    /// The phone counts from somewhere else since the outline was complete, so
    /// `corners` cannot be drawn on the camera picture.
    pub is_elsewhere: bool,
}

/// Why a mark was not accepted.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ScanRefusal {
    NotTracking,
    NoFloor,
    NotOnFloor,
    Moving,
    TooFar,
    TooClose,
    NotAboveCorner,
    /// See [`ScanMark::problem`].
    NotARoom,
    Finished,
}

/// What a mark did. It worked when `refusal` is null.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ScanMark {
    pub refusal: Option<ScanRefusal>,
    /// What is wrong with the outline.
    pub problem: Option<EngineProblem>,
    /// Set for a new corner. The phone must keep track of this place.
    pub anchor: Option<ScanAnchor>,
}

/// A measured room and how far its numbers may be off.
#[derive(Debug, Clone, PartialEq)]
pub struct MeasuredRoom {
    pub room: EngineRoom,
    /// Metres, for each corner.
    pub corner_uncertainty: f64,
    /// Share of every length.
    pub scale_uncertainty: f64,
    /// Metres.
    pub ceiling_uncertainty: f64,
}

/// A scan in progress.
#[frb(opaque)]
pub struct RoomScan {
    scan: TapScan,
    depth: Arc<Mutex<DepthStore>>,
    depth_id: i64,
}

impl Drop for RoomScan {
    fn drop(&mut self) {
        lock(&self.depth).save();
        depth::close(self.depth_id);
    }
}

/// Everything seen at one moment, to look for the room in the background.
#[frb(opaque)]
pub struct DepthSnapshot {
    seen: Pieces,
    around: Surroundings,
}

/// One side of a room found in depth images, in the phone's own world.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FoundWall {
    /// Where it starts, on the floor.
    pub from: ScanPoint,
    /// Not seen well enough, so its place is a guess.
    pub guessed: bool,
}

/// A room found in depth images.
#[derive(Debug, Clone, PartialEq)]
pub struct FoundRoom {
    pub walls: Vec<FoundWall>,
    /// Above the floor. Null when it was not seen.
    pub ceiling: Option<f64>,
    pub corner_uncertainty: f64,
    pub scale_uncertainty: f64,
}

/// Looks for the room. Takes a moment, so it runs on another thread.
pub fn find_room(snapshot: &DepthSnapshot) -> Result<FoundRoom, EngineFailure> {
    let floor = snapshot.around.floor;
    let found = snapshot.seen.find_room(&snapshot.around)?;
    Ok(FoundRoom {
        walls: found
            .corners
            .iter()
            .zip(&found.walls)
            .map(|(corner, wall)| FoundWall {
                from: ScanPoint {
                    x: corner.x,
                    y: floor,
                    z: corner.y,
                },
                guessed: wall.is_weak(),
            })
            .collect(),
        ceiling: found.ceiling,
        corner_uncertainty: found.corner_uncertainty,
        scale_uncertainty: found.scale_uncertainty,
    })
}

/// The found room in its own axes. Its walls keep their order. A typed ceiling
/// height replaces a measured one.
#[frb(sync)]
pub fn measure_found_room(
    found: FoundRoom,
    typed_ceiling: Option<f64>,
) -> Result<MeasuredRoom, EngineFailure> {
    let corners: Vec<_> = found
        .walls
        .iter()
        .map(|wall| DVec2::new(wall.from.x, wall.from.z))
        .collect();
    let found = Found {
        walls: vec![WallFound { seen: 1.0 }; corners.len()],
        corners,
        ceiling: found.ceiling,
        corner_uncertainty: found.corner_uncertainty,
        scale_uncertainty: found.scale_uncertainty,
    };
    Ok(ScannedRoom::from_depth(&found, typed_ceiling)?.into())
}

impl RoomScan {
    /// With `record`, everything the scan is told can be read back with
    /// `take_recording`. Depth images go to the file `depth_recording`.
    #[frb(sync)]
    pub fn new(record: bool, depth_recording: Option<String>) -> Self {
        let (depth_id, depth) = depth::open(DepthStore::new(depth_recording.as_deref()));
        Self {
            scan: TapScan::new(record),
            depth,
            depth_id,
        }
    }

    /// The number under which the camera hands in depth images.
    #[frb(sync, getter)]
    pub fn depth_id(&self) -> i64 {
        self.depth_id
    }

    /// Depth images used so far.
    #[frb(sync, getter)]
    pub fn depth_images(&self) -> u32 {
        lock(&self.depth).images
    }

    /// Why the depth recording ended early. Told only once.
    #[frb(sync)]
    pub fn take_recording_problem(&mut self) -> Option<String> {
        lock(&self.depth).recording_problem.take()
    }

    /// What was seen so far. Null until the floor is found.
    #[frb(sync)]
    pub fn snapshot(&self) -> Option<DepthSnapshot> {
        Some(DepthSnapshot {
            around: self.scan.surroundings()?,
            seen: lock(&self.depth).seen.clone(),
        })
    }

    /// Takes in one camera image and says what to show.
    #[frb(sync)]
    pub fn on_report(&mut self, report: ScanReport) -> ScanView {
        let view = self.scan.on_frame(&report.into());
        ScanView {
            hint: view.hint.into(),
            aim: view.aim.map(|a| ScanAim {
                point: a.point.into(),
                uncertainty: a.uncertainty,
                closes: a.closes,
                wall: a.wall,
                wall_uncertainty: a.wall_uncertainty,
            }),
            ceiling: view.ceiling.map(|c| ScanCeiling {
                foot: c.foot.into(),
                height: c.height,
                uncertainty: c.uncertainty,
            }),
            corners: view.corners.into_iter().map(Into::into).collect(),
            closed: view.closed,
            floor: view.floor,
            is_elsewhere: view.is_elsewhere,
        }
    }

    /// Marks what the phone points at.
    #[frb(sync)]
    pub fn mark(&mut self) -> ScanMark {
        let nothing = ScanMark {
            refusal: None,
            problem: None,
            anchor: None,
        };
        match self.scan.mark() {
            Ok(Marked::Corner { id, at }) => ScanMark {
                anchor: Some(ScanAnchor {
                    id,
                    position: at.into(),
                }),
                ..nothing
            },
            Ok(Marked::Closed | Marked::Ceiling { .. }) => nothing,
            Err(refusal) => ScanMark {
                refusal: Some(refusal.into()),
                problem: match refusal {
                    Refusal::Room(error) => Some(EngineFailure::from(error).problem),
                    _ => None,
                },
                ..nothing
            },
        }
    }

    /// Takes back the last mark. Returns the anchor that is no longer needed.
    #[frb(sync)]
    pub fn undo(&mut self) -> Option<u32> {
        self.scan.undo()
    }

    /// The finished room, made square where the marks allow it. A typed ceiling
    /// height replaces a measured one.
    #[frb(sync)]
    pub fn finish(&self, typed_ceiling: Option<f64>) -> Result<MeasuredRoom, EngineFailure> {
        Ok(self.scan.result(typed_ceiling)?.straightened().into())
    }

    /// What was recorded since the last call, one JSON value per line.
    #[frb(sync)]
    pub fn take_recording(&mut self) -> String {
        self.scan.take_recording()
    }
}

/// Scales a room so that one wall has the length a tape measure gave. What was
/// typed keeps its size: doors, windows, and the ceiling if `ceiling_typed`.
#[frb(sync)]
pub fn calibrate_room(
    measured: MeasuredRoom,
    ceiling_typed: bool,
    wall: u32,
    length: f64,
) -> Result<MeasuredRoom, EngineFailure> {
    let before = Calibration {
        corner_m: measured.corner_uncertainty,
        scale: measured.scale_uncertainty,
        ceiling_m: measured.ceiling_uncertainty,
        ceiling_typed,
        factor: 1.0,
    };
    let (room, after) = capture::calibrate(
        &measured.room.into(),
        before,
        wall as usize,
        length,
        TYPED_M,
    )?;
    Ok(MeasuredRoom {
        room: room.into(),
        corner_uncertainty: after.corner_m,
        scale_uncertainty: after.scale,
        ceiling_uncertainty: after.ceiling_m,
    })
}

impl From<ScannedRoom> for MeasuredRoom {
    fn from(room: ScannedRoom) -> Self {
        Self {
            room: RoomShape {
                corners: room.corners,
                ceiling_height: room.ceiling_height,
                openings: Vec::new(),
            }
            .into(),
            corner_uncertainty: room.corner_uncertainty,
            scale_uncertainty: room.scale_uncertainty,
            ceiling_uncertainty: room.ceiling_uncertainty,
        }
    }
}

impl From<DVec3> for ScanPoint {
    fn from(p: DVec3) -> Self {
        Self {
            x: p.x,
            y: p.y,
            z: p.z,
        }
    }
}

impl From<ScanPoint> for DVec3 {
    fn from(p: ScanPoint) -> Self {
        Self::new(p.x, p.y, p.z)
    }
}

impl From<ScanReport> for Frame {
    fn from(report: ScanReport) -> Self {
        let camera = report.camera;
        Self {
            time: report.seconds,
            tracking: match report.tracking {
                ScanTracking::Good => Tracking::Good,
                ScanTracking::Starting => Tracking::Starting,
                ScanTracking::TooFast => Tracking::TooFast,
                ScanTracking::TooDark => Tracking::TooDark,
                ScanTracking::TooPlain => Tracking::TooPlain,
                ScanTracking::Lost => Tracking::Lost,
            },
            camera: CameraPose {
                position: camera.position.into(),
                rotation: DQuat::from_xyzw(camera.qx, camera.qy, camera.qz, camera.qw),
            },
            centre: DVec2::new(camera.centre_x, camera.centre_y),
            planes: report
                .planes
                .into_iter()
                .map(|p| Plane {
                    id: p.id.cast_unsigned(),
                    faces_up: p.faces_up,
                    height: p.height,
                    area: p.area,
                })
                .collect(),
            anchors: report
                .anchors
                .into_iter()
                .map(|a| Anchor {
                    id: a.id,
                    position: a.position.into(),
                })
                .collect(),
            uprights: report
                .uprights
                .into_iter()
                .map(|u| Upright {
                    from: u.from.into(),
                    to: u.to.into(),
                })
                .collect(),
        }
    }
}

impl From<Hint> for ScanHint {
    fn from(hint: Hint) -> Self {
        match hint {
            Hint::MoveSlowly => Self::MoveSlowly,
            Hint::SlowDown => Self::SlowDown,
            Hint::TooDark => Self::TooDark,
            Hint::TooPlain => Self::TooPlain,
            Hint::Lost => Self::Lost,
            Hint::FindFloor => Self::FindFloor,
            Hint::PointAtFloor => Self::PointAtFloor,
            Hint::StepCloser => Self::StepCloser,
            Hint::HoldStill => Self::HoldStill,
            Hint::MarkCorner => Self::MarkCorner,
            Hint::CloseRoom => Self::CloseRoom,
            Hint::PointAtCeiling => Self::PointAtCeiling,
            Hint::AimAboveCorner => Self::AimAboveCorner,
            Hint::MarkCeiling => Self::MarkCeiling,
            Hint::Finished => Self::Finished,
        }
    }
}

impl From<Refusal> for ScanRefusal {
    fn from(refusal: Refusal) -> Self {
        match refusal {
            Refusal::NotTracking => Self::NotTracking,
            Refusal::NoFloor => Self::NoFloor,
            Refusal::NotOnFloor => Self::NotOnFloor,
            Refusal::Moving => Self::Moving,
            Refusal::TooFar => Self::TooFar,
            Refusal::TooClose => Self::TooClose,
            Refusal::NotAboveCorner => Self::NotAboveCorner,
            Refusal::Room(_) => Self::NotARoom,
            Refusal::Finished => Self::Finished,
        }
    }
}
