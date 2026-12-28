//! Writes a room with one item of every kind, to look at or to check:
//! `cargo run -p export --example sample -- room.glb`
#![allow(clippy::unwrap_used)]

use export::{Material, Palette, room_glb};
use furniture::{Item, Size};
use geometry::{RoomShape, WallOpening};
use glam::DVec3;

fn main() {
    let path = std::env::args().nth(1).unwrap();
    let mut room = RoomShape::rectangle(12.0, 10.0, 2.5);
    room.openings.push(WallOpening {
        wall: 0,
        offset: 1.2,
        width: 1.6,
        height: 1.2,
        sill: 0.9,
    });
    let items: Vec<_> = furniture::ALL_KINDS
        .into_iter()
        .enumerate()
        .map(|(i, kind)| {
            let item = Item {
                kind,
                size: Size {
                    width: 1.2,
                    depth: 0.6,
                    height: 0.8,
                },
                position: DVec3::new((i % 6) as f64 * 1.8 + 1.0, 0.0, (i / 6) as f64 * 1.8 + 1.0),
                rotation: i as f64 * 0.3,
                locked: false,
            };
            (item, format!("{kind:?}"))
        })
        .collect();
    let palette = Palette {
        floor: Material::matt([0.4, 0.3, 0.2]),
        walls: Material::matt([0.8, 0.8, 0.8]),
        base: Material::matt([0.1, 0.1, 0.1]),
        roles: [
            Material::matt([0.2, 0.2, 0.2]),
            Material::matt([0.5, 0.3, 0.2]),
            Material::matt([0.3, 0.4, 0.5]),
            Material::matt([0.0, 0.0, 0.0]),
            Material::matt([0.1, 0.4, 0.1]),
            Material::matt([1.0, 0.8, 0.5]),
        ],
    };
    std::fs::write(path, room_glb(&room, &items, &palette).unwrap()).unwrap();
}
