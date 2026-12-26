//! Behaviour of room outlines on the floor plane. Units are metres.

use geometry::{
    OutlineError, OutlineUncertainty, Winding, floor_area, measure_outline, signed_area, winding,
};
use glam::DVec2;
use proptest::prelude::*;

fn pts(raw: &[(f64, f64)]) -> Vec<DVec2> {
    raw.iter().map(|&(x, z)| DVec2::new(x, z)).collect()
}

fn close(a: f64, b: f64) -> bool {
    (a - b).abs() < 1e-9
}

/// 4.2 m along x by 3.1 m along z.
fn rectangle() -> Vec<DVec2> {
    pts(&[(0.0, 0.0), (4.2, 0.0), (4.2, 3.1), (0.0, 3.1)])
}

#[test]
fn rectangle_area_is_width_times_depth() {
    assert!(close(floor_area(&rectangle()).unwrap(), 13.02));
}

#[test]
fn l_shaped_room_excludes_the_missing_corner() {
    // 4 x 4 with a 2 x 2 corner removed.
    let room = pts(&[
        (0.0, 0.0),
        (4.0, 0.0),
        (4.0, 2.0),
        (2.0, 2.0),
        (2.0, 4.0),
        (0.0, 4.0),
    ]);
    assert!(close(floor_area(&room).unwrap(), 12.0));
}

#[test]
fn winding_tells_the_two_directions_apart() {
    let mut room = rectangle();
    assert_eq!(winding(&room), Ok(Winding::CounterClockwise));
    room.reverse();
    assert_eq!(winding(&room), Ok(Winding::Clockwise));
}

#[test]
fn reversing_corners_flips_the_sign_only() {
    let mut room = rectangle();
    let forward = signed_area(&room).unwrap();
    room.reverse();
    assert!(close(signed_area(&room).unwrap(), -forward));
}

#[test]
fn a_room_far_from_the_origin_keeps_its_precision() {
    let far: Vec<_> = rectangle()
        .iter()
        .map(|p| *p + DVec2::splat(1.0e6))
        .collect();
    assert!((floor_area(&far).unwrap() - 13.02).abs() < 1e-6);
}

#[test]
fn two_corners_are_not_a_room() {
    let line = pts(&[(0.0, 0.0), (1.0, 0.0)]);
    assert_eq!(
        floor_area(&line),
        Err(OutlineError::TooFewCorners { found: 2 })
    );
}

#[test]
fn a_nan_corner_is_reported_by_index() {
    let bad = pts(&[(0.0, 0.0), (1.0, f64::NAN), (1.0, 1.0)]);
    assert_eq!(floor_area(&bad), Err(OutlineError::NotFinite { index: 1 }));
}

#[test]
fn corners_on_one_line_enclose_nothing() {
    let flat = pts(&[(0.0, 0.0), (1.0, 1.0), (2.0, 2.0)]);
    assert_eq!(winding(&flat), Err(OutlineError::NoArea));
}

fn uncertainty(corner_m: f64, scale: f64) -> OutlineUncertainty {
    OutlineUncertainty { corner_m, scale }
}

#[test]
fn walls_are_measured_in_corner_order_including_the_closing_wall() {
    let m = measure_outline(&rectangle(), uncertainty(0.0, 0.0)).unwrap();
    let lengths: Vec<_> = m.walls.iter().map(|w| w.value).collect();
    for (got, want) in lengths.iter().zip([4.2, 3.1, 4.2, 3.1]) {
        assert!(close(*got, want), "{lengths:?}");
    }
    assert_eq!(lengths.len(), 4);
}

#[test]
fn scale_error_grows_with_length_and_twice_as_fast_with_area() {
    let m = measure_outline(&rectangle(), uncertainty(0.0, 0.03)).unwrap();
    assert!(close(m.walls[0].uncertainty, 0.126)); // 3% of 4.2 m
    assert!(close(m.area.uncertainty, 0.7812)); // 6% of 13.02 m2
}

#[test]
fn corner_error_is_the_same_for_every_wall_and_adds_over_two_corners() {
    let m = measure_outline(&rectangle(), uncertainty(0.01, 0.0)).unwrap();
    for wall in &m.walls {
        assert!(close(wall.uncertainty, 0.01 * 2f64.sqrt()));
    }
    // For a rectangle the area error is corner error times the diagonal.
    assert!(close(m.area.uncertainty, 0.01 * 4.2f64.hypot(3.1)));
}

#[test]
fn independent_errors_combine_as_root_of_squares() {
    let m = measure_outline(&rectangle(), uncertainty(0.01, 0.03)).unwrap();
    assert!(close(
        m.walls[0].uncertainty,
        0.126f64.hypot(0.01 * 2f64.sqrt())
    ));
}

#[test]
fn measuring_gives_the_same_answer_in_both_directions() {
    let mut room = rectangle();
    room.reverse();
    let m = measure_outline(&room, uncertainty(0.01, 0.0)).unwrap();
    assert!(close(m.area.value, 13.02));
    assert!(m.area.uncertainty > 0.0);
}

#[test]
fn impossible_uncertainty_is_refused() {
    for bad in [uncertainty(-0.01, 0.0), uncertainty(0.0, f64::NAN)] {
        assert_eq!(
            measure_outline(&rectangle(), bad),
            Err(OutlineError::InvalidUncertainty)
        );
    }
}

#[test]
fn a_flat_outline_cannot_be_measured() {
    let flat = pts(&[(0.0, 0.0), (1.0, 1.0), (2.0, 2.0)]);
    assert_eq!(
        measure_outline(&flat, uncertainty(0.01, 0.0)),
        Err(OutlineError::NoArea)
    );
}

proptest! {
    #[test]
    fn area_ignores_position_rotation_and_first_corner(
        w in 0.5f64..20.0, d in 0.5f64..20.0,
        dx in -50.0f64..50.0, dz in -50.0f64..50.0,
        angle in 0.0f64..std::f64::consts::TAU, start in 0usize..4,
    ) {
        let turn = DVec2::from_angle(angle);
        let mut room: Vec<_> = pts(&[(0.0, 0.0), (w, 0.0), (w, d), (0.0, d)])
            .into_iter()
            .map(|p| turn.rotate(p) + DVec2::new(dx, dz))
            .collect();
        room.rotate_left(start);
        prop_assert!((signed_area(&room).unwrap() - w * d).abs() < 1e-7);
    }
}

#[test]
fn a_wall_read_from_a_tape_is_as_exact_as_the_tape() {
    let scanned = uncertainty(0.02, 0.03);
    let m = measure_outline(&rectangle(), scanned)
        .unwrap()
        .with_typed_walls(&[1, 9]);
    assert!((m.walls[1].uncertainty - geometry::TYPED_M).abs() < 1e-12);
    assert!(m.walls[0].uncertainty > 0.03);
    // A wall that is already known better keeps its own error.
    let exact = measure_outline(&rectangle(), uncertainty(0.0, 0.0))
        .unwrap()
        .with_typed_walls(&[1]);
    assert_eq!(exact.walls[1].uncertainty, 0.0);
}

#[test]
fn a_guessed_wall_makes_its_neighbours_uncertain() {
    // Wall 1 may stand anywhere within 15 cm, so walls 0 and 2 may be that much
    // longer or shorter. Its own length depends on walls 0 and 2, which are known.
    let m = measure_outline(&rectangle(), uncertainty(0.02, 0.0))
        .unwrap()
        .with_guessed_walls(&[1, 9]);
    let known = 0.02 * 2f64.sqrt();
    for wall in [0, 2] {
        assert!((m.walls[wall].uncertainty - known.hypot(geometry::GUESSED_M)).abs() < 1e-12);
    }
    for wall in [1, 3] {
        assert!((m.walls[wall].uncertainty - known).abs() < 1e-12);
    }
    // 15 cm along 3 m of wall, or whatever this wall measures.
    let plain = measure_outline(&rectangle(), uncertainty(0.02, 0.0)).unwrap();
    let extra = geometry::GUESSED_M * m.walls[1].value;
    assert!((m.area.uncertainty - plain.area.uncertainty.hypot(extra)).abs() < 1e-9);
}
