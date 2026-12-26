//! Finding rooms from depth images of imaginary rooms.

mod common;

use common::*;
use glam::{DVec2, DVec3};
use proptest::prelude::*;
use reconstruct::{DepthMap, NoRoom, Surroundings, WallPlane, find_room};

const BEDROOM: [(f64, f64); 4] = [(-1.0, -2.0), (3.2, -2.0), (3.2, 1.1), (-1.0, 1.1)];
const L_SHAPE: [(f64, f64); 6] = [
    (0.0, 0.0),
    (5.0, 0.0),
    (5.0, 2.4),
    (2.6, 2.4),
    (2.6, 4.5),
    (0.0, 4.5),
];

#[test]
fn an_empty_rectangle_is_found() {
    let mut world = World::new(&BEDROOM);
    let found = world.scan(&[(0.3, -0.9), (2.0, 0.0)]);
    assert_matches(&world, &found, 0.05);
    assert!(found.walls.iter().all(|w| !w.is_weak()), "{found:?}");
    let ceiling = found.ceiling.unwrap();
    assert!((ceiling - 2.5).abs() < 0.04, "{ceiling}");
}

#[test]
fn an_l_shape_keeps_its_inner_corner() {
    let mut world = World::new(&L_SHAPE);
    let found = world.scan(&[(1.3, 1.2), (3.8, 1.2), (1.3, 3.3)]);
    assert_matches(&world, &found, 0.06);
}

#[test]
fn a_slanted_wall_stays_slanted() {
    let mut world = World::new(&[(0.0, 0.0), (4.0, 0.0), (4.0, 2.0), (2.8, 3.5), (0.0, 3.5)]);
    let found = world.scan(&[(1.2, 1.2), (2.6, 1.8)]);
    assert_matches(&world, &found, 0.08);
}

#[test]
fn a_tiny_room_is_found() {
    let mut world = World::new(&[(0.0, 0.0), (1.5, 0.0), (1.5, 1.4), (0.0, 1.4)]);
    let found = world.scan(&[(0.75, 0.7), (0.5, 0.9)]);
    assert_matches(&world, &found, 0.05);
}

#[test]
fn a_turned_room_is_found() {
    let turn = DVec2::from_angle(0.5);
    let corners = BEDROOM.map(|(x, z)| {
        let p = turn.rotate(DVec2::new(x, z));
        (p.x, p.y)
    });
    let mut world = World::new(&corners);
    let found = world.scan(&[(0.5, -0.3), (1.8, 0.8)]);
    assert_matches(&world, &found, 0.05);
}

#[test]
fn furniture_is_not_a_wall() {
    let mut world = World::new(&BEDROOM);
    world.furniture = vec![
        // A bed, a desk, and a tall wardrobe that leaves 40 cm to the ceiling.
        ((-1.0, -2.0), (0.6, 0.0), 0.5),
        ((1.6, 0.5), (3.0, 1.1), 0.75),
        ((2.6, -2.0), (3.2, -0.8), 2.1),
    ];
    let found = world.scan(&[(1.2, -0.6), (0.4, 0.6), (2.0, -0.3)]);
    assert_matches(&world, &found, 0.08);
}

#[test]
fn an_open_door_does_not_let_the_room_leak() {
    let mut world = World::new(&BEDROOM);
    world.door = Some((1, 1.2, 2.1));
    let found = world.scan(&[(0.3, -0.9), (2.0, 0.0)]);
    assert_matches(&world, &found, 0.06);
}

#[test]
fn a_blank_wall_is_guessed_and_marked_as_weak() {
    let mut world = World::new(&BEDROOM);
    world.blank = vec![1];
    let found = world.scan(&[(0.3, -0.9), (2.0, 0.0)]);
    // The floor in front of it is seen, so the guess is not far off.
    assert_matches(&world, &found, 0.25);
    let weak: Vec<_> = (0..4).filter(|&i| found.walls[i].is_weak()).collect();
    assert_eq!(weak.len(), 1, "{found:?}");
    let (a, b) = (found.corners[weak[0]], found.corners[(weak[0] + 1) % 4]);
    assert!((a.x + b.x) / 2.0 > 2.9, "the wrong wall is weak: {found:?}");
}

#[test]
fn a_wall_plane_from_the_phone_supports_a_blank_wall() {
    let mut world = World::new(&BEDROOM);
    world.blank = vec![1];
    let map = world.walk(&[(0.3, -0.9), (2.0, 0.0)]);
    let around = Surroundings {
        walls: vec![WallPlane {
            from: DVec2::new(3.21, -1.8),
            to: DVec2::new(3.19, 0.9),
        }],
        ..on_the_floor()
    };
    let found = find_room(&map, &around).unwrap();
    assert_matches(&world, &found, 0.06);
    assert!(found.walls.iter().all(|w| !w.is_weak()));
}

#[test]
fn a_ceiling_plane_from_the_phone_is_trusted() {
    let mut world = World::new(&BEDROOM);
    let map = world.walk(&[(0.3, -0.9), (2.0, 0.0)]);
    let around = Surroundings {
        ceiling: Some(FLOOR + 2.52),
        ..on_the_floor()
    };
    assert!((find_room(&map, &around).unwrap().ceiling.unwrap() - 2.52).abs() < 1e-9);
}

#[test]
fn nothing_seen_gives_no_room() {
    assert_eq!(
        find_room(&DepthMap::new(), &on_the_floor()),
        Err(NoRoom::NotEnoughSeen)
    );
}

#[test]
fn one_wall_is_not_a_room() {
    let mut world = World::new(&BEDROOM);
    let mut map = DepthMap::new();
    let eye = DVec3::new(1.0, 0.0, 0.0);
    for i in 0..5 {
        let x = 0.8 + 0.1 * f64::from(i);
        world.look(&mut map, eye, DVec3::new(x, 0.3, -2.0));
    }
    assert_eq!(find_room(&map, &on_the_floor()), Err(NoRoom::NotEnoughSeen));
}

#[test]
fn memory_stays_limited() {
    let mut world = World::new(&[(0.0, 0.0), (9.0, 0.0), (9.0, 9.0), (0.0, 9.0)]);
    world.wrong = 1.0;
    let map = world.walk(&[(2.0, 2.0), (7.0, 2.0), (7.0, 7.0), (2.0, 7.0), (4.5, 4.5)]);
    assert!(map.len() <= DepthMap::MAX_VOXELS);
}

#[test]
fn a_damaged_image_is_ignored() {
    let mut map = DepthMap::new();
    let image = reconstruct::DepthImage {
        width: 160,
        height: 90,
        depth_mm: &[1000; 12],
        confidence: &[255; 12],
        focal: DVec2::splat(125.0),
        centre: DVec2::new(80.0, 45.0),
        position: DVec3::ZERO,
        rotation: glam::DQuat::IDENTITY,
    };
    map.add(&image);
    map.add(&reconstruct::DepthImage {
        focal: DVec2::new(f64::NAN, 0.0),
        ..image
    });
    assert_eq!(map.len(), 0);
}

/// Each case renders 84 images. Set ROOM_CASES for a longer run.
fn cases() -> u32 {
    std::env::var("ROOM_CASES")
        .ok()
        .and_then(|n| n.parse().ok())
        .unwrap_or(12)
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(cases()))]
    #[test]
    fn rectangles_of_any_size_are_within_three_percent(
        w in 2.0f64..6.0, d in 2.0f64..5.0, turn in 0.0f64..1.5, noise in 0.002f64..0.012,
    ) {
        let spin = DVec2::from_angle(turn);
        let corners: Vec<_> = [(0.0, 0.0), (w, 0.0), (w, d), (0.0, d)].iter()
            .map(|&(x, z)| { let p = spin.rotate(DVec2::new(x, z)); (p.x, p.y) }).collect();
        let place = |x: f64, z: f64| { let p = spin.rotate(DVec2::new(x * w, z * d)); (p.x, p.y) };
        let mut world = World::new(&corners);
        world.noise = noise;
        let found = world.scan(&[place(0.3, 0.35), place(0.7, 0.6)]);
        prop_assert_eq!(found.corners.len(), 4);
        for i in 0..4 {
            let length = found.corners[i].distance(found.corners[(i + 1) % 4]);
            let real = if (length - w).abs() < (length - d).abs() { w } else { d };
            prop_assert!((length / real - 1.0).abs() < 0.03, "{} instead of {}", length, real);
        }
    }
}

#[test]
fn the_same_scan_always_gives_the_same_room() {
    let scan = || World::new(&L_SHAPE).scan(&[(1.3, 1.2), (3.8, 1.2), (1.3, 3.3)]);
    assert_eq!(scan(), scan());
}

#[test]
fn strong_noise_still_gives_the_right_number_of_walls() {
    for noise in [0.015, 0.02] {
        let mut world = World::new(&BEDROOM);
        world.noise = noise;
        world.wrong = 0.05;
        let found = world.scan(&[(0.3, -0.9), (2.0, 0.0)]);
        assert_matches(&world, &found, 0.12);
    }
}

#[test]
fn a_step_in_a_wall_is_kept() {
    // The upper wall jumps back by 30 cm halfway.
    let mut world = World::new(&[
        (0.0, 0.0),
        (4.0, 0.0),
        (4.0, 3.0),
        (2.0, 3.0),
        (2.0, 2.7),
        (0.0, 2.7),
    ]);
    let found = world.scan(&[(1.2, 1.3), (2.9, 1.6)]);
    assert_matches(&world, &found, 0.06);
}

#[test]
#[ignore = "prints times; run with --release --nocapture"]
fn how_long_it_takes() {
    let mut world = World::new(&L_SHAPE);
    let start = std::time::Instant::now();
    let map = world.walk(&[(1.3, 1.2), (3.8, 1.2), (1.3, 3.3)]);
    let walked = start.elapsed();
    let start = std::time::Instant::now();
    let copy = map.clone();
    let copied = start.elapsed();
    let start = std::time::Instant::now();
    find_room(&copy, &on_the_floor()).unwrap();
    println!(
        "{} points; 126 images rendered and added in {walked:?}, copied in {copied:?}, room found in {:?}",
        map.len(),
        start.elapsed()
    );
}

#[test]
fn a_long_messy_scan_still_has_room_for_the_last_wall() {
    // One pixel in five is wrong. The right half of the room comes last.
    let mut world = World::new(&[(0.0, 0.0), (7.0, 0.0), (7.0, 3.5), (0.0, 3.5)]);
    world.wrong = 0.2;
    let mut map = DepthMap::new();
    for _ in 0..2 {
        world.walk_on(&mut map, &[(1.0, 1.0), (1.5, 2.5), (2.0, 1.7), (1.2, 1.8)]);
    }
    world.walk_on(&mut map, &[(4.5, 1.2), (5.5, 2.2)]);
    assert!(map.len() <= DepthMap::MAX_VOXELS);
    let found = find_room(&map, &on_the_floor()).unwrap();
    assert_matches(&world, &found, 0.1);
}

#[test]
fn a_phone_held_too_low_is_told_to_look_higher() {
    let mut world = World::new(&BEDROOM);
    let mut map = DepthMap::new();
    for step in 0..40 {
        let angle = f64::from(step) * 0.157;
        let eye = DVec3::new(0.3 + 0.04 * f64::from(step), 0.0, -0.5);
        let ahead = DVec3::new(angle.cos(), -0.75, angle.sin());
        world.look(&mut map, eye, eye + ahead);
    }
    assert_eq!(find_room(&map, &on_the_floor()), Err(NoRoom::LookHigher));
}

#[test]
fn a_blurry_ceiling_is_not_given_a_height() {
    // Seen only from a slant and with much noise, as on a real phone.
    let mut world = World::new(&BEDROOM);
    world.ceiling = 3.0;
    world.noise = 0.03;
    let mut map = world.walk(&[]);
    for step in 0..60 {
        let angle = f64::from(step) * 0.21;
        let eye = DVec3::new(0.3 + 0.03 * f64::from(step), 0.0, -0.5);
        let ahead = DVec3::new(angle.cos(), 0.25, angle.sin());
        world.look(&mut map, eye, eye + ahead);
    }
    if let Ok(found) = find_room(&map, &on_the_floor()) {
        assert!(
            found.ceiling.is_none_or(|c| (c - 3.0).abs() < 0.05),
            "{found:?}"
        );
    }
}
