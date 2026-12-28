//! Scans in which the phone loses its place.
#![allow(clippy::unwrap_used)]

mod common;

use common::*;
use glam::{DQuat, DVec2, DVec3};
use reconstruct::{Break, Continuity, DepthImage, Found, Pieces, Surroundings};

/// No two walls are alike, and furniture tells the ends apart.
fn room() -> World {
    let mut world = World::new(&[(0.0, 0.0), (4.6, 0.0), (4.6, 3.2), (0.0, 3.2)]);
    world.furniture = vec![
        ((0.0, 0.0), (1.6, 2.0), 0.5),
        ((3.9, 0.4), (4.6, 1.8), 1.9),
        ((2.2, 2.6), (3.6, 3.2), 0.75),
    ];
    world
}

/// A phone whose world is turned and shifted against the real one.
struct Phone {
    pieces: Pieces,
    turn: f64,
    shift: DVec3,
}

impl Phone {
    fn new() -> Self {
        Self {
            pieces: Pieces::new(),
            turn: 0.0,
            shift: DVec3::ZERO,
        }
    }

    /// The phone believes that it turned and moved where it stands.
    fn slip(&mut self, why: Break, turn: f64, x: f64, z: f64) {
        self.pieces.start_piece(why);
        let here = DVec3::new(2.4, 0.0, 1.4);
        let believed = DQuat::from_rotation_y(self.turn) * here + self.shift;
        self.turn += turn;
        let turned = DQuat::from_rotation_y(self.turn) * here;
        self.shift = believed + DVec3::new(x, 0.0, z) - turned;
    }

    /// The room in the real world.
    fn find(&self) -> Found {
        let around = Surroundings {
            floor: FLOOR,
            walls: vec![],
            ceiling: None,
        };
        let mut found = self.pieces.find_room(&around).unwrap();
        for corner in &mut found.corners {
            let p = DVec3::new(corner.x, 0.0, corner.y) - self.shift;
            let p = DQuat::from_rotation_y(-self.turn) * p;
            *corner = DVec2::new(p.x, p.z);
        }
        found
    }
}

impl Eye for Phone {
    fn see(&mut self, image: &DepthImage<'_>) {
        let turn = DQuat::from_rotation_y(self.turn);
        self.pieces.add(&DepthImage {
            position: turn * image.position + self.shift,
            rotation: turn * image.rotation,
            ..*image
        });
    }
}

#[test]
fn without_a_jump_nothing_changes() {
    let mut world = room();
    let mut phone = Phone::new();
    world.walk_on(&mut phone, &[(2.4, 1.4), (3.2, 2.0)]);
    assert_matches(&world, &phone.find(), 0.06);
}

#[test]
fn a_jump_does_not_draw_walls_twice() {
    // As large as the worst one on a real phone: 45 cm and 17 degrees.
    for (turn, x, z) in [(0.0, 0.3, -0.2), (0.3, 0.35, 0.3), (-0.2, -0.4, 0.1)] {
        let mut world = room();
        let mut phone = Phone::new();
        world.walk_on(&mut phone, &[(2.4, 1.4)]);
        phone.slip(Break::Jump, turn, x, z);
        world.walk_on(&mut phone, &[(3.2, 2.0)]);
        assert_matches(&world, &phone.find(), 0.08);
    }
}

#[test]
fn several_jumps_are_followed() {
    let mut world = room();
    let mut phone = Phone::new();
    world.walk_on(&mut phone, &[(2.4, 1.4)]);
    for i in 0..4 {
        let sign = if i % 2 == 0 { 1.0 } else { -0.4 };
        phone.slip(Break::Jump, 0.1 * sign, 0.2 * sign, 0.15);
        world.walk_on(&mut phone, &[(2.2 + 0.3 * f64::from(i), 2.0)]);
    }
    assert_matches(&world, &phone.find(), 0.08);
}

#[test]
fn a_phone_that_was_lost_finds_its_way_back() {
    let mut world = room();
    let mut phone = Phone::new();
    world.walk_on(&mut phone, &[(2.4, 1.4)]);
    phone.slip(Break::Lost, 0.5, 1.0, -0.8);
    world.walk_on(&mut phone, &[(3.0, 2.0)]);
    assert_matches(&world, &phone.find(), 0.08);
}

#[test]
fn a_piece_from_somewhere_else_is_left_out() {
    let mut world = room();
    let mut phone = Phone::new();
    world.walk_on(&mut phone, &[(2.4, 1.4), (3.2, 2.0)]);
    phone.pieces.start_piece(Break::Lost);
    // Another, much smaller room.
    let mut other = World::new(&[(20.0, 0.0), (21.3, 0.0), (21.3, 1.2), (20.0, 1.2)]);
    let eye = DVec3::new(20.6, 0.0, 0.6);
    for i in 0..6 {
        let angle = f64::from(i);
        other.look(
            &mut phone,
            eye,
            eye + DVec3::new(angle.cos(), 0.0, angle.sin()),
        );
    }
    phone.pieces.start_piece(Break::Lost);
    world.walk_on(&mut phone, &[(2.4, 1.4)]);
    assert_matches(&world, &phone.find(), 0.08);
}

/// A hand that moves and turns, 30 images a second.
fn hand(i: u32) -> (f64, DVec3, DQuat) {
    let t = f64::from(i) / 30.0;
    let place = DVec3::new((t * 2.0).sin() * 0.8, (t * 5.0).sin() * 0.05, t * 0.4);
    // Up to 170 degrees a second, the fastest in the real scans.
    let turn = DQuat::from_rotation_y((t * 2.0).sin() * 1.5);
    (t, place, turn)
}

#[test]
fn quick_hands_are_not_jumps() {
    let mut watch = Continuity::default();
    for i in 0..600 {
        let (t, place, turn) = hand(i);
        assert_eq!(watch.follow(t, Some((place, turn))), None, "image {i}");
    }
}

#[test]
fn jumps_in_place_or_direction_are_noticed_once() {
    for (shift, turn) in [
        (DVec3::new(0.1, 0.0, 0.05), 0.0),
        (DVec3::ZERO, 0.15),
        (DVec3::new(0.0, -0.12, 0.0), 0.0),
    ] {
        let mut watch = Continuity::default();
        let mut found = vec![];
        for i in 0..120 {
            let (t, mut place, mut facing) = hand(i);
            if i >= 60 {
                place += shift;
                facing = DQuat::from_rotation_y(turn) * facing;
            }
            found.extend(watch.follow(t, Some((place, facing))).map(|b| (i, b)));
        }
        assert_eq!(found, [(60, Break::Jump)], "{shift} {turn}");
    }
}

#[test]
fn being_lost_for_long_is_worse_than_for_a_moment() {
    for (images, expected) in [(5, Break::Jump), (90, Break::Lost)] {
        let mut watch = Continuity::default();
        let mut found = vec![];
        for i in 0..200 {
            let (t, place, facing) = hand(i);
            let camera = (!(60..60 + images).contains(&i)).then_some((place, facing));
            found.extend(watch.follow(t, camera));
        }
        assert_eq!(found, [expected]);
    }
}

#[test]
fn starting_up_is_not_a_break() {
    let mut watch = Continuity::default();
    for i in 0..60 {
        assert_eq!(watch.follow(f64::from(i) / 30.0, None), None);
    }
    let (_, place, facing) = hand(0);
    assert_eq!(watch.follow(2.1, Some((place, facing))), None);
}
