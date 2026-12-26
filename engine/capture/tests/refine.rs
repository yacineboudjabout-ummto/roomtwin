//! Straightening and calibrating a scanned room.

use capture::{Calibration, calibrate, straighten};
use geometry::RoomShape;
use glam::DVec2;
use proptest::prelude::*;

fn p(x: f64, z: f64) -> DVec2 {
    DVec2::new(x, z)
}

fn angle(corners: &[DVec2], i: usize) -> f64 {
    let n = corners.len();
    let (a, b, c) = (corners[(i + n - 1) % n], corners[i], corners[(i + 1) % n]);
    (b - a).angle_to(c - b).to_degrees()
}

#[test]
fn almost_square_corners_become_square() {
    let tapped = [p(0.0, 0.0), p(4.2, 0.04), p(4.17, 3.1), p(-0.02, 3.06)];
    let square = straighten(&tapped, 0.06);
    for i in 0..4 {
        assert!(
            (angle(&square, i) - 90.0).abs() < 1e-6,
            "{}",
            angle(&square, i)
        );
    }
    for (a, b) in tapped.iter().zip(&square) {
        assert!(a.distance(*b) < 0.05);
    }
}

#[test]
fn a_room_that_is_really_out_of_square_is_not_forced() {
    // One wall is 2 degrees off: 15 cm at its far end, much more than a mark
    // that is good to 2 cm can be wrong by.
    let tapped = [p(0.0, 0.0), p(4.0, 0.0), p(4.0, 3.0), p(0.0, 3.15)];
    assert_eq!(straighten(&tapped, 0.04), tapped);
}

#[test]
fn a_wall_that_is_really_slanted_stays_slanted() {
    // The right wall leans by 14 degrees.
    let tapped = [p(0.0, 0.0), p(4.0, 0.0), p(3.2, 3.2), p(0.0, 3.2)];
    let after = straighten(&tapped, 0.06);
    for (a, b) in tapped.iter().zip(&after) {
        assert!(a.distance(*b) < 1e-9);
    }
}

#[test]
fn one_slanted_wall_does_not_stop_the_others() {
    let tapped = [p(0.0, 0.0), p(4.0, 0.05), p(3.2, 3.2), p(0.03, 3.17)];
    let after = straighten(&tapped, 0.06);
    assert!((angle(&after, 0) - 90.0).abs() < 1e-6);
    assert!((angle(&after, 3) - 90.0).abs() < 1e-6);
    assert!((angle(&after, 1) - 90.0).abs() > 5.0);
}

#[test]
fn two_walls_in_one_line_are_kept() {
    let tapped = [
        p(0.0, 0.0),
        p(2.0, 0.02),
        p(4.0, 0.0),
        p(4.0, 3.0),
        p(0.0, 3.0),
    ];
    let after = straighten(&tapped, 0.06);
    assert_eq!(after.len(), 5);
    assert!(after.iter().all(|c| c.is_finite()));
    assert!((after[1].x - 2.0).abs() < 0.02);
}

fn scanned() -> (RoomShape, Calibration) {
    let mut room = RoomShape::rectangle(4.0, 3.0, 2.4);
    room.openings.push(geometry::WallOpening {
        wall: 0,
        offset: 1.0,
        width: 0.8,
        height: 2.0,
        sill: 0.0,
    });
    let before = Calibration {
        corner_m: 0.02,
        scale: 0.03,
        ceiling_m: 0.04,
        ceiling_typed: false,
        factor: 1.0,
    };
    (room, before)
}

#[test]
fn one_real_wall_corrects_the_whole_room() {
    let (room, before) = scanned();
    let (after, result) = calibrate(&room, before, 0, 4.2, 0.005).unwrap();
    assert!((result.factor - 1.05).abs() < 1e-12);
    assert!((after.wall_length(0) - 4.2).abs() < 1e-9);
    assert!((after.wall_length(1) - 3.15).abs() < 1e-9);
    assert!((after.ceiling_height - 2.52).abs() < 1e-9);
    assert!(result.ceiling_m < before.ceiling_m);
}

#[test]
fn numbers_read_from_a_tape_are_not_scaled() {
    let (room, mut before) = scanned();
    before.ceiling_typed = true;
    before.ceiling_m = 0.005;
    let (after, result) = calibrate(&room, before, 0, 4.2, 0.005).unwrap();
    assert_eq!(after.ceiling_height, room.ceiling_height);
    assert_eq!(result.ceiling_m, 0.005);
    // Doors and windows are always typed.
    assert_eq!(after.openings, room.openings);
}

#[test]
fn a_door_that_no_longer_fits_its_wall_is_reported() {
    let (mut room, before) = scanned();
    room.openings[0].offset = 3.1;
    assert!(calibrate(&room, before, 0, 3.8, 0.005).is_err());
}

#[test]
fn calibrating_lowers_the_scale_error_but_not_the_corner_error() {
    let (room, before) = scanned();
    let (_, long) = calibrate(&room, before, 0, 4.0, 0.005).unwrap();
    // Two corners of 2 cm and half a centimetre of tape, over 4 m.
    let expected = (2.0 * 0.02f64.powi(2) + 0.005f64.powi(2)).sqrt() / 4.0;
    assert!((long.scale - expected).abs() < 1e-12);
    assert!((long.corner_m - 0.02).abs() < 1e-12);
    // A short wall says less about the scale.
    let (_, short) = calibrate(&room, before, 1, 3.0, 0.005).unwrap();
    assert!(short.scale > long.scale);
}

#[test]
fn a_poor_calibration_never_makes_a_good_one_worse() {
    let (room, mut before) = scanned();
    before.scale = 0.001;
    let (_, result) = calibrate(&room, before, 1, 3.0, 0.005).unwrap();
    assert!(result.scale <= 0.001);
}

#[test]
fn impossible_lengths_are_refused() {
    let (room, before) = scanned();
    for bad in [0.0, -1.0, f64::NAN, 400.0] {
        assert!(calibrate(&room, before, 0, bad, 0.005).is_err());
    }
    assert!(calibrate(&room, before, 9, 4.0, 0.005).is_err());
}

proptest! {
    #[test]
    fn straightening_never_moves_a_corner_far(
        w in 2.0f64..6.0, d in 2.0f64..6.0,
        noise in prop::collection::vec(-0.03f64..0.03, 8), turn in 0.0f64..6.3,
    ) {
        let spin = DVec2::from_angle(turn);
        let tapped: Vec<_> = [(0.0, 0.0), (w, 0.0), (w, d), (0.0, d)].iter().enumerate()
            .map(|(i, &(x, z))| spin.rotate(p(x + noise[i * 2], z + noise[i * 2 + 1])))
            .collect();
        let after = straighten(&tapped, 0.1);
        for (a, b) in tapped.iter().zip(&after) {
            prop_assert!(a.distance(*b) < 0.1);
        }
        for i in 0..4 {
            prop_assert!((angle(&after, i).abs() - 90.0).abs() < 1e-6);
        }
    }
}
