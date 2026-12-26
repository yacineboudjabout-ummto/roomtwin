//! The file is read back with an independent glTF library.
#![allow(clippy::unwrap_used)]

use export::{Material, Palette, room_glb};
use furniture::{Item, ItemKind, Size};
use geometry::{RoomShape, WallOpening};
use glam::{DVec3, Quat, Vec3};

const PALETTE: Palette = Palette {
    floor: Material::matt([0.4, 0.5, 0.4]),
    walls: Material::matt([1.0, 1.0, 1.0]),
    base: Material::matt([0.0, 0.0, 0.0]),
    roles: [Material::matt([0.5, 0.4, 0.3]); 6],
};

fn room() -> RoomShape {
    let mut room = RoomShape::rectangle(4.2, 3.1, 2.5);
    room.openings.push(WallOpening {
        wall: 0,
        offset: 1.2,
        width: 1.6,
        height: 1.2,
        sill: 0.9,
    });
    room
}

fn desk() -> Item {
    Item {
        kind: ItemKind::Desk,
        size: Size {
            width: 1.4,
            depth: 0.7,
            height: 0.74,
        },
        position: DVec3::new(1.0, 0.0, 2.0),
        rotation: std::f64::consts::FRAC_PI_2,
        locked: false,
    }
}

/// Every vertex of a named node, where it ends up in the room.
fn points(glb: &gltf::Glb<'_>, name: &str) -> Vec<Vec3> {
    let file = gltf::Gltf::from_slice(&glb.to_vec().unwrap()).unwrap();
    let blob = file.blob.as_deref().unwrap();
    let node = file.nodes().find(|n| n.name() == Some(name)).unwrap();
    let (t, r, s) = node.transform().decomposed();
    assert_eq!(s, [1.0; 3]);
    let mut found = Vec::new();
    for primitive in node.mesh().unwrap().primitives() {
        let reader = primitive.reader(|_| Some(blob));
        let all: Vec<_> = reader.read_positions().unwrap().map(Vec3::from).collect();
        let count = all.len();
        assert_eq!(reader.read_normals().unwrap().count(), count);
        for normal in reader.read_normals().unwrap() {
            assert!((Vec3::from(normal).length() - 1.0).abs() < 1e-4);
        }
        assert!(
            reader
                .read_indices()
                .unwrap()
                .into_u32()
                .all(|i| (i as usize) < count)
        );
        // Viewers trust these limits to frame the model.
        let limits = primitive.bounding_box();
        for p in &all {
            assert!(p.cmpge(Vec3::from(limits.min)).all() && p.cmple(Vec3::from(limits.max)).all());
        }
        found.extend(
            all.into_iter()
                .map(|p| Quat::from_array(r) * p + Vec3::from(t)),
        );
    }
    found
}

fn size(points: &[Vec3]) -> (Vec3, Vec3) {
    let low = points.iter().copied().reduce(Vec3::min).unwrap();
    (low, points.iter().copied().reduce(Vec3::max).unwrap())
}

#[test]
fn sizes_and_places_are_exact() {
    let bytes = room_glb(&room(), &[(desk(), "Desk".into())], &PALETTE).unwrap();
    let glb = gltf::Glb::from_slice(&bytes).unwrap();
    let (low, high) = size(&points(&glb, "Walls"));
    assert!((high.y - low.y - 2.5).abs() < 1e-5);
    let (low, high) = size(&points(&glb, "Floor"));
    assert!((high - low - Vec3::new(4.2, 0.0, 3.1)).length() < 1e-5);
    // Turned by a quarter: 0.7 m along x and 1.4 m along z.
    let (low, high) = size(&points(&glb, "Desk"));
    assert!((low - Vec3::new(0.65, 0.0, 1.3)).length() < 1e-4, "{low}");
    assert!(
        (high - Vec3::new(1.35, 0.74, 2.7)).length() < 1e-4,
        "{high}"
    );
}

#[test]
fn turning_follows_the_room_and_not_its_mirror_image() {
    // The back of the monitor stand and the glass are on different sides.
    let mut screen = desk();
    screen.kind = ItemKind::Sofa;
    screen.size = Size {
        width: 2.0,
        depth: 0.9,
        height: 0.8,
    };
    screen.rotation = 0.6;
    let bytes = room_glb(&room(), &[(screen, "Sofa".into())], &PALETTE).unwrap();
    let glb = gltf::Glb::from_slice(&bytes).unwrap();
    // The high back is behind, at negative z before turning.
    let top = points(&glb, "Sofa");
    let high: Vec<_> = top.iter().filter(|p| p.y > 0.75).collect();
    let middle = high.iter().copied().sum::<Vec3>() / high.len() as f32;
    let behind = middle - Vec3::new(1.0, middle.y, 2.0);
    let (sin, cos) = 0.6_f32.sin_cos();
    assert!(behind.dot(Vec3::new(sin, 0.0, cos)) < -0.2);
    assert!(behind.dot(Vec3::new(cos, 0.0, -sin)).abs() < 0.05);
}

#[test]
fn names_in_every_language_survive() {
    let name = "مكتب \"A\" é\n";
    let bytes = room_glb(&room(), &[(desk(), name.into())], &PALETTE).unwrap();
    let file = gltf::Gltf::from_slice(&bytes).unwrap();
    assert!(file.nodes().any(|n| n.name() == Some(name)));
    // Everything hangs under one node, so the room moves as a whole.
    assert_eq!(file.scenes().next().unwrap().nodes().count(), 1);
}

#[test]
fn every_kind_can_be_written() {
    for kind in furniture::ALL_KINDS {
        let mut item = desk();
        item.kind = kind;
        let bytes = room_glb(&room(), &[(item, "x".into())], &PALETTE).unwrap();
        let glb = gltf::Glb::from_slice(&bytes).unwrap();
        assert!(!points(&glb, "x").is_empty(), "{kind:?}");
        assert_eq!(bytes.len() % 4, 0);
    }
}

#[test]
fn an_impossible_room_is_refused() {
    let mut broken = room();
    broken.ceiling_height = 0.1;
    assert!(room_glb(&broken, &[], &PALETTE).is_err());
}
