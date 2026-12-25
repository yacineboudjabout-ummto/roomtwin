use std::{collections::BTreeMap, f64::consts::TAU};

use geometry::Mesh;
use glam::DVec3;

use crate::{
    kind::ItemKind,
    model::{Part, Role, Shape, Size, drawing_order, parts},
};

/// Points around a round part. A multiple of four, so it touches its bounds.
const AROUND: u32 = 20;

/// Rings of an egg, from bottom to top. Even, so it touches its bounds.
const RINGS: u32 = 8;

/// The item as triangles, one mesh per material, in the item's own axes.
pub fn item_meshes(kind: ItemKind, size: Size) -> Vec<(Role, Mesh)> {
    let mut meshes = BTreeMap::<Role, Mesh>::new();
    for part in parts(kind, size) {
        add_part(meshes.entry(part.role).or_default(), &part);
    }
    meshes.into_iter().collect()
}

/// The item for a flat drawing seen from the front right and above: one mesh
/// per part, to be painted in this order.
pub fn item_drawing(kind: ItemKind, size: Size) -> Vec<(Role, Mesh)> {
    drawing_order(&parts(kind, size))
        .iter()
        .map(|part| {
            let mut mesh = Mesh::default();
            add_part(&mut mesh, part);
            (part.role, mesh)
        })
        .collect()
}

fn add_part(mesh: &mut Mesh, part: &Part) {
    match part.shape {
        Shape::Box { chamfer } => chamfered_box(mesh, part, chamfer),
        Shape::Round { bottom, top } => round(mesh, part, bottom, top),
        Shape::Egg => egg(mesh, part),
    }
}

fn chamfered_box(mesh: &mut Mesh, part: &Part, chamfer: f64) {
    let centre = (part.min + part.max) / 2.0;
    let half = (part.max - part.min) / 2.0;
    let cut = chamfer.min(half.min_element() * 0.6);
    let inner = half - DVec3::splat(cut);
    let axes = [DVec3::X, DVec3::Y, DVec3::Z];
    // The corner in direction `s`, on the face of axis `face`.
    let corner = |s: DVec3, face: usize| {
        let on_face = axes[face] * half[face] + (DVec3::ONE - axes[face]) * inner;
        centre + s * on_face
    };
    let signs = [-1.0, 1.0];
    for face in 0..3 {
        let (u, v) = (axes[(face + 1) % 3], axes[(face + 2) % 3]);
        for side in signs {
            let n = axes[face] * side;
            let quad = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
                .map(|(a, b)| corner(n + u * a + v * b, face));
            mesh.face(&quad, n);
            // Each edge belongs to two faces; the lower axis draws it.
            for (other, along) in [((face + 1) % 3, v), ((face + 2) % 3, u)] {
                if other < face {
                    continue;
                }
                for turn in signs {
                    let edge = n + axes[other] * turn;
                    let quad = [
                        corner(edge - along, face),
                        corner(edge + along, face),
                        corner(edge + along, other),
                        corner(edge - along, other),
                    ];
                    mesh.face(&quad, edge);
                }
            }
        }
    }
    for x in signs {
        for y in signs {
            for z in signs {
                let s = DVec3::new(x, y, z);
                mesh.face(&[0, 1, 2].map(|face| corner(s, face)), s);
            }
        }
    }
}

fn round(mesh: &mut Mesh, part: &Part, bottom: f64, top: f64) {
    let centre = (part.min + part.max) / 2.0;
    let half = (part.max - part.min) / 2.0;
    let point = |i: u32, scale: f64, y: f64| {
        let a = f64::from(i) * TAU / f64::from(AROUND);
        DVec3::new(
            centre.x + a.cos() * half.x * scale,
            y,
            centre.z + a.sin() * half.z * scale,
        )
    };
    let lean = (bottom - top) * half.x.min(half.z) / (2.0 * half.y);
    let mut side = Vec::new();
    let mut triangles = Vec::new();
    for i in 0..AROUND {
        let a = f64::from(i) * TAU / f64::from(AROUND);
        let normal = DVec3::new(a.cos() / half.x, 0.0, a.sin() / half.z).normalize();
        let normal = (normal + DVec3::Y * lean).normalize();
        side.push((point(i, bottom, part.min.y), normal));
        side.push((point(i, top, part.max.y), normal));
        let (a, b) = (i * 2, ((i + 1) % AROUND) * 2);
        triangles.push([a, b, b + 1]);
        triangles.push([a, b + 1, a + 1]);
    }
    mesh.smooth(&side, &triangles);
    let ring = |scale: f64, y: f64| (0..AROUND).map(|i| point(i, scale, y)).collect::<Vec<_>>();
    mesh.face(&ring(bottom, part.min.y), DVec3::NEG_Y);
    mesh.face(&ring(top, part.max.y), DVec3::Y);
}

fn egg(mesh: &mut Mesh, part: &Part) {
    let centre = (part.min + part.max) / 2.0;
    let half = (part.max - part.min) / 2.0;
    let mut points = Vec::new();
    let mut triangles = Vec::new();
    for ring in 0..=RINGS {
        let up = f64::from(ring) * TAU / 2.0 / f64::from(RINGS);
        for i in 0..AROUND {
            let a = f64::from(i) * TAU / f64::from(AROUND);
            let unit = DVec3::new(up.sin() * a.cos(), -up.cos(), up.sin() * a.sin());
            points.push((centre + unit * half, (unit / half).normalize()));
            if ring < RINGS {
                let next = (i + 1) % AROUND;
                let (low, high) = (ring * AROUND, (ring + 1) * AROUND);
                triangles.push([low + i, low + next, high + next]);
                triangles.push([low + i, high + next, high + i]);
            }
        }
    }
    mesh.smooth(&points, &triangles);
}
