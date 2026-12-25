//! Procedural furniture. It must have exactly the size the user typed.

use furniture::{
    ALL_KINDS, ItemKind, Mount, Role, Size, drawing_order, item_meshes, monitor_panel, parts,
};
use glam::{DVec3, Vec3};
use proptest::prelude::*;

fn size(width: f64, depth: f64, height: f64) -> Size {
    Size {
        width,
        depth,
        height,
    }
}

fn bounds(points: impl Iterator<Item = DVec3>) -> (DVec3, DVec3) {
    points.fold(
        (DVec3::splat(f64::MAX), DVec3::splat(f64::MIN)),
        |(low, high), p| (low.min(p), high.max(p)),
    )
}

fn assert_fills(kind: ItemKind, s: Size, low: DVec3, high: DVec3, what: &str) {
    let want_low = DVec3::new(-s.width / 2.0, 0.0, -s.depth / 2.0);
    let want_high = DVec3::new(s.width / 2.0, s.height, s.depth / 2.0);
    assert!(
        (low - want_low).length() < 1e-5,
        "{kind:?} {what} low {low} for {s:?}"
    );
    assert!(
        (high - want_high).length() < 1e-5,
        "{kind:?} {what} high {high} for {s:?}"
    );
}

#[test]
fn a_desk_keeps_its_leg_and_top_thickness_at_any_size() {
    let mm = |v: f64| (v * 1e6).round() as i64;
    let legs = |s: Size| -> Vec<(i64, i64)> {
        parts(ItemKind::Desk, s)
            .iter()
            .filter(|p| p.role == Role::Frame)
            .map(|p| (mm(p.max.x - p.min.x), mm(p.max.z - p.min.z)))
            .collect()
    };
    assert_eq!(legs(size(1.0, 0.6, 0.74)), legs(size(2.4, 0.9, 1.1)));
}

#[test]
fn a_chair_can_slide_under_a_desk() {
    // Nothing solid between the legs, below the top.
    let s = size(1.4, 0.7, 0.74);
    let knees = DVec3::new(0.0, 0.5, 0.1);
    assert!(
        !parts(ItemKind::Desk, s)
            .iter()
            .any(|p| { p.solid && p.min.cmplt(knees).all() && p.max.cmpgt(knees).all() })
    );
}

#[test]
fn an_l_shaped_desk_leaves_its_inner_corner_free() {
    let s = size(1.6, 1.4, 0.74);
    let inner = DVec3::new(0.3, 0.73, 0.4);
    assert!(
        !parts(ItemKind::CornerDesk, s)
            .iter()
            .any(|p| { p.min.cmplt(inner).all() && p.max.cmpgt(inner).all() })
    );
}

#[test]
fn impossible_sizes_are_recognised() {
    assert!(size(1.4, 0.7, 0.74).is_possible());
    assert!(size(2.0, 0.01, 0.01).is_possible());
    for bad in [
        size(0.0, 0.7, 0.7),
        size(1.4, -1.0, 0.7),
        size(140.0, 0.7, 0.7),
        size(f64::NAN, 1.0, 1.0),
    ] {
        assert!(!bad.is_possible());
    }
}

#[test]
fn a_monitor_panel_follows_from_diagonal_and_shape() {
    // 27 inch 16:9 is 59.8 by 33.6 cm.
    let (w, h) = monitor_panel(27.0 * 0.0254, 16.0, 9.0);
    assert!((w - 0.5977).abs() < 1e-4 && (h - 0.3362).abs() < 1e-4);
    // 49 inch 32:9 is as wide as two 27 inch screens.
    let (wide, tall) = monitor_panel(49.0 * 0.0254, 32.0, 9.0);
    assert!((wide - 1.198).abs() < 1e-3 && (tall - 0.337).abs() < 1e-3);
}

#[test]
fn things_that_stand_on_desks_are_not_floor_furniture() {
    assert_eq!(ItemKind::Monitor.mount(), Mount::Surface);
    assert_eq!(ItemKind::WallShelf.mount(), Mount::Wall);
    assert_eq!(ItemKind::Bed.mount(), Mount::Floor);
}

#[test]
fn every_kind_that_carries_things_has_a_flat_top() {
    for kind in [
        ItemKind::Desk,
        ItemKind::Table,
        ItemKind::Drawers,
        ItemKind::TvStand,
    ] {
        let s = size(1.2, 0.6, 0.7);
        let top = parts(kind, s)
            .iter()
            .any(|p| p.supports && (p.max.y - s.height).abs() < 1e-9);
        assert!(top, "{kind:?}");
    }
}

#[test]
fn triangles_face_the_way_their_normals_say() {
    for kind in ALL_KINDS {
        for (role, mesh) in item_meshes(kind, size(1.0, 0.7, 0.9)) {
            let v = |i: u32| Vec3::from_slice(&mesh.positions[i as usize * 3..][..3]).as_dvec3();
            let n = |i: u32| Vec3::from_slice(&mesh.normals[i as usize * 3..][..3]).as_dvec3();
            for t in mesh.indices.chunks(3) {
                let cross = (v(t[1]) - v(t[0])).cross(v(t[2]) - v(t[0]));
                if cross.length() > 1e-9 {
                    assert!(
                        cross.dot(n(t[0]) + n(t[1]) + n(t[2])) > 0.0,
                        "{kind:?} {role:?}"
                    );
                }
            }
        }
    }
}

#[test]
fn furniture_stays_light_enough_for_weak_phones() {
    for kind in ALL_KINDS {
        let meshes = item_meshes(kind, size(1.0, 0.7, 0.9));
        let triangles: usize = meshes.iter().map(|(_, m)| m.indices.len() / 3).sum();
        assert!(triangles <= 1500, "{kind:?} has {triangles} triangles");
        assert!(
            meshes.len() <= 4,
            "{kind:?} needs {} materials",
            meshes.len()
        );
    }
}

#[test]
fn drawings_never_put_a_far_part_over_a_near_one() {
    // Looking from the front right and above, along -(1, 1, 1).
    for kind in ALL_KINDS {
        let s = size(1.4, 0.7, 0.9);
        let order = drawing_order(&parts(kind, s));
        for (i, later) in order.iter().enumerate() {
            for earlier in &order[..i] {
                // The later part is painted over the earlier one, so it must
                // not be completely behind it.
                let behind = (0..3).any(|a| later.max[a] <= earlier.min[a] + 1e-9);
                let in_front = (0..3).any(|a| later.min[a] >= earlier.max[a] - 1e-9);
                assert!(in_front || !behind, "{kind:?}: {later:?} over {earlier:?}");
            }
        }
    }
}

proptest! {
    #[test]
    fn every_kind_fills_exactly_the_size_it_was_given(
        w in 0.1f64..3.0, d in 0.1f64..3.0, h in 0.1f64..2.5,
    ) {
        let s = size(w, d, h);
        for kind in ALL_KINDS {
            let p = parts(kind, s);
            let (low, high) = bounds(p.iter().flat_map(|p| [p.min, p.max]));
            assert_fills(kind, s, low, high, "parts");
            prop_assert!(p.iter().all(|p| p.min.cmplt(p.max).all()), "{:?} has an inside-out part", kind);
            let meshes = item_meshes(kind, s);
            let (low, high) = bounds(meshes.iter().flat_map(|(_, m)| {
                m.positions.chunks(3).map(|c| Vec3::from_slice(c).as_dvec3())
            }));
            assert_fills(kind, s, low, high, "mesh");
        }
    }

    #[test]
    fn small_and_thin_things_survive_too(w in 0.01f64..0.2, d in 0.01f64..0.2, h in 0.003f64..0.1) {
        for kind in ALL_KINDS {
            for p in parts(kind, size(w, d, h)) {
                prop_assert!(p.min.is_finite() && p.max.is_finite());
                prop_assert!(p.min.cmplt(p.max).all(), "{:?} {:?}", kind, p);
            }
        }
    }
}
