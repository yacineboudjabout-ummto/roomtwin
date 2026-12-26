//! Scores must follow what they claim to measure.

mod common;

use std::f64::consts::{FRAC_PI_2, PI};

use common::*;
use furniture::{Item, ItemKind};
use layout::{Brief, Judged, Rule, SunPath, judge};
use sun::Place;

fn turned(mut item: Item, rotation: f64) -> Item {
    item.rotation = rotation;
    item
}

/// Only a desk with its chair and monitor, turned and placed as asked.
fn desk_at(brief: &mut Brief, at: (f64, f64), rotation: f64) -> Judged {
    let (sin, cos) = rotation.sin_cos();
    let place = |ahead: f64| (at.0 + sin * ahead, at.1 + cos * ahead);
    brief.items = vec![
        turned(item(ItemKind::Desk, (1.4, 0.7, 0.74), at), rotation),
        turned(
            item(ItemKind::OfficeChair, (0.6, 0.6, 1.1), place(0.7)),
            rotation + PI,
        ),
        on(
            turned(
                item(ItemKind::Monitor, (0.6, 0.2, 0.48), place(-0.2)),
                rotation,
            ),
            0.74,
        ),
    ];
    judge(brief, &brief.items)
}

#[test]
fn light_from_the_side_is_best_for_a_screen() {
    let mut brief = bedroom();
    // The window is at the top. The desk stands at the left wall, facing right.
    let side = desk_at(&mut brief, (0.36, 1.4), FRAC_PI_2);
    // The screen looks at the window, and the other way round.
    let facing = desk_at(&mut brief, (2.1, 2.0), PI);
    let against = desk_at(&mut brief, (2.1, 0.7), 0.0);
    assert!(side.measures.window_angle.unwrap() > 70.0);
    assert!(facing.measures.window_angle.unwrap() < 20.0);
    assert!(side.scores.ergonomics.unwrap() > facing.scores.ergonomics.unwrap());
    assert!(side.scores.ergonomics.unwrap() > against.scores.ergonomics.unwrap());
}

#[test]
fn chair_space_is_measured_to_the_next_thing() {
    let mut brief = bedroom();
    let open = desk_at(&mut brief, (3.3, 0.36), 0.0);
    // 3.6 m deep, minus the desk that ends at 0.71 m.
    assert!((open.measures.chair_space_m.unwrap() - 2.89).abs() < 0.02);
    let mut crowded = brief.items.clone();
    crowded.push(item(ItemKind::Wardrobe, (1.2, 0.6, 2.0), (3.3, 1.9)));
    let close = judge(&brief, &crowded);
    assert!((close.measures.chair_space_m.unwrap() - 0.89).abs() < 0.02);
    assert!(close.scores.ergonomics.unwrap() < open.scores.ergonomics.unwrap());
}

#[test]
fn the_walkway_is_the_narrowest_place_on_the_way() {
    let mut brief = bedroom();
    let bed = item(ItemKind::Bed, (1.6, 2.0, 0.5), (0.8, 1.0));
    // A sideboard leaves 80 cm between itself and the bed.
    let board = item(ItemKind::Drawers, (1.8, 0.5, 0.8), (3.3, 1.0));
    brief.items = vec![bed, board];
    let wide = judge(&brief, &brief.items);
    assert!(wide.broken.is_empty(), "{:?}", wide.broken);
    assert!(
        (0.65..=1.2).contains(&wide.measures.walkway_m.unwrap()),
        "{wide:?}"
    );
}

#[test]
fn a_wardrobe_nobody_can_reach_breaks_a_rule() {
    let mut brief = bedroom();
    // The bed fills the way from the door to the wardrobe in the far corner.
    brief.room = geometry::RoomShape::rectangle(2.2, 4.0, 2.5);
    brief.room.openings = vec![geometry::WallOpening {
        wall: 2,
        offset: 0.6,
        width: 0.9,
        height: 2.05,
        sill: 0.0,
    }];
    brief.doors[0].opening = 0;
    brief.windows.clear();
    brief.items = vec![
        item(ItemKind::Wardrobe, (1.2, 0.6, 2.0), (0.6, 0.3)),
        turned(item(ItemKind::Bed, (1.4, 2.1, 0.5), (1.1, 1.7)), FRAC_PI_2),
    ];
    let judged = judge(&brief, &brief.items);
    assert!(
        judged.broken.contains(&(0, Rule::NoWay)),
        "{:?}",
        judged.broken
    );
}

#[test]
fn glare_hours_count_against_the_light_score() {
    let mut brief = bedroom();
    let place = Place {
        latitude: 36.75,
        longitude: 3.06,
    };
    // The top of the plan, with the window, faces south.
    brief.sun = Some(SunPath::new(place, PI, 2026).unwrap());
    let facing = desk_at(&mut brief, (2.1, 1.7), PI);
    let side = desk_at(&mut brief, (0.36, 1.4), FRAC_PI_2);
    assert!(facing.measures.glare_minutes.unwrap() > 120.0, "{facing:?}");
    assert!(side.measures.glare_minutes.unwrap() < facing.measures.glare_minutes.unwrap());
    assert!(side.scores.light.unwrap() > facing.scores.light.unwrap());
}

#[test]
fn a_desk_near_the_window_gets_more_daylight() {
    let mut brief = bedroom();
    let near = desk_at(&mut brief, (0.36, 0.9), FRAC_PI_2);
    let far = desk_at(&mut brief, (3.84, 2.8), 1.5 * PI);
    assert!(near.scores.light.unwrap() > far.scores.light.unwrap() + 10.0);
}

#[test]
fn air_needs_two_openings_and_a_free_way() {
    let mut brief = bedroom();
    let open = desk_at(&mut brief, (3.84, 1.2), 1.5 * PI);
    let mut blocked = brief.items.clone();
    // Tall and right across the room, with a gap on one side.
    blocked.push(item(ItemKind::Wardrobe, (3.2, 0.5, 2.2), (1.6, 1.7)));
    let shut = judge(&brief, &blocked);
    assert!(open.scores.airflow.unwrap() > shut.scores.airflow.unwrap() + 10.0);
    brief.windows.clear();
    brief.room.openings.remove(0);
    brief.doors[0].opening = 0;
    assert_eq!(judge(&brief, &brief.items).scores.airflow, None);
}

#[test]
fn scores_that_do_not_apply_are_left_out() {
    let mut brief = bedroom();
    brief.items = vec![item(ItemKind::Sofa, (2.0, 0.9, 0.8), (2.0, 2.0))];
    let judged = judge(&brief, &brief.items);
    assert_eq!(judged.scores.ergonomics, None);
    assert_eq!(judged.scores.light, None);
    assert!(judged.scores.movement > 0.0);
}
