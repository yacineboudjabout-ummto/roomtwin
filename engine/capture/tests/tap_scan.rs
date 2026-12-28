//! Scanning a room by marking its corners.

mod common;

use capture::{Anchor, Hint, Marked, Plane, Refusal, TapScan, Tracking};
use common::*;
use geometry::{RoomError, floor_area};
use glam::{DVec2, DVec3};
use proptest::prelude::*;

const RECTANGLE: [(f64, f64); 4] = [(-1.0, -2.0), (3.2, -2.0), (3.2, 1.1), (-1.0, 1.1)];

fn lengths(corners: &[DVec2]) -> Vec<f64> {
    (0..corners.len())
        .map(|i| corners[i].distance(corners[(i + 1) % corners.len()]))
        .collect()
}

#[test]
fn a_perfect_scan_gives_the_exact_room() {
    let mut phone = Phone::new();
    phone.walk(&RECTANGLE, 2.5);
    let room = phone.scan.result(None).unwrap();
    for (got, want) in lengths(&room.corners).iter().zip([4.2, 3.1, 4.2, 3.1]) {
        assert!((got - want).abs() < 1e-6, "{got} {want}");
    }
    assert!((room.ceiling_height - 2.5).abs() < 1e-6);
}

#[test]
fn the_room_starts_at_zero_with_its_first_wall_along_x() {
    let turned: Vec<_> = RECTANGLE
        .iter()
        .map(|&(x, z)| {
            let p = DVec2::from_angle(0.7).rotate(DVec2::new(x, z));
            (p.x, p.y)
        })
        .collect();
    let mut phone = Phone::new();
    phone.walk(&turned, 2.5);
    let corners = phone.scan.result(None).unwrap().corners;
    assert!(corners[0].length() < 1e-9);
    assert!((corners[1] - DVec2::new(4.2, 0.0)).length() < 1e-6);
}

#[test]
fn walking_round_the_other_way_gives_the_same_room() {
    let mut backwards = RECTANGLE;
    backwards.reverse();
    let mut phone = Phone::new();
    phone.walk(&backwards, 2.5);
    let corners = phone.scan.result(None).unwrap().corners;
    assert!((floor_area(&corners).unwrap() - 13.02).abs() < 1e-6);
    assert!(geometry::signed_area(&corners).unwrap() > 0.0);
}

#[test]
fn hands_that_shake_still_give_a_room_within_its_stated_error() {
    let mut phone = Phone::new();
    phone.shake = 0.004;
    phone.walk(&RECTANGLE, 2.5);
    let room = phone.scan.result(None).unwrap();
    let u = room.corner_uncertainty * 2f64.sqrt();
    for (got, want) in lengths(&room.corners).iter().zip([4.2, 3.1, 4.2, 3.1]) {
        assert!((got - want).abs() < u, "{got} {want} +-{u}");
    }
    assert!((room.ceiling_height - 2.5).abs() < room.ceiling_uncertainty);
}

#[test]
fn an_l_shaped_room_works_too() {
    let l = [
        (0.0, 0.0),
        (4.0, 0.0),
        (4.0, 2.5),
        (2.0, 2.5),
        (2.0, 4.0),
        (0.0, 4.0),
    ];
    let mut phone = Phone::new();
    phone.walk(&l, 2.4);
    let room = phone.scan.result(None).unwrap();
    assert_eq!(room.corners.len(), 6);
    assert!((floor_area(&room.corners).unwrap() - 13.0).abs() < 1e-6);
}

#[test]
fn a_corner_far_away_is_less_certain_and_at_last_too_far() {
    let mut phone = Phone::new();
    let corner = DVec3::new(0.0, FLOOR, 0.0);
    let near = phone.aim(DVec3::new(1.0, 0.0, 0.0), corner);
    let far = phone.aim(DVec3::new(2.8, 0.0, 0.0), corner);
    // From the middle of a large room. The margin says how sure it is.
    let across = phone.aim(DVec3::new(4.5, 0.0, 0.0), corner);
    assert_eq!(across.hint, Hint::MarkCorner);
    assert!(across.aim.unwrap().uncertainty > 0.07);
    let too_far = phone.aim(DVec3::new(6.5, 0.0, 0.0), corner);
    assert!(near.aim.unwrap().uncertainty < 0.02);
    assert!(far.aim.unwrap().uncertainty > 2.0 * near.aim.unwrap().uncertainty);
    assert_eq!(near.hint, Hint::MarkCorner);
    assert_eq!(too_far.hint, Hint::StepCloser);
    assert_eq!(phone.scan.mark(), Err(Refusal::TooFar));
}

#[test]
fn nothing_can_be_marked_before_the_floor_is_found() {
    let mut phone = Phone::new();
    phone.planes.clear();
    let view = phone.aim(DVec3::ZERO, DVec3::new(1.0, FLOOR, 0.0));
    assert_eq!(view.hint, Hint::FindFloor);
    assert!(view.aim.is_none());
    assert_eq!(phone.scan.mark(), Err(Refusal::NoFloor));
}

#[test]
fn a_table_is_not_the_floor() {
    let table = Plane {
        id: 2,
        faces_up: true,
        height: -0.65,
        area: 6.0,
    };
    let ceiling = Plane {
        id: 3,
        faces_up: false,
        height: -1.9,
        area: 9.0,
    };
    let speck = Plane {
        id: 4,
        faces_up: true,
        height: -2.5,
        area: 0.02,
    };
    let mut phone = Phone::new();
    phone.planes = vec![table, ceiling, speck, floor_plane()];
    let view = phone.aim(DVec3::ZERO, DVec3::new(1.0, FLOOR, 0.0));
    assert_eq!(view.floor, Some(FLOOR));
}

#[test]
fn corners_marked_on_a_table_by_mistake_move_down_when_the_floor_is_found() {
    let table = Plane {
        id: 2,
        faces_up: true,
        height: -0.7,
        area: 1.0,
    };
    let mut phone = Phone::new();
    phone.planes = vec![table];
    phone.mark_corner((0.0, 0.0), (2.0, 2.0));
    phone.planes = vec![table, floor_plane()];
    let view = phone.aim(DVec3::new(1.0, 0.0, 1.0), DVec3::new(2.0, FLOOR, 0.0));
    assert!(
        (view.corners[0] - DVec3::new(0.0, FLOOR, 0.0)).length() < 1e-6,
        "{}",
        view.corners[0]
    );
}

#[test]
fn marks_follow_the_phone_when_it_corrects_itself() {
    let mut phone = Phone::new();
    phone.mark_corner((0.0, 0.0), (2.0, 2.0));
    phone.aim(DVec3::new(1.0, 0.0, 0.0), DVec3::new(1.0, FLOOR, -1.0));
    // ARCore moves its anchors when it learns more about the room.
    phone.anchors[0].position += DVec3::new(0.05, 0.0, -0.02);
    let view = phone.aim(DVec3::new(1.0, 0.0, 1.0), DVec3::new(2.0, FLOOR, 0.0));
    assert!((view.corners[0] - DVec3::new(0.05, FLOOR, -0.02)).length() < 1e-6);
}

#[test]
fn a_moving_phone_has_to_hold_still_first() {
    let mut phone = Phone::new();
    let mut hint = None;
    for i in 0..20 {
        let x = f64::from(i) * 0.03;
        hint = Some(
            phone
                .frame(looking(
                    DVec3::new(0.0, 0.0, 1.0),
                    DVec3::new(x, FLOOR, 0.0),
                ))
                .hint,
        );
    }
    assert_eq!(hint, Some(Hint::HoldStill));
    assert_eq!(phone.scan.mark(), Err(Refusal::Moving));
}

#[test]
fn pointing_up_or_level_asks_for_the_floor() {
    let mut phone = Phone::new();
    let view = phone.aim(DVec3::ZERO, DVec3::new(1.0, 0.2, 0.0));
    assert_eq!(view.hint, Hint::PointAtFloor);
    assert_eq!(phone.scan.mark(), Err(Refusal::NotOnFloor));
}

#[test]
fn trouble_with_tracking_comes_before_everything_else() {
    let mut phone = Phone::new();
    for (tracking, hint) in [
        (Tracking::Starting, Hint::MoveSlowly),
        (Tracking::TooFast, Hint::SlowDown),
        (Tracking::TooDark, Hint::TooDark),
        (Tracking::TooPlain, Hint::TooPlain),
        (Tracking::Lost, Hint::Lost),
    ] {
        phone.tracking = tracking;
        assert_eq!(
            phone.aim(DVec3::ZERO, DVec3::new(1.0, FLOOR, 0.0)).hint,
            hint
        );
        assert_eq!(phone.scan.mark(), Err(Refusal::NotTracking));
    }
}

#[test]
fn hints_do_not_flicker() {
    let mut phone = Phone::new();
    phone.aim(DVec3::new(1.0, 0.0, 0.0), DVec3::new(0.0, FLOOR, 0.0));
    // One bad frame is not worth a new instruction.
    phone.tracking = Tracking::TooFast;
    let camera = looking(DVec3::new(1.0, 0.0, 0.0), DVec3::new(0.0, FLOOR, 0.0));
    assert_eq!(phone.frame(camera).hint, Hint::MarkCorner);
    phone.tracking = Tracking::Good;
    assert_eq!(phone.frame(camera).hint, Hint::MarkCorner);
}

#[test]
fn returning_to_the_first_corner_closes_the_room() {
    let mut phone = Phone::new();
    for c in &RECTANGLE[..3] {
        phone.mark_corner(*c, (1.0, -0.5));
    }
    // 15 cm off is still the first corner.
    let view = phone.aim(DVec3::new(0.0, 0.0, -1.3), DVec3::new(-0.9, FLOOR, -1.9));
    assert_eq!(view.hint, Hint::CloseRoom);
    assert!(view.aim.unwrap().closes);
    assert_eq!(phone.scan.mark(), Ok(Marked::Closed));
    assert_eq!(phone.scan.corner_count(), 3);
}

#[test]
fn two_corners_cannot_be_closed_and_the_same_corner_cannot_be_marked_twice() {
    let mut phone = Phone::new();
    phone.mark_corner(RECTANGLE[0], (1.0, -0.5));
    phone.aim(DVec3::new(0.0, 0.0, -1.3), DVec3::new(-1.0, FLOOR, -2.0));
    assert_eq!(phone.scan.mark(), Err(Refusal::TooClose));
}

#[test]
fn walls_that_would_cross_are_refused_when_closing() {
    let mut phone = Phone::new();
    for c in [(0.0, 0.0), (3.0, 3.0), (3.0, 0.0), (0.2, 2.6)] {
        phone.mark_corner(c, (1.5, 1.4));
    }
    phone.aim(DVec3::new(0.8, 0.0, 0.8), DVec3::new(0.0, FLOOR, 0.0));
    assert_eq!(phone.scan.mark(), Err(Refusal::Room(RoomError::WallsCross)));
}

#[test]
fn undo_steps_back_through_ceiling_closing_and_corners() {
    let mut phone = Phone::new();
    phone.walk(&RECTANGLE, 2.5);
    assert_eq!(phone.scan.undo(), None);
    assert!(phone.scan.result(None).is_err(), "the ceiling is gone");
    assert_eq!(phone.scan.undo(), None);
    assert!(
        phone.scan.result(Some(2.5)).is_err(),
        "the room is open again"
    );
    let removed = phone.scan.undo();
    assert_eq!(removed, Some(phone.anchors[3].id));
    assert_eq!(phone.scan.corner_count(), 3);
}

#[test]
fn a_typed_ceiling_replaces_a_measured_one() {
    let mut phone = Phone::new();
    phone.walk(&RECTANGLE, 2.5);
    let room = phone.scan.result(Some(2.41)).unwrap();
    assert!((room.ceiling_height - 2.41).abs() < 1e-12);
    assert!((room.ceiling_uncertainty - 0.005).abs() < 1e-12);
}

#[test]
fn a_lost_anchor_keeps_its_last_place() {
    let mut phone = Phone::new();
    phone.mark_corner((0.0, 0.0), (2.0, 2.0));
    phone.anchors.clear();
    phone.anchors.push(Anchor {
        id: 99,
        position: DVec3::ONE,
    });
    let view = phone.aim(DVec3::new(1.0, 0.0, 1.0), DVec3::new(2.0, FLOOR, 0.0));
    assert!((view.corners[0] - DVec3::new(0.0, FLOOR, 0.0)).length() < 1e-6);
}

#[test]
fn an_empty_scan_has_no_result() {
    assert!(TapScan::new(false).result(Some(2.5)).is_err());
}

proptest! {
    #[test]
    fn rooms_of_any_size_come_out_right(
        w in 1.8f64..7.0, d in 1.8f64..7.0, h in 2.1f64..3.5,
        x in -3.0f64..3.0, z in -3.0f64..3.0, turn in 0.0f64..6.3, shake in 0.0f64..0.003,
    ) {
        let corners: Vec<_> = [(0.0, 0.0), (w, 0.0), (w, d), (0.0, d)]
            .iter()
            .map(|&(a, b)| {
                let p = DVec2::from_angle(turn).rotate(DVec2::new(a, b)) + DVec2::new(x, z);
                (p.x, p.y)
            })
            .collect();
        let mut phone = Phone::new();
        phone.shake = shake;
        phone.walk(&corners, h);
        let room = phone.scan.result(None).unwrap();
        let u = room.corner_uncertainty * 2f64.sqrt() + 1e-6;
        for (got, want) in lengths(&room.corners).iter().zip([w, d, w, d]) {
            prop_assert!((got - want).abs() < u);
        }
        prop_assert!((room.ceiling_height - h).abs() < room.ceiling_uncertainty + 1e-6);
    }
}

/// Turns the phone away from its target a little more with every frame.
fn turn_away(phone: &mut Phone, eye: DVec3, target: DVec3, frames: u32, step: f64) {
    for i in 1..=frames {
        let mut camera = looking(eye, target);
        camera.rotation *= glam::DQuat::from_rotation_x(step * f64::from(i));
        phone.frame(camera);
    }
}

#[test]
fn the_jolt_of_pressing_the_button_does_not_spoil_a_mark() {
    let mut phone = Phone::new();
    let (eye, target) = (DVec3::new(1.0, 0.0, 0.5), DVec3::new(0.0, FLOOR, 0.0));
    phone.aim(eye, target);
    // Four images, 0.13 s, in which the phone tips by 1.6 degrees.
    turn_away(&mut phone, eye, target, 4, 0.007);
    let Ok(Marked::Corner { at, .. }) = phone.scan.mark() else {
        panic!("the mark was refused");
    };
    assert!(at.distance(target) < 0.005, "{at}");
}

#[test]
fn a_target_left_behind_is_not_marked() {
    let mut phone = Phone::new();
    let (eye, target) = (DVec3::new(1.0, 0.0, 0.5), DVec3::new(0.0, FLOOR, 0.0));
    phone.aim(eye, target);
    turn_away(&mut phone, eye, target, 12, 0.02);
    assert_eq!(phone.scan.mark(), Err(Refusal::Moving));
}

#[test]
fn a_straightened_room_keeps_its_place_and_errors() {
    let mut phone = Phone::new();
    phone.walk(&[(1.0, 1.0), (5.0, 1.03), (4.98, 4.0), (1.0, 4.02)], 2.5);
    let room = phone.scan.result(None).unwrap();
    let square = room.clone().straightened();
    assert!(square.corners[0].length() < 1e-9);
    assert!(square.corners[1].y.abs() < 1e-9 && square.corners[1].x > 0.0);
    assert!((square.corners[2].x - square.corners[1].x).abs() < 1e-9);
    assert!((square.corners[2].y - square.corners[3].y).abs() < 1e-9);
    assert_eq!(square.corner_uncertainty, room.corner_uncertainty);
    assert_eq!(square.ceiling_height, room.ceiling_height);
}

#[test]
fn a_live_wall_is_as_uncertain_as_the_finished_one() {
    let mut phone = Phone::new();
    let (first, second) = ((0.0, 0.0), (4.0, 0.0));
    phone.mark_corner(first, (2.0, 1.5));
    let eye = DVec3::new(3.0, 0.0, 0.7);
    let aim = phone
        .aim(eye, DVec3::new(second.0, FLOOR, second.1))
        .aim
        .unwrap();
    assert!((aim.wall.unwrap() - 4.0).abs() < 1e-6);
    // 3% of 4 m, and a little for each mark.
    assert!(aim.wall_uncertainty > 0.12 && aim.wall_uncertainty < 0.14);
}

#[test]
fn the_live_ceiling_is_as_uncertain_as_the_finished_one() {
    let mut phone = Phone::new();
    phone.walk(&RECTANGLE, 2.5);
    phone.scan.undo();
    let (x, z) = RECTANGLE[1];
    let shown = phone
        .aim(DVec3::new(2.0, 0.0, -1.0), DVec3::new(x, FLOOR + 2.5, z))
        .ceiling
        .unwrap();
    phone.scan.mark().unwrap();
    let room = phone.scan.result(None).unwrap();
    assert!((shown.uncertainty - room.ceiling_uncertainty).abs() < 1e-9);
    assert!(shown.uncertainty > 0.075);
}

fn surface(id: u64, height: f64, area: f64) -> Plane {
    Plane {
        id,
        faces_up: true,
        height,
        area,
    }
}

#[test]
fn small_false_surfaces_below_the_floor_are_ignored() {
    // Reported by a real phone on a real floor: reflections look deeper.
    let mut phone = Phone::new();
    let mut floor = |planes: Vec<Plane>| {
        phone.planes = planes;
        phone
            .aim(DVec3::new(1.0, 0.0, 1.0), DVec3::new(0.0, FLOOR, 0.0))
            .floor
    };
    let real = surface(1, FLOOR, 26.7);
    assert_eq!(
        floor(vec![surface(2, FLOOR - 0.09, 2.3), real]),
        Some(FLOOR)
    );
    assert_eq!(
        floor(vec![surface(2, FLOOR - 0.12, 0.3), real]),
        Some(FLOOR)
    );
    // Too large to be a speck, but the floor next to it is larger.
    let half = surface(3, FLOOR - 0.11, 6.9);
    assert_eq!(floor(vec![half, surface(1, FLOOR, 12.8)]), Some(FLOOR));
    // Deep and small.
    assert_eq!(
        floor(vec![surface(4, FLOOR - 0.27, 1.3), real]),
        Some(FLOOR)
    );
}

#[test]
fn a_bed_larger_than_the_free_floor_is_not_the_floor() {
    let mut phone = Phone::new();
    phone.planes = vec![surface(1, FLOOR + 0.5, 3.2), surface(2, FLOOR, 0.6)];
    let view = phone.aim(DVec3::new(1.0, 0.0, 1.0), DVec3::new(0.0, FLOOR, 0.0));
    assert_eq!(view.floor, Some(FLOOR));
}

#[test]
fn a_phone_that_lost_every_corner_says_so() {
    // After a pause, ARCore calls its tracking good while it is somewhere else.
    let mut phone = Phone::new();
    for corner in &RECTANGLE[..2] {
        phone.mark_corner(*corner, (1.0, -0.5));
    }
    let (eye, target) = (DVec3::new(2.0, 0.0, 0.0), DVec3::new(3.2, FLOOR, 1.1));
    assert_eq!(phone.aim(eye, target).hint, Hint::MarkCorner);

    let known = std::mem::take(&mut phone.anchors);
    phone.planes = vec![surface(9, FLOOR - 0.3, 1.0)];
    let view = phone.aim(eye, target);
    assert_eq!(view.hint, Hint::Lost);
    assert_eq!(view.floor, Some(FLOOR));
    assert_eq!(phone.scan.mark(), Err(Refusal::NotTracking));

    phone.anchors = known;
    phone.planes = vec![floor_plane()];
    assert_eq!(phone.aim(eye, target).hint, Hint::MarkCorner);
    assert!(phone.scan.mark().is_ok());
}

#[test]
fn an_anchor_only_tells_how_far_the_corner_moved() {
    // In a recording made by an older version, anchors sit where that version
    // put them, not where this one would.
    let mut phone = Phone::new();
    phone.mark_corner(RECTANGLE[0], (1.0, -0.5));
    phone.anchors[0].position += DVec3::new(0.04, -0.1, 0.03);
    phone.mark_corner(RECTANGLE[1], (1.0, -0.5));
    phone.anchors[0].position += DVec3::new(0.02, 0.0, 0.0);
    let view = phone.aim(DVec3::new(2.0, 0.0, 0.0), DVec3::new(3.2, FLOOR, 1.1));
    let expected = DVec3::new(RECTANGLE[0].0 + 0.02, FLOOR, RECTANGLE[0].1);
    assert!(
        view.corners[0].distance(expected) < 1e-6,
        "{}",
        view.corners[0]
    );
}

fn overhead(height: f64, area: f64) -> Plane {
    Plane {
        id: 50,
        faces_up: false,
        height,
        area,
    }
}

/// Four corners marked and the room closed, the ceiling still open.
fn closed_room() -> Phone {
    let mut phone = Phone::new();
    for c in RECTANGLE {
        phone.mark_corner(c, (1.0, -0.5));
    }
    assert_eq!(phone.mark_corner(RECTANGLE[0], (1.0, -0.5)), Marked::Closed);
    phone
}

const EYE: DVec3 = DVec3::new(1.0, 0.0, -0.5);
const AHEAD: DVec3 = DVec3::new(3.0, 0.2, 0.0);

#[test]
fn a_ceiling_the_phone_sees_by_itself_needs_no_mark() {
    let mut phone = closed_room();
    phone.planes.push(overhead(FLOOR + 2.6, 0.5));
    assert_ne!(
        phone.aim(EYE, AHEAD).hint,
        Hint::Finished,
        "still too small"
    );
    phone.planes[1] = overhead(FLOOR + 2.6, 2.0);
    let view = phone.aim(EYE, AHEAD);
    assert_eq!(view.hint, Hint::Finished);
    let room = phone.scan.result(None).unwrap();
    assert!((room.ceiling_height - 2.6).abs() < 1e-9);
    assert!(room.ceiling_uncertainty > 0.03);
}

#[test]
fn a_wrong_ceiling_can_be_taken_back() {
    let mut phone = closed_room();
    phone.planes.push(overhead(FLOOR + 2.1, 2.0));
    assert_eq!(phone.aim(EYE, AHEAD).hint, Hint::Finished);
    phone.scan.undo();
    // It does not come back by itself, but the user can still mark the real one.
    assert_ne!(phone.aim(EYE, AHEAD).hint, Hint::Finished);
    phone.aim(EYE, DVec3::new(3.2, FLOOR + 2.5, -2.0));
    phone.scan.mark().unwrap();
    assert!((phone.scan.result(None).unwrap().ceiling_height - 2.5).abs() < 1e-6);
}

#[test]
fn losing_the_way_at_the_ceiling_keeps_the_room() {
    // Seen on a real phone: a white ceiling, 15 s without tracking, then a new
    // world without the old marks. The scan could never be finished.
    let mut phone = closed_room();
    let before = phone.scan.result(Some(2.5)).unwrap().corners;
    phone.tracking = Tracking::TooPlain;
    phone.anchors.clear();
    phone.planes.clear();
    assert_eq!(phone.aim(EYE, AHEAD).hint, Hint::TooPlain);
    phone.tracking = Tracking::Good;
    let view = phone.aim(EYE, AHEAD);
    assert_eq!(view.hint, Hint::PointAtCeiling);
    assert!(view.is_elsewhere, "the marks are no longer where they were");

    // The new world counts heights from another place.
    phone.planes = vec![surface(38, FLOOR + 0.2, 3.0), overhead(FLOOR + 2.9, 5.0)];
    assert_eq!(phone.aim(EYE, AHEAD).hint, Hint::Finished);
    let room = phone.scan.result(None).unwrap();
    assert!((room.ceiling_height - 2.7).abs() < 1e-9);
    assert_eq!(room.corners, before);
}

#[test]
fn a_phone_that_finds_its_way_back_can_aim_at_the_ceiling_again() {
    // Seen on a real phone: lost for 8 s at the ceiling, then all marks were
    // back, and every ceiling mark was still refused.
    let mut phone = closed_room();
    let anchors = std::mem::take(&mut phone.anchors);
    let planes = std::mem::take(&mut phone.planes);
    assert!(phone.aim(EYE, AHEAD).is_elsewhere);
    phone.anchors = anchors;
    phone.planes = planes;
    let view = phone.aim(EYE, DVec3::new(3.2, FLOOR + 2.5, -2.0));
    assert!(!view.is_elsewhere);
    assert_eq!(view.hint, Hint::MarkCeiling);
    phone.scan.mark().unwrap();
    assert!((phone.scan.result(None).unwrap().ceiling_height - 2.5).abs() < 1e-6);
}

#[test]
fn the_ceiling_can_be_aimed_at_above_any_wall() {
    // RECTANGLE has a wall along z = -2, with no corner near x = 1.
    let mut phone = closed_room();
    let view = phone.aim(EYE, DVec3::new(1.0, FLOOR + 2.5, -2.0));
    assert_eq!(view.hint, Hint::MarkCeiling);
    let aim = view.ceiling.unwrap();
    assert!((aim.height - 2.5).abs() < 1e-6);
    assert!(aim.foot.distance(DVec3::new(1.0, FLOOR, -2.0)) < 1e-6);
    // A wall is only as well known as its corners, so this says less.
    let above_corner = phone.aim(EYE, DVec3::new(3.2, FLOOR + 2.5, -2.0));
    assert!(aim.uncertainty > 0.0 && above_corner.ceiling.is_some());
    phone.aim(EYE, DVec3::new(1.0, FLOOR + 2.5, -2.0));
    phone.scan.mark().unwrap();
    assert!((phone.scan.result(None).unwrap().ceiling_height - 2.5).abs() < 1e-6);
}

#[test]
fn straight_up_is_not_where_a_wall_meets_the_ceiling() {
    let mut phone = closed_room();
    let view = phone.aim(EYE, EYE + DVec3::new(0.05, 1.0, 0.0));
    assert_eq!(view.hint, Hint::AimAboveCorner);
    assert_eq!(phone.scan.mark(), Err(Refusal::NotAboveCorner));
}
