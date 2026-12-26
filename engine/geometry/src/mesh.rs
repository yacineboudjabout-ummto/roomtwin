use glam::{DVec2, DVec3};

use crate::{
    room::{RoomError, RoomShape},
    triangulate::triangulate,
};

/// How far walls reach outwards. Only for looks: rooms are measured inside.
const WALL_THICKNESS_M: f64 = 0.12;

/// Light blockers sit just outside the visible faces.
const BLOCKER_OFFSET_M: f64 = 0.02;

/// Triangles with one normal per vertex. Front faces run counter-clockwise.
#[derive(Debug, Clone, Default, PartialEq)]
pub struct Mesh {
    /// x, y and z of each vertex, in metres.
    pub positions: Vec<f32>,
    /// x, y and z of each vertex normal.
    pub normals: Vec<f32>,
    /// Three vertices per triangle.
    pub indices: Vec<u32>,
}

impl Mesh {
    fn push(&mut self, points: &[DVec3], normal: DVec3, triangles: &[[u32; 3]]) {
        let first = (self.positions.len() / 3) as u32;
        for p in points {
            self.positions.extend(p.as_vec3().to_array());
            self.normals.extend(normal.as_vec3().to_array());
        }
        self.indices
            .extend(triangles.iter().flatten().map(|i| first + i));
    }

    /// Adds a flat convex face, turned so that it faces `towards`.
    pub fn face(&mut self, points: &[DVec3], towards: DVec3) {
        let normal = towards.normalize();
        self.smooth(
            &points.iter().map(|&p| (p, normal)).collect::<Vec<_>>(),
            &(1..points.len() as u32 - 1)
                .map(|i| [0, i, i + 1])
                .collect::<Vec<_>>(),
        );
    }

    /// Adds triangles over points that each have their own normal. Turns every
    /// triangle to face the way its normals point.
    pub fn smooth(&mut self, points: &[(DVec3, DVec3)], triangles: &[[u32; 3]]) {
        let first = (self.positions.len() / 3) as u32;
        for (p, n) in points {
            self.positions.extend(p.as_vec3().to_array());
            self.normals.extend(n.as_vec3().to_array());
        }
        for &[a, b, c] in triangles {
            let [(pa, na), (pb, nb), (pc, nc)] = [a, b, c].map(|i| points[i as usize]);
            let faces = (pb - pa).cross(pc - pa).dot(na + nb + nc) >= 0.0;
            let turned = if faces { [a, b, c] } else { [a, c, b] };
            self.indices.extend(turned.map(|i| first + i));
        }
    }

    /// Adds a piece of floor between two cuts across a wall, unless it is empty.
    fn strip(&mut self, from: (DVec2, DVec2), to: (DVec2, DVec2)) {
        let area = (to.0 - from.0).perp_dot(from.1 - from.0).abs()
            + (to.1 - from.1).perp_dot(to.0 - from.1).abs();
        if area > 1e-9 {
            let points = [from.0, to.0, to.1, from.1].map(|p| at(p, 0.0));
            self.quad(points, DVec3::Y);
        }
    }

    /// Adds a flat four-sided face, turned so that it faces `towards`.
    fn quad(&mut self, points: [DVec3; 4], towards: DVec3) {
        let [a, b, c, _] = points;
        let faces = (b - a).cross(c - a).dot(towards) > 0.0;
        let order = if faces {
            [[0, 1, 2], [0, 2, 3]]
        } else {
            [[0, 2, 1], [0, 3, 2]]
        };
        self.push(&points, towards, &order);
    }
}

/// The parts of a room that are drawn or that shape the light.
#[derive(Debug, Clone, PartialEq)]
pub struct RoomMeshes {
    /// Faces up.
    pub floor: Mesh,
    /// Inner wall faces and the sides of openings. They face into the room, so
    /// a renderer that skips back faces hides walls nearest the camera.
    pub walls: Mesh,
    /// The wall footprint on the floor, like the thick lines of a plan.
    pub base: Mesh,
    /// Walls and ceiling as seen by light. Not for drawing. Faces both ways.
    pub light_blockers: Mesh,
}

impl RoomMeshes {
    /// Keeps light out of doors and passages: only windows let it in. `closed`
    /// are positions in the list of openings.
    pub fn close(&mut self, shape: &RoomShape, closed: &[usize]) {
        for opening in closed.iter().filter_map(|&i| shape.openings.get(i)) {
            let (start, end) = shape.wall(opening.wall);
            let along = (end - start).normalize();
            let out = outwards(along);
            let hole = Rect {
                left: opening.offset,
                right: opening.offset + opening.width,
                bottom: opening.sill,
                top: opening.sill + opening.height,
            };
            let quad = hole
                .corners()
                .map(|(u, y)| at(start + along * u + out * BLOCKER_OFFSET_M, y));
            self.light_blockers.quad(quad, at(out, 0.0));
            self.light_blockers.quad(quad, at(-out, 0.0));
        }
    }
}

/// Builds the room. Fails when [`RoomShape::check`] does.
pub fn room_meshes(shape: &RoomShape) -> Result<RoomMeshes, RoomError> {
    shape.check()?;
    let floor_triangles = triangulate(&shape.corners)?;
    // Counter-clockwise in (x, z) faces down when Y is up, so turn them over.
    let facing_up: Vec<_> = floor_triangles
        .iter()
        .map(|[a, b, c]| [*a, *c, *b])
        .collect();

    let mut floor = Mesh::default();
    let points: Vec<_> = shape.corners.iter().map(|&c| at(c, 0.0)).collect();
    floor.push(&points, DVec3::Y, &facing_up);

    let mut walls = Mesh::default();
    let mut base = Mesh::default();
    let mut light_blockers = Mesh::default();

    let blocker_corners = moved_out(shape, BLOCKER_OFFSET_M);
    let ceiling: Vec<_> = blocker_corners
        .iter()
        .map(|&c| at(c, shape.ceiling_height))
        .collect();
    light_blockers.push(&ceiling, DVec3::Y, &facing_up);
    light_blockers.push(&ceiling, DVec3::NEG_Y, &floor_triangles);

    let outer_corners = moved_out(shape, WALL_THICKNESS_M);
    for index in 0..shape.corners.len() {
        let next = (index + 1) % shape.corners.len();
        let (start, end) = shape.wall(index);
        let along = (end - start).normalize();
        let out = outwards(along);
        let holes: Vec<_> = shape
            .openings
            .iter()
            .filter(|o| o.wall == index)
            .map(|o| Rect {
                left: o.offset,
                right: o.offset + o.width,
                bottom: o.sill,
                top: o.sill + o.height,
            })
            .collect();
        let point = |u: f64, y: f64, depth: f64| at(start + along * u + out * depth, y);
        let inwards = at(-out, 0.0);

        let face = Rect {
            left: 0.0,
            right: start.distance(end),
            bottom: 0.0,
            top: shape.ceiling_height,
        };
        for r in face.without(&holes) {
            walls.quad(r.corners().map(|(u, y)| point(u, y, 0.0)), inwards);
        }
        for hole in &holes {
            hole_sides(&mut walls, hole, &point, at(along, 0.0));
        }

        footprint(
            &mut base,
            &holes,
            (start, end),
            (outer_corners[index], outer_corners[next]),
        );

        let blocker = Rect {
            left: (blocker_corners[index] - start).dot(along),
            right: (blocker_corners[next] - start).dot(along),
            ..face
        };
        for r in blocker.without(&holes) {
            let quad = r.corners().map(|(u, y)| point(u, y, BLOCKER_OFFSET_M));
            light_blockers.quad(quad, inwards);
            light_blockers.quad(quad, -inwards);
        }
    }
    Ok(RoomMeshes {
        floor,
        walls,
        base,
        light_blockers,
    })
}

fn at(p: DVec2, y: f64) -> DVec3 {
    DVec3::new(p.x, y, p.y)
}

/// Direction out of the room for a wall that runs along `along`.
fn outwards(along: DVec2) -> DVec2 {
    DVec2::new(along.y, -along.x)
}

/// The strip of floor under a wall, except where a hole reaches the floor.
fn footprint(mesh: &mut Mesh, holes: &[Rect], inner: (DVec2, DVec2), outer: (DVec2, DVec2)) {
    let along = (inner.1 - inner.0).normalize();
    let out = outwards(along) * WALL_THICKNESS_M;
    let mut doors: Vec<_> = holes.iter().filter(|h| h.bottom <= 0.0).collect();
    doors.sort_by(|a, b| a.left.total_cmp(&b.left));
    let mut from = (inner.0, outer.0);
    for door in doors {
        let (left, right) = (inner.0 + along * door.left, inner.0 + along * door.right);
        mesh.strip(from, (left, left + out));
        from = (right, right + out);
    }
    mesh.strip(from, (inner.1, outer.1));
}

/// The four faces you see when looking through a hole in a thick wall.
fn hole_sides(mesh: &mut Mesh, hole: &Rect, point: &impl Fn(f64, f64, f64) -> DVec3, along: DVec3) {
    let mut side = |(u0, y0): (f64, f64), (u1, y1): (f64, f64), towards: DVec3| {
        let quad = [
            point(u0, y0, 0.0),
            point(u1, y1, 0.0),
            point(u1, y1, WALL_THICKNESS_M),
            point(u0, y0, WALL_THICKNESS_M),
        ];
        mesh.quad(quad, towards);
    };
    let [a, b, c, d] = hole.corners();
    side(a, b, DVec3::Y);
    side(b, c, -along);
    side(c, d, DVec3::NEG_Y);
    side(d, a, along);
}

/// The outline with every wall moved outwards by `distance`, corners closed.
fn moved_out(shape: &RoomShape, distance: f64) -> Vec<DVec2> {
    let count = shape.corners.len();
    let out = |index: usize| {
        let (a, b) = shape.wall(index);
        outwards((b - a).normalize())
    };
    (0..count)
        .map(|i| {
            let (before, after) = (out((i + count - 1) % count), out(i));
            let mitre = (before + after) / (1.0 + before.dot(after)).max(1e-6);
            // Very sharp corners would otherwise shoot far away.
            shape.corners[i] + mitre.clamp_length_max(4.0) * distance
        })
        .collect()
}

/// Part of a wall: distance along it, and height.
#[derive(Debug, Clone, Copy)]
struct Rect {
    left: f64,
    right: f64,
    bottom: f64,
    top: f64,
}

impl Rect {
    fn corners(&self) -> [(f64, f64); 4] {
        [
            (self.left, self.bottom),
            (self.right, self.bottom),
            (self.right, self.top),
            (self.left, self.top),
        ]
    }

    /// Cuts the rectangle along every hole edge and keeps the solid pieces.
    fn without(&self, holes: &[Rect]) -> Vec<Rect> {
        let cuts = |from: f64, to: f64, edges: Vec<f64>| {
            let mut all: Vec<_> = edges
                .into_iter()
                .filter(|e| *e > from && *e < to)
                .chain([from, to])
                .collect();
            all.sort_by(f64::total_cmp);
            all.dedup();
            all
        };
        let columns = cuts(
            self.left,
            self.right,
            holes.iter().flat_map(|h| [h.left, h.right]).collect(),
        );
        let rows = cuts(
            self.bottom,
            self.top,
            holes.iter().flat_map(|h| [h.bottom, h.top]).collect(),
        );
        let mut solid = Vec::new();
        for u in columns.windows(2) {
            for y in rows.windows(2) {
                let (mid_u, mid_y) = (f64::midpoint(u[0], u[1]), f64::midpoint(y[0], y[1]));
                let open = holes.iter().any(|h| {
                    (h.left..h.right).contains(&mid_u) && (h.bottom..h.top).contains(&mid_y)
                });
                if !open {
                    solid.push(Rect {
                        left: u[0],
                        right: u[1],
                        bottom: y[0],
                        top: y[1],
                    });
                }
            }
        }
        solid
    }
}
