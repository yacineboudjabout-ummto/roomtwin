//! Measuring a room by pointing the phone at its corners.
//!
//! The phone reports where it is and which way it looks. A mark is the point
//! where the middle of the view meets the floor. Walls never have to be
//! recognised, so blank ones are no problem.
//!
//! Positions are metres in the phone's own world: y points up, and the floor
//! is wherever the phone finds it.

mod frame;
mod record;
mod refine;
mod scan;

pub use frame::{Anchor, CameraPose, Frame, Plane, Tracking};
pub use record::{Event, RecordingError, Replay, replay};
pub use refine::{Calibration, calibrate, straighten};
pub use scan::{
    Aim, CeilingAim, Hint, Marked, Refusal, ScanError, ScannedRoom, TYPED_M, TapScan, View,
};
