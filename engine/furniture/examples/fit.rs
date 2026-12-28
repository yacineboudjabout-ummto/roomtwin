//! Asks whether a shelf fits along a wall, before and after measuring the wall:
//! `cargo run -p furniture --example fit`

use furniture::{Accuracy, Item, ItemKind, Size, check_fit};
use geometry::RoomShape;
use glam::DVec3;

fn main() {
    let room = RoomShape::rectangle(3.1, 4.2, 2.5);
    let shelf = Item {
        kind: ItemKind::Bookcase,
        size: Size {
            width: 3.05,
            depth: 0.3,
            height: 1.9,
        },
        position: DVec3::new(1.55, 0.0, 0.16),
        rotation: 0.0,
        locked: false,
    };
    let scanned = Accuracy {
        corner_m: 0.02,
        scale: 0.03,
        ceiling_m: 0.05,
        item_m: 0.005,
        typed_walls: &[],
        guessed_walls: &[],
    };
    let measured = Accuracy {
        corner_m: 0.0,
        scale: 0.0,
        ..scanned
    };
    for (name, accuracy) in [("scanned ", scanned), ("measured", measured)] {
        let fit = check_fit(&room, &[], &[shelf], 0, accuracy);
        println!(
            "{name}: {:?}, {:.0} cm to spare, give or take {:.1} cm",
            fit.verdict,
            fit.margin * 100.0,
            fit.uncertainty * 100.0,
        );
    }
}
