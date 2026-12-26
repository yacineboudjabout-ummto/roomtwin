//! What a scan hands over to the depth engine, and what comes back.

mod common;

use capture::{ScanError, ScannedRoom, Upright};
use common::*;
use glam::{DVec2, DVec3};
use reconstruct::{Found, WallFound};

#[test]
fn a_scan_knows_floor_ceiling_and_upright_surfaces() {
    let mut phone = Phone::new();
    assert_eq!(phone.scan.surroundings(), None);
    phone.planes.push(capture::Plane {
        id: 2,
        faces_up: false,
        height: FLOOR + 2.6,
        area: 1.2,
    });
    // The underside of a table is no ceiling.
    phone.planes.push(capture::Plane {
        id: 3,
        faces_up: false,
        height: FLOOR + 0.7,
        area: 2.0,
    });
    phone.aim(DVec3::new(1.0, 0.0, 1.0), DVec3::new(0.0, FLOOR, 0.0));
    let around = phone.scan.surroundings().unwrap();
    assert_eq!(around.floor, FLOOR);
    assert_eq!(around.ceiling, Some(FLOOR + 2.6));
}

#[test]
fn old_recordings_without_upright_surfaces_can_be_read() {
    let line = r#"{"frame":{"time":1.0,"tracking":"Good","camera":{"position":[0.0,0.0,0.0],"rotation":[0.0,0.0,0.0,1.0]},"centre":[0.0,0.0],"planes":[],"anchors":[]}}"#;
    let text = format!("{{\"roomtwin_scan\":1}}\n{line}\n");
    assert_eq!(capture::replay(&text).unwrap().frames, 1);
    let upright = Upright {
        from: DVec2::ZERO,
        to: DVec2::X,
    };
    assert_ne!(upright.from, upright.to);
}

fn found(ceiling: Option<f64>) -> Found {
    let turn = DVec2::from_angle(0.7);
    Found {
        corners: [(5.0, 5.0), (9.0, 5.0), (9.0, 8.0), (5.0, 8.0)]
            .iter()
            .map(|&(x, z)| turn.rotate(DVec2::new(x, z)))
            .collect(),
        walls: vec![WallFound { seen: 1.0 }; 4],
        ceiling,
        corner_uncertainty: 0.03,
        scale_uncertainty: 0.03,
    }
}

#[test]
fn a_found_room_moves_into_its_own_axes() {
    let room = ScannedRoom::from_depth(&found(Some(2.5)), None).unwrap();
    let expected = [(0.0, 0.0), (4.0, 0.0), (4.0, 3.0), (0.0, 3.0)];
    for (corner, (x, z)) in room.corners.iter().zip(expected) {
        assert!(corner.distance(DVec2::new(x, z)) < 1e-9, "{corner}");
    }
    assert!(room.ceiling_uncertainty > 0.075);
}

#[test]
fn a_ceiling_that_was_not_seen_has_to_be_typed() {
    assert_eq!(
        ScannedRoom::from_depth(&found(None), None),
        Err(ScanError::NoCeiling)
    );
    let room = ScannedRoom::from_depth(&found(None), Some(2.61)).unwrap();
    assert_eq!(room.ceiling_height, 2.61);
    assert_eq!(room.ceiling_uncertainty, 0.005);
}
