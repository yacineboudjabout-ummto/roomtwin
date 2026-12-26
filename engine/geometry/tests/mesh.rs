//! The 3D room. Light must enter through openings and nowhere else.

use geometry::{Mesh, RoomShape, WallOpening, floor_area, room_meshes, triangulate};
use glam::{DVec2, DVec3, Vec3};
use proptest::prelude::*;

fn vertex(mesh: &Mesh, i: u32) -> DVec3 {
    let i = i as usize * 3;
    Vec3::from_slice(&mesh.positions[i..i + 3]).as_dvec3()
}

fn triangles(mesh: &Mesh) -> Vec<[DVec3; 3]> {
    mesh.indices
        .chunks(3)
        .map(|t| [vertex(mesh, t[0]), vertex(mesh, t[1]), vertex(mesh, t[2])])
        .collect()
}

fn normal(mesh: &Mesh, triangle: usize) -> DVec3 {
    let i = mesh.indices[triangle * 3] as usize * 3;
    Vec3::from_slice(&mesh.normals[i..i + 3]).as_dvec3()
}

fn cross(t: &[DVec3; 3]) -> DVec3 {
    (t[1] - t[0]).cross(t[2] - t[0])
}

/// Does the ray hit any triangle, from either side?
fn blocked(mesh: &Mesh, from: DVec3, direction: DVec3) -> bool {
    triangles(mesh).iter().any(|t| {
        let (e1, e2) = (t[1] - t[0], t[2] - t[0]);
        let h = direction.cross(e2);
        let a = e1.dot(h);
        if a.abs() < 1e-12 {
            return false;
        }
        let s = from - t[0];
        let u = s.dot(h) / a;
        let q = s.cross(e1);
        let v = direction.dot(q) / a;
        u >= -1e-9 && v >= -1e-9 && u + v <= 1.0 + 1e-9 && e2.dot(q) / a > 1e-9
    })
}

fn window() -> WallOpening {
    WallOpening {
        wall: 0,
        offset: 1.0,
        width: 1.5,
        height: 1.2,
        sill: 0.9,
    }
}

fn rectangle() -> RoomShape {
    RoomShape {
        openings: vec![window()],
        ..RoomShape::rectangle(4.0, 3.0, 2.5)
    }
}

#[test]
fn the_floor_covers_the_room_exactly_and_faces_up() {
    for shape in [rectangle(), RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5)] {
        let floor = room_meshes(&shape).unwrap().floor;
        let area: f64 = triangles(&floor).iter().map(|t| cross(t).y / 2.0).sum();
        assert!((area - floor_area(&shape.corners).unwrap()).abs() < 1e-5);
        assert!(triangles(&floor).iter().all(|t| cross(t).y > 0.0));
    }
}

#[test]
fn stored_normals_agree_with_the_triangles() {
    let meshes = room_meshes(&rectangle()).unwrap();
    for mesh in [&meshes.floor, &meshes.walls, &meshes.base] {
        for (i, t) in triangles(mesh).iter().enumerate() {
            assert!(
                cross(t).normalize().dot(normal(mesh, i)) > 0.999,
                "triangle {i}"
            );
        }
    }
}

#[test]
fn wall_faces_cover_the_walls_minus_the_window() {
    let shape = rectangle();
    let walls = room_meshes(&shape).unwrap().walls;
    // Faces on the four wall planes, not the sides of the window hole.
    let on_a_wall = |q: DVec3| {
        q.x.abs() < 1e-6 || (q.x - 4.0).abs() < 1e-6 || q.z.abs() < 1e-6 || (q.z - 3.0).abs() < 1e-6
    };
    let area: f64 = triangles(&walls)
        .iter()
        .filter(|t| t.iter().all(|&q| on_a_wall(q)))
        .map(|t| cross(t).length() / 2.0)
        .sum();
    let expected = 14.0 * 2.5 - 1.5 * 1.2;
    assert!((area - expected).abs() < 1e-4, "{area} vs {expected}");
}

#[test]
fn walls_face_into_the_room_so_near_ones_vanish_by_themselves() {
    // From outside, the wall between the camera and the room shows its back.
    let walls = room_meshes(&rectangle()).unwrap().walls;
    let centre = DVec3::new(2.0, 1.25, 1.5);
    for (i, t) in triangles(&walls).iter().enumerate() {
        let flat = t.iter().all(|q| q.z.abs() < 1e-6);
        if flat {
            assert!((centre - t[0]).dot(normal(&walls, i)) > 0.0);
        }
    }
}

#[test]
fn light_enters_only_through_the_window() {
    let blockers = room_meshes(&rectangle()).unwrap().light_blockers;
    let inside = DVec3::new(2.0, 1.2, 1.5);
    let through = |x: f64, y: f64| blocked(&blockers, inside, DVec3::new(x, y, 0.0) - inside);
    assert!(!through(1.75, 1.5));
    assert!(through(0.5, 1.5), "beside the window");
    assert!(through(1.75, 2.3), "above the window");
    assert!(through(1.75, 0.5), "below the window");
    assert!(blocked(&blockers, inside, DVec3::Y), "ceiling");
}

#[test]
fn no_light_leaks_at_corners_or_along_the_ceiling() {
    for mut shape in [rectangle(), RoomShape::l_shape(4.0, 4.0, 2.0, 1.5, 2.5)] {
        shape.openings.clear();
        let blockers = room_meshes(&shape).unwrap().light_blockers;
        let inside = DVec3::new(1.0, 1.2, 1.0);
        for step in 0..720 {
            let a = f64::from(step) * std::f64::consts::TAU / 720.0;
            for rise in [-0.2, 0.0, 0.3, 0.9, 3.0] {
                let ray = DVec3::new(a.cos(), rise, a.sin());
                assert!(rise < 0.0 || blocked(&blockers, inside, ray), "{a} {rise}");
            }
        }
        // Straight at each corner, where two walls meet.
        for c in &shape.corners {
            let ray = DVec3::new(c.x, 1.2, c.y) - inside;
            assert!(blocked(&blockers, inside, ray), "corner {c}");
        }
    }
}

#[test]
fn light_blockers_work_from_both_sides() {
    // The renderer skips back faces, and the sun shines from outside.
    let blockers = room_meshes(&rectangle()).unwrap().light_blockers;
    let sum: DVec3 = triangles(&blockers).iter().map(cross).sum();
    assert!(
        sum.length() < 1e-4,
        "each face needs a twin facing the other way"
    );
}

#[test]
fn a_door_leaves_a_gap_in_the_wall_footprint() {
    // Otherwise the threshold and the footprint would flicker in one place.
    let area = |openings: Vec<WallOpening>| -> f64 {
        let shape = RoomShape {
            openings,
            ..RoomShape::rectangle(4.0, 3.0, 2.5)
        };
        let base = room_meshes(&shape).unwrap().base;
        triangles(&base).iter().map(|t| cross(t).y / 2.0).sum()
    };
    let door = WallOpening {
        sill: 0.0,
        height: 2.0,
        width: 0.9,
        ..window()
    };
    let solid = area(vec![]);
    assert!((area(vec![window()]) - solid).abs() < 1e-6);
    assert!((solid - area(vec![door]) - 0.9 * 0.12).abs() < 1e-6);
}

#[test]
fn an_invalid_room_has_no_mesh() {
    assert!(room_meshes(&RoomShape::rectangle(0.01, 3.0, 2.5)).is_err());
}

proptest! {
    #[test]
    fn any_simple_outline_is_filled_exactly(
        radii in prop::collection::vec(0.6f64..5.0, 3..14), turn in 0.0f64..1.0,
    ) {
        // Star-shaped outlines have dents and spikes but never cross.
        let n = radii.len() as f64;
        let corners: Vec<DVec2> = radii.iter().enumerate().map(|(i, r)| {
            DVec2::from_angle((i as f64 + turn) * std::f64::consts::TAU / n) * *r
        }).collect();
        prop_assume!(corners.len() > 3 || floor_area(&corners).unwrap() > 0.1);
        let filled = triangulate(&corners).unwrap();
        let area: f64 = filled.iter().map(|t| {
            let [a, b, c] = t.map(|i| corners[i as usize]);
            let doubled = (b - a).perp_dot(c - a);
            assert!(doubled >= -1e-12);
            doubled / 2.0
        }).sum();
        prop_assert!((area - floor_area(&corners).unwrap()).abs() < 1e-9);
        prop_assert_eq!(filled.len(), corners.len() - 2);
    }
}

#[test]
fn a_closed_door_keeps_the_light_out() {
    let mut shape = rectangle();
    shape.openings.push(WallOpening {
        wall: 2,
        offset: 1.0,
        width: 0.9,
        height: 2.05,
        sill: 0.0,
    });
    let inside = DVec3::new(2.0, 1.2, 1.5);
    let door = DVec3::new(2.5, 1.0, 3.0) - inside;
    let glass = DVec3::new(1.7, 1.5, 0.0) - inside;
    let mut meshes = room_meshes(&shape).unwrap();
    assert!(!blocked(&meshes.light_blockers, inside, door));
    meshes.close(&shape, &[1, 7]);
    assert!(blocked(&meshes.light_blockers, inside, door));
    assert!(!blocked(&meshes.light_blockers, inside, glass));
}
