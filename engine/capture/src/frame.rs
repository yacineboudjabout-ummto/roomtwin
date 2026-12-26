use glam::{DQuat, DVec2, DVec3};
use serde::{Deserialize, Serialize};

/// How well the phone knows where it is.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum Tracking {
    /// Everything works.
    Good,
    /// Just started and still looking around.
    Starting,
    /// Moved too fast.
    TooFast,
    /// Not enough light.
    TooDark,
    /// Nothing to hold on to, such as a blank wall.
    TooPlain,
    /// Lost for another reason.
    Lost,
}

/// Where the camera is. It looks along its own negative z axis, with y up.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct CameraPose {
    /// Position.
    pub position: DVec3,
    /// Turns the camera's axes into the world's.
    pub rotation: DQuat,
}

/// A flat level surface the phone has found.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Plane {
    /// Stays the same while the surface is known.
    pub id: u64,
    /// True for floors and tables, false for ceilings.
    pub faces_up: bool,
    /// Its y coordinate.
    pub height: f64,
    /// Known area in square metres.
    pub area: f64,
}

/// An upright flat surface the phone has found, seen from above.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Upright {
    /// One end, as x and z.
    pub from: DVec2,
    /// The other end.
    pub to: DVec2,
}

/// A marked place that the phone keeps correcting as it learns more.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Anchor {
    /// Given by [`crate::Marked::Corner`].
    pub id: u32,
    /// Where it is now.
    pub position: DVec3,
}

/// Everything the phone reports about one camera image. Never the image.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Frame {
    /// Seconds. Only differences matter.
    pub time: f64,
    /// Whether the rest can be trusted.
    pub tracking: Tracking,
    /// The camera.
    pub camera: CameraPose,
    /// Where the middle of the screen is, one metre in front of the camera.
    /// Close to zero, but lenses are not mounted perfectly.
    pub centre: DVec2,
    /// Level surfaces.
    pub planes: Vec<Plane>,
    /// Current places of the marks.
    pub anchors: Vec<Anchor>,
    /// Upright surfaces. Recordings from before Phase 5 have none.
    #[serde(default)]
    pub uprights: Vec<Upright>,
}

/// A line of sight.
#[derive(Debug, Clone, Copy, PartialEq)]
pub(crate) struct Ray {
    pub(crate) from: DVec3,
    /// Length 1.
    pub(crate) along: DVec3,
}

impl Frame {
    /// The line through the middle of the screen.
    pub(crate) fn ray(&self) -> Ray {
        let forward = DVec3::new(self.centre.x, self.centre.y, -1.0);
        Ray {
            from: self.camera.position,
            along: (self.camera.rotation * forward).normalize(),
        }
    }
}

impl Ray {
    /// Where it meets a level surface below it.
    pub(crate) fn meets_level(&self, height: f64) -> Option<DVec3> {
        // Almost level lines meet the floor far outside any room.
        if self.along.y > -0.05 {
            return None;
        }
        let distance = (height - self.from.y) / self.along.y;
        (distance > 0.0).then(|| self.from + self.along * distance)
    }

    /// The average of several lines of sight.
    pub(crate) fn mean(rays: &[Self]) -> Option<Self> {
        let along = rays
            .iter()
            .map(|r| r.along)
            .sum::<DVec3>()
            .try_normalize()?;
        let from = rays.iter().map(|r| r.from).sum::<DVec3>() / rays.len() as f64;
        Some(Self { from, along })
    }
}
