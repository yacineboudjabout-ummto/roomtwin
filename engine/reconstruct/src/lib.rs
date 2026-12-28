//! Finds a room in depth images.
//!
//! While the user walks, [`DepthMap`] collects two things: the points where
//! surfaces are, and the space the camera looked through. [`find_room`] fits
//! wall lines to the points, lets them cut the floor into areas, and picks the
//! areas that belong to the room.
//!
//! Positions are metres in the phone's own world, with y up.

mod cells;
mod lines;
mod map;
mod pieces;
mod record;
mod room;

pub use map::{DepthImage, DepthMap};
pub use pieces::{Break, Continuity, Pieces};
pub use record::{DepthReader, DepthWriter, RecordedImage};
pub use room::{Found, NoRoom, Surroundings, WallFound, WallPlane, find_room};
