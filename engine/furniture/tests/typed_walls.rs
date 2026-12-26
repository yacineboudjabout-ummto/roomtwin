//! A wall measured with a tape is exact, even in a scanned room.

mod common;

use common::*;
use furniture::{Accuracy, Axis, DoorSwing, FitReport, Item, Verdict, check_fit};
use geometry::RoomShape;
use glam::DVec2;

const NO_DOORS: &[DoorSwing] = &[];

/// A scan before calibration.
fn scanned(typed_walls: &[usize]) -> Accuracy<'_> {
    Accuracy {
        corner_m: 0.02,
        scale: 0.03,
        ceiling_m: 0.08,
        item_m: 0.005,
        typed_walls,
        guessed_walls: &[],
    }
}

fn check(room: &RoomShape, items: &[Item], typed: &[usize]) -> FitReport {
    check_fit(room, NO_DOORS, items, 0, scanned(typed))
}

/// 5 cm shorter than the 4 m wall.
fn long_shelf() -> Item {
    cube((3.95, 0.4, 1.0), (2.0, 0.3))
}

#[test]
fn a_tight_answer_names_the_wall_that_would_settle_it() {
    let report = check(&room(), &[long_shelf()], &[]);
    assert_eq!(report.verdict, Verdict::Tight);
    assert_eq!(report.axis, Axis::Width);
    // Walls 0 and 2 both have that length. The shelf stands at wall 0.
    assert_eq!(report.settled_by, Some(0));
}

#[test]
fn measuring_that_wall_settles_it() {
    for wall in [0, 2] {
        let report = check(&room(), &[long_shelf()], &[wall]);
        assert_eq!(report.verdict, Verdict::Fits, "wall {wall}");
        assert!((report.uncertainty - 0.005 * 2f64.sqrt()).abs() < 1e-9);
        assert_eq!(report.settled_by, None);
    }
}

#[test]
fn a_typed_wall_says_nothing_about_other_directions() {
    let report = check(&room(), &[long_shelf()], &[1, 3]);
    assert_eq!(report.verdict, Verdict::Tight);
    assert_eq!(report.settled_by, Some(0));
}

#[test]
fn a_space_next_to_furniture_is_not_settled_by_a_wall() {
    // 1 m of cupboard, then 2.95 m of shelf along the same wall.
    let items = [
        cube((2.95, 0.4, 1.0), (2.5, 0.3)),
        cube((1.0, 0.6, 2.0), (0.5, 0.3)),
    ];
    let report = check(&room(), &items, &[0]);
    assert_eq!(report.verdict, Verdict::Tight);
    assert_eq!(report.settled_by, None);
}

#[test]
fn a_leaning_wall_is_not_settled_by_one_length() {
    let mut room = room();
    // Wall 1 leans, so the room is wider at wall 0 than at wall 2.
    room.corners[2] = DVec2::new(3.6, 3.0);
    let shelf = cube((3.88, 0.4, 1.0), (1.96, 0.3));
    let report = check(&room, &[shelf], &[0]);
    assert!(report.uncertainty > 0.05);
    assert_eq!(report.settled_by, None);
}

#[test]
fn a_drawn_room_needs_no_further_measuring() {
    let accuracy = Accuracy {
        corner_m: 0.005 / 2f64.sqrt(),
        scale: 0.0,
        ceiling_m: 0.005,
        item_m: 0.005,
        typed_walls: &[],
        guessed_walls: &[],
    };
    let shelf = cube((3.996, 0.4, 1.0), (2.0, 0.3));
    let report = check_fit(&room(), NO_DOORS, &[shelf], 0, accuracy);
    assert_eq!(report.verdict, Verdict::Tight);
    assert_eq!(report.settled_by, None);
}

#[test]
fn a_clear_answer_asks_for_nothing() {
    for width in [2.0, 5.0] {
        let report = check(&room(), &[cube((width, 0.4, 1.0), (2.0, 0.3))], &[]);
        assert_ne!(report.verdict, Verdict::Tight);
        assert_eq!(report.settled_by, None);
    }
}

#[test]
fn a_space_up_to_a_guessed_wall_is_uncertain() {
    let guessed = |walls| Accuracy {
        scale: 0.0,
        guessed_walls: walls,
        ..scanned(&[])
    };
    // 20 cm to spare between walls 3 and 1.
    let shelf = [cube((3.8, 0.4, 1.0), (2.0, 0.3))];
    let known = check_fit(&room(), NO_DOORS, &shelf, 0, guessed(&[]));
    assert_eq!(known.verdict, Verdict::Fits);
    let one = check_fit(&room(), NO_DOORS, &shelf, 0, guessed(&[1]));
    assert!(one.uncertainty > 0.15);
    let both = check_fit(&room(), NO_DOORS, &shelf, 0, guessed(&[1, 3]));
    assert_eq!(both.verdict, Verdict::Tight);
    assert_eq!(both.settled_by, Some(0));
}
