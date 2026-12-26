//! "Will this fit?" Every number here was worked out by hand.

mod common;

use common::*;
use furniture::{
    ALL_KINDS, Accuracy, Axis, FitReport, Item, ItemKind, Obstacle, Verdict, check_fit,
};
use geometry::RoomShape;
use glam::DVec2;
use proptest::prelude::*;

fn fit(room: &RoomShape, items: &[Item]) -> FitReport {
    check_fit(room, &[], items, 0, EXACT)
}

fn near(a: f64, b: f64) -> bool {
    (a - b).abs() < 1e-6
}

#[test]
fn space_to_spare_does_not_depend_on_where_the_item_stands() {
    // 1.6 m desk between two cupboards that are 1.64 m apart.
    let sides = [
        cube((1.0, 0.6, 2.0), (0.5, 0.3)),
        cube((1.36, 0.6, 2.0), (3.32, 0.3)),
    ];
    for x in [1.8, 1.81, 1.82, 1.84] {
        let desk = item(ItemKind::Desk, (1.6, 0.6, 0.74), (x, 0.3));
        let report = fit(&room(), &[desk, sides[0], sides[1]]);
        assert_eq!(report.axis, Axis::Width);
        assert!(near(report.margin, 0.04), "at {x}: {}", report.margin);
        assert_eq!(report.verdict, Verdict::Fits);
        assert_eq!(report.overlap, None);
    }
}

#[test]
fn an_item_wider_than_the_room_is_too_big_by_the_difference() {
    let report = fit(&room(), &[cube((4.1, 0.6, 0.7), (2.0, 1.5))]);
    assert_eq!(
        (report.axis, report.verdict),
        (Axis::Width, Verdict::TooBig)
    );
    assert!(near(report.margin, -0.1));
}

#[test]
fn turning_an_item_swaps_its_width_and_depth_in_the_room() {
    let long = cube((3.5, 0.6, 0.7), (2.0, 1.5));
    assert_eq!(fit(&room(), &[long]).verdict, Verdict::Fits);
    let report = fit(&room(), &[turned(long, QUARTER)]);
    assert_eq!(
        (report.axis, report.verdict),
        (Axis::Width, Verdict::TooBig)
    );
    assert!(near(report.margin, -0.5));
}

#[test]
fn a_tall_item_is_checked_against_the_ceiling() {
    let report = fit(&room(), &[cube((0.6, 0.6, 2.53), (2.0, 1.5))]);
    assert_eq!(
        (report.axis, report.verdict),
        (Axis::Height, Verdict::TooBig)
    );
    assert!(near(report.margin, -0.03));
}

#[test]
fn plenty_of_space_above_is_not_the_answer() {
    // 1.76 m above the desk, 2.6 m beside it, 2.4 m in front.
    let desk = item(ItemKind::Desk, (1.4, 0.6, 0.74), (0.7, 0.3));
    let report = fit(&room(), &[desk]);
    assert_eq!(report.axis, Axis::Depth);
    assert!(near(report.margin, 2.4));
    // Close to the ceiling it is.
    let tall = fit(&room(), &[cube((0.6, 0.6, 2.1), (2.0, 1.5))]);
    assert_eq!(tall.axis, Axis::Height);
    assert!(near(tall.margin, 0.4));
}

#[test]
fn something_under_a_shelf_is_checked_against_the_shelf() {
    let shelf = raised(
        item(ItemKind::WallShelf, (1.0, 0.3, 0.03), (2.0, 0.15)),
        1.2,
    );
    let report = fit(&room(), &[cube((0.6, 0.3, 1.17), (2.0, 0.15)), shelf]);
    assert_eq!(report.axis, Axis::Height);
    assert!(near(report.margin, 0.03));
}

#[test]
fn drawers_under_a_desk_are_checked_against_its_underside() {
    // The top is 3 cm thick, so 71 cm is free.
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 0.35));
    let drawers = |h: f64| {
        let unit = item(ItemKind::Drawers, (0.42, 0.5, h), (2.0, 0.35));
        fit(&room(), &[unit, desk])
    };
    let low = drawers(0.68);
    assert_eq!((low.axis, low.verdict), (Axis::Height, Verdict::Fits));
    assert!(near(low.margin, 0.03));
    let high = drawers(0.72);
    assert_eq!((high.axis, high.verdict), (Axis::Height, Verdict::TooBig));
    assert!(near(high.margin, -0.01));
    // Twice as high is not an attempt to put it under there.
    assert!(drawers(1.4).overlap.is_some());
    assert_eq!(drawers(1.4).verdict, Verdict::Fits);
}

#[test]
fn uncertainty_turns_a_small_gap_into_tight() {
    let accuracy = Accuracy {
        corner_m: 0.01,
        scale: 0.0,
        ceiling_m: 0.0,
        item_m: 0.005,
        typed_walls: &[],
        guessed_walls: &[],
    };
    let wide = |w: f64| {
        check_fit(
            &room(),
            &[],
            &[cube((w, 0.6, 0.7), (2.0, 1.5))],
            0,
            accuracy,
        )
    };
    // Two walls of 1 cm each and the item's 0.5 cm: 1.5 cm in all.
    assert!(near(wide(3.9).uncertainty, 0.015));
    assert_eq!(wide(3.98).verdict, Verdict::Fits);
    assert_eq!(wide(3.99).verdict, Verdict::Tight);
    assert_eq!(wide(4.01).verdict, Verdict::Tight);
    assert_eq!(wide(4.02).verdict, Verdict::TooBig);
}

#[test]
fn scale_error_counts_for_the_whole_span() {
    let accuracy = Accuracy {
        corner_m: 0.0,
        scale: 0.03,
        ceiling_m: 0.0,
        item_m: 0.0,
        typed_walls: &[],
        guessed_walls: &[],
    };
    let report = check_fit(
        &room(),
        &[],
        &[cube((3.95, 0.6, 0.7), (2.0, 1.5))],
        0,
        accuracy,
    );
    assert!(near(report.uncertainty, 0.12));
    assert_eq!(report.verdict, Verdict::Tight);
}

#[test]
fn the_most_doubtful_direction_decides() {
    // 5 cm to spare in width without doubt, 6 cm in height with 10 cm of doubt.
    let accuracy = Accuracy {
        corner_m: 0.0,
        scale: 0.0,
        ceiling_m: 0.1,
        item_m: 0.0,
        typed_walls: &[],
        guessed_walls: &[],
    };
    let report = check_fit(
        &room(),
        &[],
        &[cube((3.95, 0.6, 2.44), (2.0, 1.5))],
        0,
        accuracy,
    );
    assert_eq!(
        (report.axis, report.verdict),
        (Axis::Height, Verdict::Tight)
    );
}

#[test]
fn an_overlap_that_can_be_solved_by_moving_is_not_too_big() {
    let table = item(ItemKind::Table, (1.0, 1.0, 0.75), (2.0, 1.5));
    let report = fit(&room(), &[cube((0.6, 0.6, 0.8), (2.7, 1.5)), table]);
    assert_eq!(report.verdict, Verdict::Fits);
    let overlap = report.overlap.unwrap();
    assert!(near(overlap.by, 0.1));
    assert_eq!(overlap.with, Obstacle::Item(1));
}

/// The sample bedroom with a bed along the right wall.
fn bedroom() -> (RoomShape, Item) {
    let bed = item(ItemKind::Bed, (0.95, 2.05, 0.95), (3.725, 2.075));
    (RoomShape::rectangle(4.2, 3.1, 2.5), bed)
}

#[test]
fn a_bookcase_dropped_on_a_bed_is_in_the_wrong_place_not_too_big() {
    let (room, bed) = bedroom();
    for (x, z) in [(3.5, 2.6), (3.7, 2.0), (3.3, 1.5), (3.8, 1.3)] {
        for turns in 0..4 {
            let bookcase = item(ItemKind::Bookcase, (0.8, 0.3, 2.0), (x, z));
            let report = fit(&room, &[turned(bookcase, QUARTER * f64::from(turns)), bed]);
            assert_eq!(report.verdict, Verdict::Fits, "({x}, {z}) turned {turns}");
            assert_eq!(report.overlap.unwrap().with, Obstacle::Item(1));
        }
    }
}

#[test]
fn a_niche_that_is_too_narrow_says_by_how_much() {
    // 1.5 m between the wall and a cupboard, and between two cupboards. The
    // space in front is no answer to "does it fit in here?".
    let cupboard = |x: f64| cube((1.0, 0.6, 2.0), (x, 0.3));
    for kind in [ItemKind::Desk, ItemKind::StandingDesk, ItemKind::Bookcase] {
        for x in [0.8, 0.75, 0.7] {
            let desk = item(kind, (1.6, 0.6, 0.74), (x, 0.3));
            let report = fit(&room(), &[desk, cupboard(2.0)]);
            assert_eq!(
                (report.axis, report.verdict),
                (Axis::Width, Verdict::TooBig)
            );
            assert!(
                near(report.margin, -0.1),
                "{kind:?} at {x}: {}",
                report.margin
            );
        }
        for x in [1.7, 1.75, 1.8] {
            let desk = item(kind, (1.6, 0.6, 0.74), (x, 0.3));
            let report = fit(&room(), &[desk, cupboard(0.5), cupboard(3.0)]);
            assert_eq!(
                (report.axis, report.verdict),
                (Axis::Width, Verdict::TooBig)
            );
            assert!(
                near(report.margin, -0.1),
                "{kind:?} at {x}: {}",
                report.margin
            );
        }
    }
}

#[test]
fn moving_as_far_as_it_says_clears_the_overlap() {
    let (room, bed) = bedroom();
    let bookcase = item(ItemKind::Bookcase, (0.8, 0.3, 2.0), (3.0, 1.6));
    let by = fit(&room, &[bookcase, bed]).overlap.unwrap().by;
    let clear = [(by, 0.0), (-by, 0.0), (0.0, by), (0.0, -by)]
        .iter()
        .any(|(dx, dz)| {
            let mut moved = bookcase;
            moved.position.x += dx;
            moved.position.z += dz;
            fit(&room, &[moved, bed]).overlap.is_none()
        });
    assert!(clear, "moving {by} m does not help");
}

#[test]
fn touching_is_not_overlapping() {
    let report = fit(
        &room(),
        &[
            cube((1.0, 1.0, 1.0), (0.5, 0.5)),
            cube((1.0, 1.0, 1.0), (1.5, 0.5)),
        ],
    );
    assert_eq!(report.overlap, None);
    assert!(near(report.gaps[0].distance, 0.0) && near(report.gaps[1].distance, 0.0));
}

#[test]
fn gaps_name_what_they_were_measured_to() {
    let report = fit(
        &room(),
        &[
            cube((1.0, 1.0, 1.0), (1.0, 1.0)),
            cube((0.5, 0.5, 1.0), (2.5, 1.0)),
        ],
    );
    let [left, right, back, front] = report.gaps;
    assert!(near(left.distance, 0.5) && left.obstacle == Obstacle::Wall(3));
    assert!(near(right.distance, 0.75) && right.obstacle == Obstacle::Item(1));
    assert!(near(back.distance, 0.5) && back.obstacle == Obstacle::Wall(0));
    assert!(near(front.distance, 1.5) && front.obstacle == Obstacle::Wall(2));
    assert!(near(right.from.x, 1.5) && near(right.to.x, 2.25) && near(right.from.y, 1.0));
}

#[test]
fn a_chair_goes_under_a_desk_but_not_through_its_legs() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 0.35));
    let stool = |x: f64, z: f64| item(ItemKind::Stool, (0.4, 0.4, 0.45), (x, z));
    assert_eq!(fit(&room(), &[stool(2.0, 0.5), desk]).overlap, None);
    assert!(fit(&room(), &[stool(1.35, 0.5), desk]).overlap.is_some());
}

#[test]
fn a_rug_goes_under_everything() {
    let rug = item(ItemKind::Rug, (2.0, 1.4, 0.01), (2.0, 1.5));
    let table = item(ItemKind::Table, (1.0, 1.0, 0.75), (2.0, 1.5));
    assert_eq!(fit(&room(), &[rug, table]).overlap, None);
    assert_eq!(fit(&room(), &[table, rug]).overlap, None);
}

#[test]
fn the_inner_corner_of_an_l_shaped_room_is_solid() {
    // The missing corner covers x 2..4, z 2.5..4.
    let l = RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5);
    let poking = fit(&l, &[cube((1.0, 1.0, 1.0), (1.6, 3.0))]);
    assert!(near(poking.overlap.unwrap().by, 0.1));
    // In the wide part, the wall of the narrow part is not in the way.
    let clear = fit(&l, &[cube((1.0, 1.0, 1.0), (3.0, 1.0))]);
    assert_eq!(clear.overlap, None);
    assert!(near(clear.gaps[0].distance, 2.5));
    assert!(near(clear.gaps[3].distance, 1.0));
}

#[test]
fn walls_of_another_arm_of_the_room_are_not_in_the_way() {
    // A U: a block fills x 1.5..2.5 from z 1 to 4.
    let u = RoomShape {
        corners: [
            (0.0, 0.0),
            (4.0, 0.0),
            (4.0, 4.0),
            (2.5, 4.0),
            (2.5, 1.0),
            (1.5, 1.0),
            (1.5, 4.0),
            (0.0, 4.0),
        ]
        .map(|(x, z)| DVec2::new(x, z))
        .to_vec(),
        ..room()
    };
    let report = fit(&u, &[cube((1.0, 1.0, 1.0), (3.25, 3.0))]);
    assert_eq!(report.overlap, None);
    assert_eq!((report.axis, report.verdict), (Axis::Width, Verdict::Fits));
    assert!(near(report.margin, 0.5));
}

#[test]
fn a_deep_item_caught_on_an_inner_corner_only_has_to_move() {
    // It reaches 10 cm into the missing corner of the L. It is deeper than the
    // space in front of that corner, but 10 cm to the left it fits.
    let l = RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5);
    let report = fit(&l, &[cube((1.0, 2.6, 1.0), (1.6, 2.6))]);
    assert_eq!(report.verdict, Verdict::Fits);
    assert!(near(report.overlap.unwrap().by, 0.1));
}

#[test]
fn what_stands_on_a_desk_does_not_make_the_desk_too_tall() {
    let desk = item(ItemKind::Desk, (1.4, 0.7, 0.74), (2.0, 0.35));
    let monitor = raised(item(ItemKind::Monitor, (0.6, 0.2, 0.45), (2.0, 0.3)), 0.74);
    let report = fit(&room(), &[desk, monitor]);
    assert_eq!(report.verdict, Verdict::Fits);
    assert!(report.margin > 1.0);
}

#[test]
fn an_item_outside_the_room_overlaps_the_wall() {
    assert!(
        fit(&room(), &[cube((0.5, 0.5, 0.5), (5.0, 1.0))])
            .overlap
            .is_some()
    );
    assert!(
        fit(&room(), &[cube((0.5, 0.5, 0.5), (4.1, 1.0))])
            .overlap
            .is_some()
    );
}

#[test]
fn furniture_in_the_swing_of_a_door_blocks_it() {
    let mut r = room();
    r.openings = vec![door(0, 1.0)];
    let blocks = |at: (f64, f64), inward: bool| {
        let doors = [swing(0, true, inward)];
        check_fit(&r, &doors, &[cube((0.3, 0.3, 0.5), at)], 0, EXACT).blocks_door
    };
    // Hinged at x = 1.0, 0.9 m wide.
    assert_eq!(blocks((1.2, 0.75), true), Some(0));
    assert_eq!(blocks((1.2, 0.8), false), None);
    // Beyond the quarter circle the door draws, though inside its square.
    assert_eq!(blocks((2.0, 1.0), true), None);
    // Standing right in front blocks any door.
    assert_eq!(blocks((1.4, 0.3), false), Some(0));
    assert_eq!(blocks((3.0, 0.3), true), None);
}

#[test]
fn a_rug_or_a_high_shelf_does_not_block_a_door() {
    let mut r = room();
    r.openings = vec![door(0, 1.0)];
    let doors = [swing(0, true, true)];
    let rug = item(ItemKind::Rug, (1.0, 1.0, 0.01), (1.4, 0.6));
    let shelf = raised(item(ItemKind::WallShelf, (0.8, 0.2, 0.03), (1.4, 0.1)), 2.2);
    for i in [rug, shelf] {
        assert_eq!(check_fit(&r, &doors, &[i], 0, EXACT).blocks_door, None);
    }
}

#[test]
fn tall_furniture_covers_a_window_and_says_by_how_much() {
    let mut r = room();
    r.openings = vec![window(0, 1.0)];
    let covers = |h: f64, z: f64| fit(&r, &[cube((1.0, 0.4, h), (1.8, z))]).covers_window;
    let (index, by) = covers(1.3, 0.2).unwrap();
    assert_eq!(index, 0);
    assert!(near(by, 0.4));
    assert_eq!(covers(0.85, 0.2), None);
    assert_eq!(covers(1.3, 1.5), None);
}

#[test]
fn a_wide_monitor_sticks_out_past_a_small_desk() {
    let desk = item(ItemKind::Desk, (1.0, 0.6, 0.74), (2.0, 0.3));
    let monitor = |w: f64| raised(item(ItemKind::Monitor, (w, 0.2, 0.45), (2.0, 0.3)), 0.74);
    assert!(near(
        fit(&room(), &[monitor(1.2), desk]).sticks_out.unwrap(),
        0.1
    ));
    assert_eq!(fit(&room(), &[monitor(0.6), desk]).sticks_out, None);
}

/// Is any point of a fine grid inside both footprints? Slow, and shares no
/// code with the engine.
fn sampled_overlap(a: &Item, b: &Item) -> bool {
    let inside = |i: &Item, x: f64, z: f64| {
        let (dx, dz) = (x - i.position.x, z - i.position.z);
        let (s, c) = i.rotation.sin_cos();
        let (u, v) = (dx * c - dz * s, dx * s + dz * c);
        u.abs() < i.size.width / 2.0 - 0.01 && v.abs() < i.size.depth / 2.0 - 0.01
    };
    (0..200).any(|i| {
        (0..200).any(|j| {
            let (x, z) = (f64::from(i) * 0.05 - 1.0, f64::from(j) * 0.05 - 1.0);
            inside(a, x, z) && inside(b, x, z)
        })
    })
}

proptest! {
    #[test]
    fn overlap_agrees_with_a_grid_of_samples(
        (w, d, r) in (0.3f64..2.0, 0.3f64..2.0, 0.0f64..6.3),
        (x, z) in (3.0f64..6.0, 3.0f64..6.0),
        (w2, d2, r2) in (0.3f64..2.0, 0.3f64..2.0, 0.0f64..6.3),
    ) {
        let hall = RoomShape::rectangle(9.0, 9.0, 2.5);
        let a = turned(cube((w, d, 1.0), (x, z)), r);
        let b = turned(cube((w2, d2, 1.0), (4.5, 4.5)), r2);
        if sampled_overlap(&a, &b) {
            prop_assert!(check_fit(&hall, &[], &[a, b], 0, EXACT).overlap.is_some());
        }
    }

    #[test]
    fn moving_by_the_gap_just_touches(
        (w, d) in (0.3f64..1.0, 0.3f64..1.0), turns in 0usize..4,
        (x, z) in (1.0f64..3.0, 1.0f64..2.0),
    ) {
        let a = turned(cube((w, d, 1.0), (x, z)), QUARTER * turns as f64);
        let report = fit(&room(), &[a]);
        prop_assume!(report.overlap.is_none());
        for gap in report.gaps {
            let by = gap.to - gap.from;
            let mut moved = a;
            moved.position.x += by.x;
            moved.position.z += by.y;
            prop_assert_eq!(fit(&room(), &[moved]).overlap, None);
            let extra = by.normalize_or_zero() * 0.01;
            moved.position.x += extra.x;
            moved.position.z += extra.y;
            if by.length() > 1e-6 {
                prop_assert!(fit(&room(), &[moved]).overlap.is_some());
            }
        }
    }

    #[test]
    fn being_too_big_never_depends_on_the_side_you_push_it_to(
        w in 3.5f64..4.5, x in 1.6f64..2.4,
    ) {
        let report = fit(&room(), &[cube((w, 0.5, 0.5), (x, 1.5))]);
        prop_assert!(near(report.margin.min(9.9), (4.0 - w).min(2.0)), "{}", report.margin);
    }

    #[test]
    fn small_furniture_in_a_large_room_is_never_too_wide_or_deep(
        kind in 0usize..30, other in 0usize..30, turn in 0usize..4, turn2 in 0usize..4,
        (x, z) in (1.0f64..8.0, 1.0f64..8.0), (dx, dz) in (-0.4f64..0.4, -0.4f64..0.4),
    ) {
        let hall = RoomShape::rectangle(9.0, 9.0, 3.0);
        let a = turned(item(ALL_KINDS[kind], (0.9, 0.5, 0.8), (x, z)), QUARTER * turn as f64);
        let b = turned(item(ALL_KINDS[other], (1.4, 0.9, 1.0), (x + dx, z + dz)), QUARTER * turn2 as f64);
        // It can be too tall, when it stands under the other one.
        let report = fit(&hall, &[a, b]);
        prop_assert!(report.verdict == Verdict::Fits || report.axis == Axis::Height, "{report:?}");
    }
}

#[test]
fn a_strip_glued_to_a_desk_is_not_in_its_way() {
    let desk = cube((1.4, 0.7, 0.74), (2.0, 0.35));
    let strip = raised(
        item(ItemKind::LedStrip, (1.3, 0.01, 0.01), (2.0, 0.01)),
        0.7,
    );
    for (index, items) in [(0, [desk, strip]), (0, [strip, desk])] {
        let report = check_fit(&room(), &[], &items, index, EXACT);
        assert_eq!(report.overlap, None);
    }
}
