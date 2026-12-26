//! Times a search for ten items, with sun and glare, and prints what it found.
//! `cargo run --release -p layout --example time`

use std::{sync::atomic::AtomicBool, time::Instant};

#[path = "../tests/common/mod.rs"]
mod common;

use common::{bedroom, item, on};
use furniture::ItemKind;
use layout::{SunPath, judge, suggest};
use sun::Place;

fn main() {
    let mut brief = bedroom();
    brief.room = geometry::RoomShape {
        openings: brief.room.openings.clone(),
        ..geometry::RoomShape::rectangle(4.8, 4.2, 2.5)
    };
    brief.items.extend([
        item(ItemKind::Bookcase, (0.8, 0.3, 1.9), (0.5, 3.0)),
        item(ItemKind::Drawers, (0.8, 0.45, 0.8), (1.6, 3.2)),
        item(ItemKind::Armchair, (0.8, 0.8, 0.8), (2.4, 2.6)),
        on(item(ItemKind::DeskLamp, (0.2, 0.2, 0.4), (3.9, 0.3)), 0.74),
    ]);
    let place = Place {
        latitude: 36.75,
        longitude: 3.06,
    };
    brief.sun = SunPath::new(place, std::f64::consts::PI, 2026).ok();
    println!("now: {:?}", judge(&brief, &brief.items));
    for seed in 0..std::env::args()
        .nth(1)
        .and_then(|n| n.parse().ok())
        .unwrap_or(5)
    {
        brief.seed = seed;
        let start = Instant::now();
        let found = suggest(&brief, &AtomicBool::new(false));
        println!("\nseed {seed}: {:.2?}", start.elapsed());
        for l in found.iter().flatten() {
            println!("{:?} {:.0?} {:.2?}", l.focus, l.scores, l.measures);
        }
        if let Err(why) = found {
            println!("{why:?}");
        }
    }
}
