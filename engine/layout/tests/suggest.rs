//! Suggested layouts must keep every rule, differ, and tell the truth.
#![allow(clippy::unwrap_used)]

mod common;

use std::sync::atomic::{AtomicBool, Ordering};

use common::*;
use furniture::{DoorSwing, Item, ItemKind};
use geometry::{RoomShape, WallOpening};
use layout::{Brief, NoLayout, Rule, Wishes, difference, judge, suggest};
use proptest::prelude::*;

static GO_ON: AtomicBool = AtomicBool::new(false);

fn three(brief: &Brief) -> Vec<layout::Layout> {
    suggest(brief, &GO_ON).unwrap()
}

#[test]
fn a_bedroom_gets_three_sound_and_different_layouts() {
    let brief = bedroom();
    let found = three(&brief);
    assert_eq!(found.len(), 3);
    for layout in &found {
        assert_sound(&brief, layout);
        for score in layout.scores.all() {
            assert!((0.0..=100.0).contains(&score), "{:?}", layout.scores);
        }
    }
    for (a, b) in [(0, 1), (0, 2), (1, 2)] {
        let apart = difference(&found[a].items, &found[b].items);
        assert!(apart >= layout::config::DIFFERENT, "{a} and {b}: {apart}");
    }
}

#[test]
fn the_same_seed_gives_the_same_layouts() {
    let brief = bedroom();
    assert_eq!(three(&brief), three(&brief));
    let other = Brief {
        seed: 8,
        ..bedroom()
    };
    assert_ne!(three(&brief), three(&other));
}

#[test]
fn a_locked_item_stays_where_it_is() {
    let mut brief = bedroom();
    brief.items[0].locked = true;
    brief.items[0].position.x = 0.8;
    brief.items[0].position.z = 1.0;
    for layout in three(&brief) {
        assert_sound(&brief, &layout);
    }
    // A locked monitor keeps its desk, and the desk its chair.
    let mut brief = bedroom();
    brief.items[3].locked = true;
    brief.items[1].position.z = 0.35;
    brief.items[3].position.z = 0.35;
    for layout in three(&brief) {
        assert_sound(&brief, &layout);
        assert_eq!(layout.items[1], brief.items[1]);
    }
}

#[test]
fn a_chair_and_a_monitor_stay_with_their_desk() {
    let brief = bedroom();
    for layout in three(&brief) {
        let [desk, chair, monitor] = [1, 2, 3].map(|i| layout.items[i]);
        let (sin, cos) = desk.rotation.sin_cos();
        let ahead = |item: Item| {
            let d = item.position - desk.position;
            d.x * sin + d.z * cos
        };
        let beside = |item: Item| {
            let d = item.position - desk.position;
            (d.x * cos - d.z * sin).abs()
        };
        assert!((0.3..0.9).contains(&ahead(chair)) && beside(chair) < 0.1);
        assert!(ahead(monitor).abs() < 0.35 && beside(monitor) < 0.4);
        assert_eq!(monitor.position.y, 0.74);
        // The chair looks at the desk.
        let apart = (chair.rotation - desk.rotation).rem_euclid(std::f64::consts::TAU);
        assert!((apart - std::f64::consts::PI).abs() < 1e-6);
    }
}

#[test]
fn every_layout_is_at_least_as_good_as_the_mess_it_started_from() {
    // Everything in the middle of the room.
    let mut brief = bedroom();
    for item in &mut brief.items {
        item.position.x = 2.1;
        item.position.z = 1.8;
    }
    let before = judge(&brief, &brief.items);
    assert!(!before.broken.is_empty());
    for layout in three(&brief) {
        assert_sound(&brief, &layout);
        assert!(judge(&brief, &layout.items).broken.is_empty());
        assert!(layout.measures.walkway_m.unwrap() >= layout::config::WALKWAY_LEAST_M);
    }
}

#[test]
fn a_bed_that_is_too_big_is_named() {
    let mut brief = bedroom();
    brief.room = RoomShape::rectangle(1.9, 1.8, 2.5);
    brief.items = vec![
        item(ItemKind::FloorPlant, (0.3, 0.3, 1.0), (1.0, 1.0)),
        item(ItemKind::Bed, (1.8, 2.1, 0.5), (1.0, 1.0)),
    ];
    brief.doors.clear();
    brief.windows.clear();
    assert_eq!(
        suggest(&brief, &GO_ON),
        Err(NoLayout::Impossible {
            item: 1,
            rule: Rule::OutsideRoom
        })
    );
}

#[test]
fn too_much_furniture_names_what_does_not_fit() {
    let mut brief = bedroom();
    for _ in 0..5 {
        brief
            .items
            .push(item(ItemKind::Bed, (1.6, 2.0, 0.5), (1.0, 1.0)));
    }
    let Err(NoLayout::Impossible { item, rule }) = suggest(&brief, &GO_ON) else {
        panic!("six beds do not fit in 15 square metres");
    };
    assert!(item < brief.items.len());
    assert_ne!(rule, Rule::CoversWindow);
}

#[test]
fn two_locked_items_in_each_other_cannot_be_solved() {
    let mut brief = bedroom();
    for i in [0, 4] {
        brief.items[i].position.x = 2.0;
        brief.items[i].position.z = 1.6;
        brief.items[i].locked = true;
    }
    let Err(NoLayout::Impossible { item, rule }) = suggest(&brief, &GO_ON) else {
        panic!("locked items overlap");
    };
    assert!([0, 4].contains(&item));
    assert_eq!(rule, Rule::Overlap);
}

#[test]
fn nothing_to_arrange_is_said_so() {
    let mut brief = bedroom();
    brief.items.clear();
    assert_eq!(suggest(&brief, &GO_ON), Err(NoLayout::NothingToMove));
    let mut brief = bedroom();
    for item in &mut brief.items {
        item.locked = true;
    }
    assert_eq!(suggest(&brief, &GO_ON), Err(NoLayout::NothingToMove));
}

#[test]
fn it_can_be_stopped() {
    let stop = AtomicBool::new(true);
    assert_eq!(suggest(&bedroom(), &stop), Err(NoLayout::Stopped));
    stop.store(false, Ordering::Relaxed);
    assert!(suggest(&bedroom(), &stop).is_ok());
}

#[test]
fn an_l_shaped_living_room_works() {
    let mut room = RoomShape::l_shape(5.5, 5.0, 2.4, 2.2, 2.5);
    room.openings = vec![WallOpening {
        wall: 0,
        offset: 0.4,
        width: 0.9,
        height: 2.05,
        sill: 0.0,
    }];
    let brief = Brief {
        room,
        doors: vec![DoorSwing {
            opening: 0,
            hinge_at_start: false,
            inward: true,
        }],
        windows: vec![],
        items: vec![
            item(ItemKind::Sofa, (2.0, 0.9, 0.8), (2.0, 2.0)),
            item(ItemKind::CoffeeTable, (1.0, 0.5, 0.4), (2.0, 3.0)),
            item(ItemKind::Table, (1.4, 0.8, 0.75), (1.0, 4.0)),
            item(ItemKind::DiningChair, (0.45, 0.5, 0.9), (1.0, 3.2)),
            item(ItemKind::DiningChair, (0.45, 0.5, 0.9), (1.4, 3.2)),
            item(ItemKind::Bookcase, (0.8, 0.3, 1.9), (3.0, 1.0)),
            item(ItemKind::Rug, (2.0, 1.4, 0.01), (2.0, 3.0)),
        ],
        sun: None,
        wishes: Wishes::default(),
        seed: 3,
    };
    let found = three(&brief);
    assert!(!found.is_empty());
    for layout in &found {
        assert_sound(&brief, layout);
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(
        std::env::var("LAYOUT_CASES").ok().and_then(|n| n.parse().ok()).unwrap_or(12)
    ))]
    /// The promise of this crate: whatever comes in, no rule is broken.
    #[test]
    fn no_rule_is_ever_broken(
        w in 2.6f64..5.5, d in 2.6f64..5.0, seed in 0u64..1000,
        wall in 0usize..4, window in 0usize..4, inward in any::<bool>(),
        kinds in prop::collection::vec(0usize..13, 1..9), scatter in prop::collection::vec(0.1f64..0.9, 18),
        locked in prop::option::weighted(0.3, 0usize..8),
    ) {
        let mut room = RoomShape::rectangle(w, d, 2.5);
        room.openings.push(WallOpening { wall, offset: 0.2, width: 0.85, height: 2.0, sill: 0.0 });
        if window != wall {
            room.openings.push(WallOpening { wall: window, offset: 0.5, width: 1.2, height: 1.2, sill: 0.9 });
        }
        let windows = if window == wall { vec![] } else { vec![1] };
        let sizes = [
            (ItemKind::Bed, (1.4, 2.0, 0.5)), (ItemKind::Desk, (1.2, 0.6, 0.74)),
            (ItemKind::OfficeChair, (0.6, 0.6, 1.1)), (ItemKind::Wardrobe, (1.0, 0.6, 2.0)),
            (ItemKind::Sofa, (1.8, 0.9, 0.8)), (ItemKind::Table, (1.2, 0.8, 0.75)),
            (ItemKind::DiningChair, (0.45, 0.5, 0.9)), (ItemKind::FloorLamp, (0.4, 0.4, 1.6)),
            (ItemKind::CornerDesk, (1.5, 1.3, 0.74)), (ItemKind::Monitor, (0.6, 0.2, 0.48)),
            (ItemKind::Rug, (1.6, 1.2, 0.01)), (ItemKind::WallShelf, (0.8, 0.25, 0.3)),
            (ItemKind::TvStand, (1.4, 0.4, 0.5)),
        ];
        let mut items: Vec<_> = kinds.iter().enumerate().map(|(i, &k)| {
            let (kind, size) = sizes[k];
            let mut new = item(kind, size, (scatter[i] * w, scatter[i + 9] * d));
            new.locked = locked == Some(i);
            new
        }).collect();
        // Monitors stand on a desk if there is one, shelves hang.
        let desk = items.iter().find(|i| i.kind == ItemKind::Desk).copied();
        for item in &mut items {
            match (item.kind, desk) {
                (ItemKind::Monitor, Some(desk)) => {
                    item.position = desk.position;
                    item.position.y = 0.74;
                }
                (ItemKind::WallShelf, _) => item.position.y = 1.5,
                _ => {}
            }
        }
        let brief = Brief {
            room, doors: vec![DoorSwing { opening: 0, hinge_at_start: true, inward }],
            windows, items, sun: None, wishes: Wishes::default(), seed,
        };
        if let Ok(found) = suggest(&brief, &GO_ON) {
            prop_assert!(!found.is_empty() && found.len() <= 3);
            for layout in &found { assert_sound(&brief, layout); }
        }
    }
}

/// Bedrooms of several sizes, with more or less furniture.
fn several() -> impl Iterator<Item = Brief> {
    (0..8_u32).map(|n| {
        let mut brief = bedroom();
        let openings = brief.room.openings.clone();
        brief.room = RoomShape::rectangle(3.4 + 0.25 * f64::from(n), 4.4 - 0.1 * f64::from(n), 2.5);
        brief.room.openings = openings;
        brief.seed = u64::from(n);
        if n % 2 == 1 {
            brief.items.extend([
                item(ItemKind::Bookcase, (0.8, 0.3, 1.9), (0.5, 1.0)),
                item(ItemKind::Drawers, (0.8, 0.45, 0.8), (1.0, 1.2)),
            ]);
        }
        brief
    })
}

#[test]
fn the_bed_or_the_desk_goes_somewhere_else_each_time() {
    for brief in several() {
        let found = three(&brief);
        assert_eq!(found.len(), 3);
        for (a, b) in [(0, 1), (0, 2), (1, 2)] {
            let moved = |i: usize| {
                let [a, b] = [a, b].map(|n: usize| found[n].items[i]);
                let turned = (a.rotation - b.rotation).cos() < 0.5;
                a.position.distance(b.position) > 0.8 || turned
            };
            assert!(moved(0) || moved(1), "{a} and {b} in room {}", brief.seed);
        }
    }
}

#[test]
fn nothing_stands_almost_against_a_wall() {
    for brief in several() {
        for layout in three(&brief) {
            for item in layout.items.iter().filter(|i| {
                matches!(
                    i.kind,
                    ItemKind::Bed | ItemKind::Wardrobe | ItemKind::Bookcase
                )
            }) {
                let (sin, cos) = item.rotation.sin_cos();
                let back = glam::DVec2::new(item.position.x, item.position.z)
                    - glam::DVec2::new(sin, cos) * item.size.depth / 2.0;
                let gap = brief.room.nearest_wall(back).1;
                assert!(
                    !(0.02..0.25).contains(&gap),
                    "{gap} m behind {:?}",
                    item.kind
                );
            }
        }
    }
}

#[test]
fn no_floor_is_wasted_behind_a_desk() {
    // Without a window nothing pulls the desk to a wall but good sense.
    for seed in 0..8 {
        let mut brief = bedroom();
        brief.room = RoomShape::rectangle(3.6, 2.8, 2.4);
        brief.windows.clear();
        brief.doors.clear();
        brief.items.drain(4..);
        brief.items[0] = item(ItemKind::Bookcase, (0.8, 0.3, 1.9), (1.0, 1.0));
        brief.seed = seed;
        for layout in three(&brief) {
            assert_sound(&brief, &layout);
            let desk = &layout.items[1];
            let (sin, cos) = desk.rotation.sin_cos();
            let back = glam::DVec2::new(desk.position.x, desk.position.z)
                - glam::DVec2::new(sin, cos) * desk.size.depth / 2.0;
            let gap = brief.room.nearest_wall(back).1;
            assert!(!(0.05..0.45).contains(&gap), "{gap} m, seed {seed}");
        }
    }
}

#[test]
fn the_head_of_a_bed_is_at_a_wall() {
    for brief in several() {
        for layout in three(&brief) {
            let bed = &layout.items[0];
            let (sin, cos) = bed.rotation.sin_cos();
            let head = glam::DVec2::new(bed.position.x, bed.position.z)
                - glam::DVec2::new(sin, cos) * bed.size.depth / 2.0;
            assert!(
                brief.room.nearest_wall(head).1 < 0.02,
                "room {}",
                brief.seed
            );
        }
    }
}

#[test]
fn a_door_opens_fully_in_a_small_room() {
    // Little space, so the floor under the door is tempting.
    let mut found = 0;
    for seed in 0..12 {
        let mut brief = bedroom();
        let openings = brief.room.openings.clone();
        brief.room = RoomShape::rectangle(3.0, 2.75, 2.5);
        brief.room.openings = vec![openings[1]];
        brief.room.openings[0].offset = 0.8;
        brief.doors[0].opening = 0;
        brief.doors[0].hinge_at_start = seed % 2 == 0;
        brief.windows.clear();
        brief.items = vec![
            item(ItemKind::Bed, (1.4, 2.0, 0.5), (1.0, 1.1)),
            item(ItemKind::Drawers, (0.8, 0.45, 0.8), (1.0, 1.2)),
            item(ItemKind::Bookcase, (0.8, 0.3, 1.9), (0.5, 1.0)),
        ];
        brief.seed = seed;
        for layout in suggest(&brief, &GO_ON).unwrap_or_default() {
            assert_sound(&brief, &layout);
            found += 1;
        }
    }
    assert!(found >= 12, "only {found} layouts");
}
