//! Rooms and furniture for layout tests, and an independent judge.
#![allow(dead_code, clippy::unwrap_used)]

use furniture::{Accuracy, DoorSwing, Item, ItemKind, Size, Verdict, check_fit};
use geometry::{RoomShape, WallOpening};
use glam::{DVec2, DVec3};
use layout::{Brief, Layout, Wishes};

pub const EXACT: Accuracy<'static> = Accuracy {
    corner_m: 0.0,
    scale: 0.0,
    ceiling_m: 0.0,
    item_m: 0.0,
    typed_walls: &[],
    guessed_walls: &[],
};

pub fn item(kind: ItemKind, (width, depth, height): (f64, f64, f64), at: (f64, f64)) -> Item {
    Item {
        kind,
        size: Size {
            width,
            depth,
            height,
        },
        position: DVec3::new(at.0, 0.0, at.1),
        rotation: 0.0,
        locked: false,
    }
}

/// 4.2 m by 3.6 m, a window at the top of the plan and a door at the bottom.
pub fn bedroom() -> Brief {
    let mut room = RoomShape::rectangle(4.2, 3.6, 2.5);
    room.openings = vec![
        WallOpening {
            wall: 0,
            offset: 1.3,
            width: 1.6,
            height: 1.2,
            sill: 0.9,
        },
        WallOpening {
            wall: 2,
            offset: 0.3,
            width: 0.9,
            height: 2.05,
            sill: 0.0,
        },
    ];
    Brief {
        room,
        doors: vec![DoorSwing {
            opening: 1,
            hinge_at_start: true,
            inward: true,
        }],
        windows: vec![0],
        items: vec![
            item(ItemKind::Bed, (1.6, 2.0, 0.5), (1.0, 1.1)),
            item(ItemKind::Desk, (1.4, 0.7, 0.74), (3.4, 0.4)),
            item(ItemKind::OfficeChair, (0.6, 0.6, 1.1), (3.4, 1.1)),
            on(item(ItemKind::Monitor, (0.6, 0.2, 0.48), (3.4, 0.2)), 0.74),
            item(ItemKind::Wardrobe, (1.2, 0.6, 2.0), (3.5, 2.6)),
            item(ItemKind::FloorPlant, (0.4, 0.4, 1.2), (2.5, 2.0)),
        ],
        sun: None,
        wishes: Wishes::default(),
        seed: 7,
    }
}

pub fn on(mut item: Item, height: f64) -> Item {
    item.position.y = height;
    item
}

/// Checks the rules with the fit engine, which knows nothing of the search.
pub fn assert_sound(brief: &Brief, layout: &Layout) {
    assert_eq!(layout.items.len(), brief.items.len());
    for (i, (before, after)) in brief.items.iter().zip(&layout.items).enumerate() {
        assert_eq!((before.kind, before.size), (after.kind, after.size));
        if before.locked {
            assert_eq!(before, after, "item {i} is locked");
        }
        let fit = check_fit(&brief.room, &brief.doors, &layout.items, i, EXACT);
        let what = format!("item {i}, {:?}, in {:#?}", after.kind, layout.items);
        assert_eq!(fit.overlap, None, "{what}");
        assert_ne!(fit.verdict, Verdict::TooBig, "{what}");
        assert_eq!(fit.blocks_door, None, "{what}");
        if after.position.y < 0.01 {
            assert_eq!(fit.covers_window, None, "{what}");
        }
        assert_eq!(fit.sticks_out, None, "{what}");
    }
    assert_can_walk(brief, layout);
}

/// Someone 50 cm wide walks from the door to everything they use. Written
/// without the engine's own search for ways.
fn assert_can_walk(brief: &Brief, layout: &Layout) {
    const CELL: f64 = 0.05;
    let room = &brief.room;
    let Some(door) = room.openings.iter().find(|o| o.sill == 0.0) else {
        return;
    };
    let (a, b) = room.wall(door.wall);
    let start = a
        + (b - a).normalize() * (door.offset + door.width / 2.0)
        + room.wall_inwards(door.wall) * 0.4;
    // Bounds are enough for all but corner desks, whose inside is open.
    let distance = |item: &Item, p: DVec2| {
        let (sin, cos) = item.rotation.sin_cos();
        let d = p - DVec2::new(item.position.x, item.position.z);
        let local = DVec2::new(d.x * cos - d.y * sin, d.x * sin + d.y * cos);
        let half = DVec2::new(item.size.width, item.size.depth) / 2.0;
        (local.abs() - half).max(DVec2::ZERO).length()
    };
    let stands: Vec<_> = layout
        .items
        .iter()
        .filter(|i| i.position.y < 0.01 && i.kind != ItemKind::Rug)
        .collect();
    if stands.iter().any(|i| i.kind == ItemKind::CornerDesk) {
        return;
    }
    let is_free = |p: DVec2| {
        room.contains(p)
            && room.nearest_wall(p).1 >= 0.25
            && stands.iter().all(|i| distance(i, p) >= 0.25)
    };
    let place = |(i, j): (i32, i32)| start + DVec2::new(f64::from(i), f64::from(j)) * CELL;
    let mut seen = std::collections::HashSet::from([(0, 0)]);
    let mut queue = vec![(0, 0)];
    while let Some((i, j)) = queue.pop() {
        for next in [(i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)] {
            if !seen.contains(&next) && is_free(place(next)) {
                seen.insert(next);
                queue.push(next);
            }
        }
    }
    // A plant in a corner needs no way.
    use ItemKind as K;
    let used = |item: &&&Item| {
        matches!(
            item.kind,
            K::Desk
                | K::Table
                | K::Bed
                | K::Wardrobe
                | K::Bookcase
                | K::Drawers
                | K::Sofa
                | K::Armchair
                | K::TvStand
        )
    };
    for item in stands.iter().filter(used) {
        assert!(
            seen.iter().any(|&c| distance(item, place(c)) <= 1.3),
            "no way to {item:?} in {:#?}",
            layout.items
        );
    }
}
