//! Shapes on the floor plane.
//!
//! A corner is a [`DVec2`] holding the world `x` and `z` coordinates in metres.
//! Y points up. "Counter-clockwise" means a positive [`signed_area`] in the
//! (x, z) plane. Seen from above, with z pointing towards the viewer, such an
//! outline looks clockwise.

mod outline;

pub use outline::{
    Measured, OutlineError, OutlineMeasurements, OutlineUncertainty, Winding, floor_area,
    measure_outline, signed_area, winding,
};
