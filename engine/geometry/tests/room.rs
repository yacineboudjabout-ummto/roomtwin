//! Rules a room must obey, and edits that keep it valid.

use geometry::{OutlineError, RoomError, RoomShape, WallOpening, floor_area, snap_corner};
use glam::DVec2;
use proptest::prelude::*;

fn p(x: f64, z: f64) -> DVec2 {
    DVec2::new(x, z)
}

fn near(a: DVec2, b: DVec2) -> bool {
    a.distance(b) < 1e-9
}

fn opening(wall: usize, offset: f64, width: f64) -> WallOpening {
    WallOpening {
        wall,
        offset,
        width,
        height: 1.2,
        sill: 0.9,
    }
}

/// 4 m by 3 m with a window in wall 0 and an opening in wall 2.
fn room() -> RoomShape {
    let mut room = RoomShape::rectangle(4.0, 3.0, 2.5);
    room.openings = vec![opening(0, 1.0, 1.5), opening(2, 0.5, 0.9)];
    room
}

#[test]
fn starting_shapes_are_valid_and_have_the_typed_size() {
    let rectangle = RoomShape::rectangle(4.2, 3.1, 2.5);
    assert_eq!(rectangle.check(), Ok(()));
    assert!((floor_area(&rectangle.corners).unwrap() - 13.02).abs() < 1e-9);

    let l = RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5);
    assert_eq!(l.check(), Ok(()));
    assert_eq!(l.corners.len(), 6);
    assert!((floor_area(&l.corners).unwrap() - 13.0).abs() < 1e-9);
}

#[test]
fn walls_that_cross_are_refused() {
    let mut bow_tie = RoomShape::rectangle(4.0, 3.0, 2.5);
    bow_tie.corners.swap(2, 3);
    // Uneven, so that the two halves do not cancel to zero area.
    bow_tie.corners[2] = p(-1.0, 3.0);
    assert_eq!(bow_tie.check(), Err(RoomError::WallsCross));
}

#[test]
fn a_corner_touching_another_wall_is_refused() {
    let shape = RoomShape {
        corners: vec![
            p(0.0, 0.0),
            p(4.0, 0.0),
            p(4.0, 3.0),
            p(2.0, 0.0),
            p(0.0, 3.0),
        ],
        ceiling_height: 2.5,
        openings: vec![],
    };
    assert_eq!(shape.check(), Err(RoomError::WallsCross));
}

#[test]
fn a_wall_folded_back_on_itself_is_refused() {
    let shape = RoomShape {
        corners: vec![
            p(0.0, 0.0),
            p(4.0, 0.0),
            p(4.0, 3.0),
            p(4.0, 2.0),
            p(0.0, 3.0),
        ],
        ceiling_height: 2.5,
        openings: vec![],
    };
    assert_eq!(shape.check(), Err(RoomError::WallsCross));
}

#[test]
fn sizes_that_must_be_typing_mistakes_are_refused() {
    assert_eq!(
        RoomShape::rectangle(0.042, 3.1, 2.5).check(),
        Err(RoomError::WallTooShort { wall: 0 })
    );
    assert_eq!(
        RoomShape::rectangle(420.0, 3.1, 2.5).check(),
        Err(RoomError::WallTooLong { wall: 0 })
    );
    for height in [0.25, 25.0, f64::NAN] {
        assert_eq!(
            RoomShape::rectangle(4.0, 3.0, height).check(),
            Err(RoomError::CeilingOutOfRange)
        );
    }
}

#[test]
fn corners_in_the_wrong_order_are_refused() {
    let mut reversed = RoomShape::rectangle(4.0, 3.0, 2.5);
    reversed.corners.reverse();
    assert_eq!(reversed.check(), Err(RoomError::WallsCross));
}

#[test]
fn openings_must_fit_their_wall() {
    let with = |o: WallOpening| RoomShape {
        openings: vec![o],
        ..RoomShape::rectangle(4.0, 3.0, 2.5)
    };
    assert_eq!(with(opening(0, 2.5, 1.5)).check(), Ok(()));
    assert_eq!(
        with(opening(0, 2.6, 1.5)).check(),
        Err(RoomError::OpeningOutsideWall { opening: 0 })
    );
    assert_eq!(
        with(opening(9, 0.0, 1.0)).check(),
        Err(RoomError::OpeningOutsideWall { opening: 0 })
    );
    let tall = WallOpening {
        height: 1.7,
        ..opening(0, 0.0, 1.0)
    };
    assert_eq!(
        with(tall).check(),
        Err(RoomError::OpeningTooTall { opening: 0 })
    );
}

#[test]
fn two_openings_cannot_share_the_same_piece_of_wall() {
    let mut shape = room();
    shape.openings = vec![opening(0, 0.5, 1.0), opening(0, 1.4, 1.0)];
    assert_eq!(
        shape.check(),
        Err(RoomError::OpeningsOverlap {
            first: 0,
            second: 1
        })
    );
    // One above the other is fine.
    shape.openings = vec![
        WallOpening {
            wall: 0,
            offset: 0.5,
            width: 1.0,
            height: 0.5,
            sill: 0.2,
        },
        WallOpening {
            wall: 0,
            offset: 0.5,
            width: 1.0,
            height: 0.5,
            sill: 1.5,
        },
    ];
    assert_eq!(shape.check(), Ok(()));
}

#[test]
fn typing_a_wall_length_keeps_a_rectangle_square() {
    let wider = room().with_wall_length(0, 5.0).unwrap();
    assert!(near(wider.corners[1], p(5.0, 0.0)));
    assert!(near(wider.corners[2], p(5.0, 3.0)));
    assert!(near(wider.corners[0], p(0.0, 0.0)));
    assert!(near(wider.corners[3], p(0.0, 3.0)));
}

#[test]
fn doors_and_windows_stay_where_they_are_when_a_wall_moves() {
    // The opening in wall 2 starts 0.5 m from corner 2, at x = 3.5.
    let wider = room().with_wall_length(0, 5.0).unwrap();
    assert!((wider.openings[1].offset - 1.5).abs() < 1e-9);
    assert!((wider.openings[0].offset - 1.0).abs() < 1e-9);
}

#[test]
fn an_opening_slides_along_when_its_place_disappears() {
    // At 3.2 m wide the opening at x 2.6 to 3.5 must slide to fit.
    let narrower = room().with_wall_length(0, 3.2).unwrap();
    assert!(narrower.openings[1].offset.abs() < 1e-9);
    assert_eq!(narrower.check(), Ok(()));
}

#[test]
fn a_wall_cannot_become_shorter_than_its_window() {
    assert_eq!(
        room().with_wall_length(0, 1.4),
        Err(RoomError::OpeningOutsideWall { opening: 0 })
    );
}

#[test]
fn moving_a_corner_changes_only_that_corner() {
    let moved = room().with_corner_moved(2, p(4.5, 3.4)).unwrap();
    assert!(near(moved.corners[2], p(4.5, 3.4)));
    assert!(near(moved.corners[1], p(4.0, 0.0)));
}

#[test]
fn a_corner_cannot_be_dragged_through_a_wall() {
    assert_eq!(
        RoomShape::rectangle(4.0, 3.0, 2.5).with_corner_moved(2, p(1.0, -1.0)),
        Err(RoomError::WallsCross)
    );
}

#[test]
fn adding_a_corner_splits_the_wall_and_its_openings() {
    let mut shape = room();
    shape.openings = vec![
        opening(0, 0.2, 1.0),
        opening(0, 2.5, 1.0),
        opening(1, 0.3, 1.0),
    ];
    let split = shape.with_corner_added(0, 2.0).unwrap();
    assert_eq!(split.corners.len(), 5);
    assert!(near(split.corners[1], p(2.0, 0.0)));
    let walls: Vec<_> = split.openings.iter().map(|o| (o.wall, o.offset)).collect();
    assert_eq!(walls, [(0, 0.2), (1, 0.5), (2, 0.3)]);
    assert_eq!(
        shape.with_corner_added(0, 0.7),
        Err(RoomError::CornerHoldsOpening)
    );
}

#[test]
fn removing_a_corner_joins_two_walls() {
    let split = RoomShape {
        openings: vec![opening(3, 0.1, 1.0)],
        ..RoomShape::rectangle(4.0, 3.0, 2.5)
    }
    .with_corner_added(0, 2.0)
    .unwrap();
    let joined = split.with_corner_removed(1).unwrap();
    assert_eq!(joined.corners.len(), 4);
    assert_eq!(joined.openings[0].wall, 3);
}

#[test]
fn removing_the_first_corner_keeps_openings_on_their_walls() {
    let mut l = RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5);
    l.openings = vec![opening(1, 0.2, 1.0)];
    let before = l.corners[1];
    let cut = l.with_corner_removed(0).unwrap();
    let wall = cut.openings[0].wall;
    assert!(near(cut.corners[wall], before));
}

#[test]
fn a_corner_beside_an_opening_or_in_a_triangle_cannot_be_removed() {
    assert_eq!(
        room().with_corner_removed(0),
        Err(RoomError::CornerHoldsOpening)
    );
    let triangle = RoomShape {
        corners: vec![p(0.0, 0.0), p(3.0, 0.0), p(0.0, 3.0)],
        ceiling_height: 2.5,
        openings: vec![],
    };
    assert_eq!(
        triangle.with_corner_removed(0),
        Err(RoomError::Outline(OutlineError::TooFewCorners { found: 2 }))
    );
}

#[test]
fn edits_to_walls_that_do_not_exist_are_refused() {
    assert_eq!(room().with_wall_length(4, 2.0), Err(RoomError::NoSuchPart));
    assert_eq!(
        room().with_corner_moved(4, p(0.0, 0.0)),
        Err(RoomError::NoSuchPart)
    );
    assert_eq!(room().with_corner_added(4, 1.0), Err(RoomError::NoSuchPart));
    assert_eq!(room().with_corner_removed(4), Err(RoomError::NoSuchPart));
}

#[test]
fn a_dragged_corner_snaps_square_with_its_neighbours() {
    let shape = RoomShape::rectangle(4.0, 3.0, 2.5);
    let snap = snap_corner(&shape, 2, p(4.06, 3.52), 0.1).unwrap();
    assert!(near(snap.position, p(4.0, 3.52)));
    assert!(snap.aligned);
    let free = snap_corner(&shape, 2, p(4.3033, 3.5178), 0.1).unwrap();
    assert!(near(free.position, p(4.30, 3.52)));
    assert!(!free.aligned);
}

proptest! {
    #[test]
    fn every_accepted_edit_leaves_a_valid_room(
        wall in 0usize..6, length in 0.05f64..12.0, corner in 0usize..6,
        x in -2.0f64..8.0, z in -2.0f64..8.0,
    ) {
        let mut l = RoomShape::l_shape(5.0, 4.0, 2.0, 1.5, 2.5);
        l.openings = vec![opening(0, 1.0, 1.5), opening(4, 0.2, 0.8)];
        for edited in [
            l.with_wall_length(wall, length),
            l.with_corner_moved(corner, p(x, z)),
            l.with_corner_added(wall, length),
            l.with_corner_removed(corner),
        ].into_iter().flatten() {
            prop_assert_eq!(edited.check(), Ok(()));
            prop_assert_eq!(edited.openings.len(), 2);
        }
    }

    #[test]
    fn a_typed_wall_length_is_exactly_what_was_typed(wall in 0usize..6, length in 0.1f64..12.0) {
        let l = RoomShape::l_shape(5.0, 4.0, 2.0, 1.5, 2.5);
        if let Ok(edited) = l.with_wall_length(wall, length) {
            let a = edited.corners[wall];
            let b = edited.corners[(wall + 1) % 6];
            prop_assert!((a.distance(b) - length).abs() < 1e-9);
        }
    }
}
