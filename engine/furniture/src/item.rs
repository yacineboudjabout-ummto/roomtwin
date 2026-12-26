use glam::{DVec2, DVec3};

use crate::{
    kind::{ItemKind, Mount},
    model::{Part, Role, Size, parts},
};

/// Slack for floating point error. Things this close are touching.
pub(crate) const EPS: f64 = 1e-6;

/// A piece of furniture in the room.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Item {
    /// What it is.
    pub kind: ItemKind,
    /// Outer size.
    pub size: Size,
    /// Middle of its footprint, at the height it stands on.
    pub position: DVec3,
    /// Turn around y in radians, counter-clockwise seen from above.
    pub rotation: f64,
    /// The user does not want it moved.
    pub locked: bool,
}

/// How a door opens.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DoorSwing {
    /// Which opening of the room.
    pub opening: usize,
    /// Hinged at the end nearest the wall's first corner.
    pub hinge_at_start: bool,
    /// Swings into the room.
    pub inward: bool,
}

/// How far the numbers may be off.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Accuracy<'a> {
    /// Each room corner, in metres.
    pub corner_m: f64,
    /// The whole room, as a share. 0.03 means 3%.
    pub scale: f64,
    /// Ceiling height, in metres.
    pub ceiling_m: f64,
    /// Each size of an item, in metres.
    pub item_m: f64,
    /// Walls whose length was read from a tape measure.
    pub typed_walls: &'a [usize],
    /// Walls that were not seen, only guessed.
    pub guessed_walls: &'a [usize],
}

/// Combines independent errors.
pub(crate) fn root_sum_square(errors: &[f64]) -> f64 {
    errors.iter().map(|e| e * e).sum::<f64>().sqrt()
}

impl Item {
    pub(crate) fn centre(&self) -> DVec2 {
        DVec2::new(self.position.x, self.position.z)
    }

    /// The item's x and z axes on the floor.
    pub(crate) fn axes(&self) -> [DVec2; 2] {
        let (s, c) = self.rotation.sin_cos();
        [DVec2::new(c, -s), DVec2::new(s, c)]
    }

    pub(crate) fn to_floor(self, local: DVec2) -> DVec2 {
        let [x, z] = self.axes();
        self.centre() + x * local.x + z * local.y
    }

    pub(crate) fn to_local(self, floor: DVec2) -> DVec2 {
        let [x, z] = self.axes();
        let d = floor - self.centre();
        DVec2::new(d.dot(x), d.dot(z))
    }

    pub(crate) fn half(&self) -> DVec2 {
        DVec2::new(self.size.width, self.size.depth) / 2.0
    }

    pub(crate) fn top(&self) -> f64 {
        self.position.y + self.size.height
    }

    /// Footprint corners, in order.
    pub(crate) fn corners(self) -> [DVec2; 4] {
        rectangle(-self.half(), self.half()).map(|p| self.to_floor(p))
    }

    pub(crate) fn parts(&self) -> Vec<Part> {
        parts(self.kind, self.size)
    }

    /// Height of the highest surface of this item under a point on the floor.
    pub(crate) fn surface_under(&self, floor: DVec2) -> Option<f64> {
        let p = self.to_local(floor);
        self.parts()
            .iter()
            .filter(|part| {
                part.supports
                    && (part.min.x - EPS..=part.max.x + EPS).contains(&p.x)
                    && (part.min.z - EPS..=part.max.z + EPS).contains(&p.y)
            })
            .map(|part| self.position.y + part.max.y)
            .max_by(f64::total_cmp)
    }

    /// Does this item stand on `other`?
    pub(crate) fn stands_on(&self, other: &Item) -> bool {
        self.kind.mount() == Mount::Surface
            && self.position.y > EPS
            && other
                .surface_under(self.centre())
                .is_some_and(|y| (y - self.position.y).abs() < 1e-4)
    }
}

pub(crate) fn rectangle(low: DVec2, high: DVec2) -> [DVec2; 4] {
    [
        low,
        DVec2::new(high.x, low.y),
        high,
        DVec2::new(low.x, high.y),
    ]
}

/// The first item hit by a ray, for tapping in 3D. Uses each item's bounds.
pub fn pick_item(items: &[Item], eye: DVec3, direction: DVec3) -> Option<usize> {
    let hit = |item: &Item| -> Option<f64> {
        let [x, z] = item.axes();
        let local = |v: DVec3| {
            let floor = DVec2::new(v.x, v.z);
            DVec3::new(floor.dot(x), v.y, floor.dot(z))
        };
        let from = local(eye - item.position);
        let along = local(direction);
        let half = item.half();
        let low = DVec3::new(-half.x, 0.0, -half.y);
        let high = DVec3::new(half.x, item.size.height, half.y);
        let (mut near, mut far) = (0.0_f64, f64::INFINITY);
        for axis in 0..3 {
            if along[axis].abs() < 1e-12 {
                if from[axis] < low[axis] || from[axis] > high[axis] {
                    return None;
                }
                continue;
            }
            let a = (low[axis] - from[axis]) / along[axis];
            let b = (high[axis] - from[axis]) / along[axis];
            near = near.max(a.min(b));
            far = far.min(a.max(b));
        }
        (near <= far).then_some(near)
    };
    items
        .iter()
        .enumerate()
        .filter_map(|(i, item)| Some((i, hit(item)?)))
        .min_by(|a, b| a.1.total_cmp(&b.1))
        .map(|(i, _)| i)
}

/// The glass of a screen, in the axes of the room.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Screen {
    /// Its middle.
    pub middle: DVec3,
    /// From the middle to the right edge.
    pub across: DVec3,
    /// From the middle to the upper edge.
    pub up: DVec3,
    /// Towards the viewer, with length 1.
    pub facing: DVec3,
}

/// The largest screen of an item, if it has one.
pub fn screen_of(item: &Item) -> Option<Screen> {
    let glass = item
        .parts()
        .into_iter()
        .filter(|part| part.role == Role::Screen)
        .max_by(|a, b| {
            let area = |p: &Part| (p.max.x - p.min.x) * (p.max.y - p.min.y);
            area(a).total_cmp(&area(b))
        })?;
    let [x, z] = item.axes().map(|axis| DVec3::new(axis.x, 0.0, axis.y));
    let half = (glass.max - glass.min) / 2.0;
    let middle = (glass.min + glass.max) / 2.0;
    Some(Screen {
        middle: item.position + x * middle.x + DVec3::Y * middle.y + z * glass.max.z,
        across: x * half.x,
        up: DVec3::Y * half.y,
        facing: z,
    })
}

/// Does any item stand in the way of light that arrives from this direction?
pub fn is_shaded(items: &[Item], at: DVec3, towards_light: DVec3) -> bool {
    items.iter().any(|item| {
        let [x, z] = item.axes();
        let local = |v: DVec3| {
            let floor = DVec2::new(v.x, v.z);
            DVec3::new(floor.dot(x), v.y, floor.dot(z))
        };
        let (from, along) = (local(at - item.position), local(towards_light));
        item.parts().iter().any(|part| {
            let (mut near, mut far) = (1e-6_f64, f64::INFINITY);
            for i in 0..3 {
                if along[i].abs() < 1e-12 {
                    if from[i] < part.min[i] || from[i] > part.max[i] {
                        return false;
                    }
                    continue;
                }
                let (a, b) = (
                    (part.min[i] - from[i]) / along[i],
                    (part.max[i] - from[i]) / along[i],
                );
                near = near.max(a.min(b));
                far = far.min(a.max(b));
            }
            near < far
        })
    })
}
