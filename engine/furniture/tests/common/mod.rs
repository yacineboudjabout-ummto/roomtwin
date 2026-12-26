#![allow(dead_code)]

use furniture::{Accuracy, DoorSwing, Item, ItemKind, Size};
use geometry::{RoomShape, WallOpening};
use glam::DVec3;

pub const QUARTER: f64 = std::f64::consts::FRAC_PI_2;

/// No error anywhere, so margins can be compared exactly.
pub const EXACT: Accuracy<'static> = Accuracy {
    corner_m: 0.0,
    scale: 0.0,
    ceiling_m: 0.0,
    item_m: 0.0,
    typed_walls: &[],
    guessed_walls: &[],
};

/// 4 m along x by 3 m along z, 2.5 m high.
pub fn room() -> RoomShape {
    RoomShape::rectangle(4.0, 3.0, 2.5)
}

pub fn item(kind: ItemKind, (w, d, h): (f64, f64, f64), (x, z): (f64, f64)) -> Item {
    Item {
        kind,
        size: Size {
            width: w,
            depth: d,
            height: h,
        },
        position: DVec3::new(x, 0.0, z),
        rotation: 0.0,
        locked: false,
    }
}

pub fn cube(size: (f64, f64, f64), at: (f64, f64)) -> Item {
    item(ItemKind::Custom, size, at)
}

pub fn turned(mut item: Item, rotation: f64) -> Item {
    item.rotation = rotation;
    item
}

pub fn raised(mut item: Item, y: f64) -> Item {
    item.position.y = y;
    item
}

pub fn door(wall: usize, offset: f64) -> WallOpening {
    WallOpening {
        wall,
        offset,
        width: 0.9,
        height: 2.05,
        sill: 0.0,
    }
}

pub fn window(wall: usize, offset: f64) -> WallOpening {
    WallOpening {
        wall,
        offset,
        width: 1.5,
        height: 1.2,
        sill: 0.9,
    }
}

pub fn swing(opening: usize, hinge_at_start: bool, inward: bool) -> DoorSwing {
    DoorSwing {
        opening,
        hinge_at_start,
        inward,
    }
}
