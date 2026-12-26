//! When light disturbs a screen.
#![allow(clippy::unwrap_used)]

use std::f64::consts::{FRAC_PI_2, PI};

use furniture::{Item, ItemKind, Size};
use geometry::{RoomShape, WallOpening};
use glam::{DVec2, DVec3};
use sun::{Day, Glare, GlareKind, Place, glare, sun_enters};

/// Algiers, on the day of the spring equinox: the sun rises in the east at
/// about 6:35, stands south at about 12:55, and sets in the west at 18:55, in
/// local time (UTC+1).
const ALGIERS: Place = Place {
    latitude: 36.75,
    longitude: 3.06,
};
/// 20 March 2026, 0:00 in Algiers.
const EQUINOX: Day = Day {
    starts: 1_773_961_200.0,
    minutes: 1440,
};

/// 4 m by 3 m. Wall 0 is at the top of the plan (negative z), wall 1 on the
/// right, wall 2 at the bottom, wall 3 on the left. One window, in `wall`.
fn room(wall: usize) -> RoomShape {
    let mut room = RoomShape::rectangle(4.0, 3.0, 2.5);
    room.openings.push(WallOpening {
        wall,
        offset: 0.7,
        width: 1.6,
        height: 1.4,
        sill: 0.8,
    });
    room
}

/// A 27 inch monitor on a desk. Without a turn it faces the bottom of the plan.
fn monitor(at: (f64, f64), turn: f64) -> Item {
    Item {
        kind: ItemKind::Monitor,
        size: Size {
            width: 0.6,
            depth: 0.2,
            height: 0.48,
        },
        position: DVec3::new(at.0, 0.74, at.1),
        rotation: turn,
        locked: false,
    }
}

fn hours(found: &[Glare], kind: GlareKind) -> Vec<(f64, f64)> {
    found
        .iter()
        .filter(|g| g.kind == kind)
        .map(|g| (f64::from(g.from) / 60.0, f64::from(g.to) / 60.0))
        .collect()
}

#[test]
fn sun_enters_only_through_windows() {
    let room = room(1);
    let inside = DVec3::new(2.0, 1.2, 1.5);
    assert!(sun_enters(
        &room,
        &[0],
        inside,
        DVec3::new(1.0, 0.1, 0.0).normalize()
    ));
    // The same hole is a closed door.
    assert!(!sun_enters(
        &room,
        &[],
        inside,
        DVec3::new(1.0, 0.1, 0.0).normalize()
    ));
    // Below the sill, above the window, beside it, and through the ceiling.
    assert!(!sun_enters(
        &room,
        &[0],
        DVec3::new(3.5, 0.3, 1.5),
        DVec3::X
    ));
    assert!(!sun_enters(
        &room,
        &[0],
        inside,
        DVec3::new(1.0, 0.7, 0.0).normalize()
    ));
    assert!(!sun_enters(
        &room,
        &[0],
        DVec3::new(2.0, 1.2, 0.3),
        DVec3::X
    ));
    assert!(!sun_enters(&room, &[0], inside, DVec3::Y));
    assert!(!sun_enters(&room, &[0], inside, DVec3::NEG_X));
}

#[test]
fn a_screen_that_faces_an_east_window_gets_the_morning_sun() {
    // The top of the plan faces north, so wall 1 faces east.
    let found = glare(
        &room(1),
        &[0],
        &[monitor((1.0, 1.5), FRAC_PI_2)],
        0.0,
        ALGIERS,
        EQUINOX,
    )
    .unwrap();
    let direct = hours(&found, GlareKind::DirectSun);
    assert_eq!(direct.len(), 1, "{found:?}");
    let (from, to) = direct[0];
    assert!((6.5..7.5).contains(&from), "{from}");
    assert!((7.0..9.5).contains(&to), "{to}");
}

#[test]
fn the_same_screen_has_no_sun_when_the_window_faces_north() {
    // The top of the plan faces west, so wall 1 faces north.
    let found = glare(
        &room(1),
        &[0],
        &[monitor((1.0, 1.5), FRAC_PI_2)],
        1.5 * PI,
        ALGIERS,
        EQUINOX,
    )
    .unwrap();
    assert!(hours(&found, GlareKind::DirectSun).is_empty(), "{found:?}");
    // But the bright window is behind the viewer all day.
    let mirrored = hours(&found, GlareKind::Reflection);
    assert_eq!(mirrored.len(), 1);
    assert!((6.4..7.1).contains(&mirrored[0].0) && (18.4..19.1).contains(&mirrored[0].1));
}

#[test]
fn a_screen_beside_the_window_is_fine() {
    // It faces the bottom of the plan; the window is on its left.
    let found = glare(
        &room(1),
        &[0],
        &[monitor((2.0, 0.3), 0.0)],
        1.5 * PI,
        ALGIERS,
        EQUINOX,
    )
    .unwrap();
    assert!(found.is_empty(), "{found:?}");
}

#[test]
fn a_wardrobe_in_between_keeps_the_sun_away() {
    let wardrobe = Item {
        kind: ItemKind::Wardrobe,
        size: Size {
            width: 2.6,
            depth: 0.6,
            height: 2.4,
        },
        position: DVec3::new(2.4, 0.0, 1.5),
        rotation: FRAC_PI_2,
        locked: false,
    };
    let items = [monitor((1.0, 1.5), FRAC_PI_2), wardrobe];
    let found = glare(&room(1), &[0], &items, 0.0, ALGIERS, EQUINOX).unwrap();
    assert!(found.is_empty(), "{found:?}");
}

#[test]
fn only_screens_are_checked_and_each_knows_its_item() {
    let desk = Item {
        kind: ItemKind::Desk,
        size: Size {
            width: 1.4,
            depth: 0.7,
            height: 0.74,
        },
        position: DVec3::new(1.0, 0.0, 1.5),
        rotation: FRAC_PI_2,
        locked: false,
    };
    let items = [desk, monitor((1.0, 1.5), FRAC_PI_2)];
    let found = glare(&room(1), &[0], &items, 0.0, ALGIERS, EQUINOX).unwrap();
    assert!(!found.is_empty());
    assert!(found.iter().all(|g| g.item == 1));
}

#[test]
fn a_polar_night_has_no_glare() {
    let north = Place {
        latitude: 78.2,
        longitude: 15.6,
    };
    let december = Day {
        starts: 1_797_807_600.0,
        minutes: 1440,
    };
    let found = glare(
        &room(1),
        &[0],
        &[monitor((1.0, 1.5), FRAC_PI_2)],
        0.0,
        north,
        december,
    )
    .unwrap();
    assert!(found.is_empty(), "{found:?}");
    assert_eq!(DVec2::ZERO.length(), 0.0);
}
