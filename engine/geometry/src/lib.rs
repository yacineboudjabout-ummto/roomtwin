//! Shapes on the floor plane, and the room built on them.
//!
//! A corner is a [`DVec2`] holding the world `x` and `z` coordinates in metres.
//! Y points up. "Counter-clockwise" means a positive [`signed_area`] in the
//! (x, z) plane. Seen from above, with z pointing towards the viewer, such an
//! outline looks clockwise.
//!
//! [`DVec2`]: glam::DVec2

mod mesh;
mod outline;
mod room;
mod triangulate;

pub use mesh::{Mesh, RoomMeshes, room_meshes};
pub use outline::{
    GUESSED_M, Measured, OutlineError, OutlineMeasurements, OutlineUncertainty, TYPED_M, Winding,
    floor_area, measure_outline, signed_area, winding,
};
pub use room::{RoomError, RoomShape, Snap, WallOpening, snap_corner};
pub use triangulate::triangulate;
