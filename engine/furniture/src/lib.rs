//! Furniture: what it looks like, whether it fits, and where it can stand.
//!
//! An item's own axes are x to its right, y up and z towards its front, with
//! the origin in the middle of its footprint on the floor. It is turned around
//! y, counter-clockwise seen from above.

mod delivery;
mod fit;
mod item;
mod kind;
mod mesh;
mod model;
mod place;

pub use delivery::{DeliveryReport, check_delivery};
pub use fit::{Axis, FitReport, Gap, Obstacle, Overlap, Verdict, check_fit};
pub use item::{Accuracy, DoorSwing, Item, Screen, is_shaded, pick_item, screen_of};
pub use kind::{ALL_KINDS, ItemKind, Mount};
pub use mesh::{item_drawing, item_meshes};
pub use model::{Part, Role, Shape, Size, drawing_order, monitor_panel, parts};
pub use place::{Added, Placed, add_item, place_item, remove_item, resize_item, turn_item};
