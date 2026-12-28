//! A virtual depth camera in an imaginary room. The floor is at y = -1.4.
#![allow(dead_code, clippy::unwrap_used)]

use glam::{DQuat, DVec2, DVec3};
use reconstruct::{DepthImage, DepthMap, Found, Surroundings, find_room};

pub const FLOOR: f64 = -1.4;
const WIDTH: usize = 160;
const HEIGHT: usize = 90;

/// A box standing on the floor: low corner, high corner, height.
pub type Furniture = ((f64, f64), (f64, f64), f64);

pub struct World {
    pub corners: Vec<(f64, f64)>,
    pub ceiling: f64,
    pub furniture: Vec<Furniture>,
    /// Walls without texture. Depth from motion sees nothing there.
    pub blank: Vec<usize>,
    /// An open door: wall, start and end along it. 2 m high. Behind it is a
    /// corridor that ends 3 m away.
    pub door: Option<(usize, f64, f64)>,
    /// Depth error at 1 m, as a share. Grows with distance.
    pub noise: f64,
    /// Share of the pixels that are plain wrong.
    pub wrong: f64,
    seed: u64,
}

/// Whatever takes in depth images.
pub trait Eye {
    fn see(&mut self, image: &DepthImage<'_>);
}

impl Eye for DepthMap {
    fn see(&mut self, image: &DepthImage<'_>) {
        self.add(image);
    }
}

struct Hit {
    distance: f64,
    blank: bool,
}

impl World {
    pub fn new(corners: &[(f64, f64)]) -> Self {
        Self {
            corners: corners.to_vec(),
            ceiling: 2.5,
            furniture: vec![],
            blank: vec![],
            door: None,
            noise: 0.008,
            wrong: 0.01,
            seed: 0x9E37_79B9_7F4A_7C15,
        }
    }

    fn random(&mut self) -> f64 {
        self.seed ^= self.seed << 13;
        self.seed ^= self.seed >> 7;
        self.seed ^= self.seed << 17;
        (self.seed >> 11) as f64 / (1u64 << 53) as f64
    }

    /// Roughly normal, with a spread of 1.
    fn normal(&mut self) -> f64 {
        (0..12).map(|_| self.random()).sum::<f64>() - 6.0
    }

    fn cast(&self, from: DVec3, along: DVec3) -> Hit {
        let mut best = Hit {
            distance: f64::INFINITY,
            blank: false,
        };
        let mut offer = |distance: f64, blank: bool| {
            if distance > 1e-6 && distance < best.distance {
                best = Hit { distance, blank };
            }
        };
        if along.y != 0.0 {
            offer((FLOOR - from.y) / along.y, false);
            offer((FLOOR + self.ceiling - from.y) / along.y, false);
        }
        let n = self.corners.len();
        for i in 0..n {
            let (a, b) = (self.corners[i], self.corners[(i + 1) % n]);
            let (a, b) = (DVec2::new(a.0, a.1), DVec2::new(b.0, b.1));
            let wall = b - a;
            let flat = DVec2::new(along.x, along.z);
            let start = a - DVec2::new(from.x, from.z);
            let cross = flat.perp_dot(wall);
            if cross.abs() < 1e-12 {
                continue;
            }
            let t = start.perp_dot(wall) / cross;
            let s = start.perp_dot(flat) / cross * wall.length();
            if t <= 0.0 || s < 0.0 || s > wall.length() {
                continue;
            }
            let high = from.y + along.y * t - FLOOR;
            match self.door {
                Some((wall, from, to)) if wall == i && s > from && s < to && high < 2.0 => {
                    offer(t + 3.0 / flat.length().max(0.2), false);
                }
                _ => offer(t, self.blank.contains(&i)),
            }
        }
        for ((x1, z1), (x2, z2), height) in &self.furniture {
            let low = DVec3::new(*x1, FLOOR, *z1);
            let high = DVec3::new(*x2, FLOOR + height, *z2);
            let (one, two) = ((low - from) / along, (high - from) / along);
            let enter = one.min(two).max_element();
            let leave = one.max(two).min_element();
            if enter < leave {
                offer(enter, false);
            }
        }
        best
    }

    /// What a depth camera at `eye` reports when it looks at `target`.
    pub fn look(&mut self, map: &mut impl Eye, eye: DVec3, target: DVec3) {
        let back = (eye - target).normalize();
        let right = DVec3::Y.cross(back).normalize();
        let rotation = DQuat::from_mat3(&glam::DMat3::from_cols(right, back.cross(right), back));
        let focal = DVec2::splat(125.0);
        let centre = DVec2::new(WIDTH as f64 / 2.0, HEIGHT as f64 / 2.0);
        let mut depth = vec![0u16; WIDTH * HEIGHT];
        let mut confidence = vec![0u8; WIDTH * HEIGHT];
        for v in 0..HEIGHT {
            for u in 0..WIDTH {
                let pixel = DVec2::new(u as f64 + 0.5, v as f64 + 0.5) - centre;
                let ray = rotation * DVec3::new(pixel.x / focal.x, -pixel.y / focal.y, -1.0);
                // `ray` has a depth of 1, so the distance along it is the depth.
                let hit = self.cast(eye, ray);
                let i = v * WIDTH + u;
                if hit.blank || hit.distance > 8.0 {
                    continue;
                }
                let error = self.noise * hit.distance * hit.distance * self.normal();
                let mut seen = hit.distance + error;
                if self.random() < self.wrong {
                    seen = 0.5 + self.random() * 6.0;
                }
                depth[i] = (seen * 1000.0) as u16;
                confidence[i] = (255.0 - self.random() * 90.0) as u8;
            }
        }
        map.see(&DepthImage {
            width: WIDTH,
            height: HEIGHT,
            depth_mm: &depth,
            confidence: &confidence,
            focal,
            centre,
            position: eye,
            rotation,
        });
    }

    /// Stands at each place and turns around once, looking a little down, level
    /// and a little up.
    pub fn walk(&mut self, places: &[(f64, f64)]) -> DepthMap {
        let mut map = DepthMap::new();
        self.walk_on(&mut map, places);
        map
    }

    pub fn walk_on(&mut self, map: &mut impl Eye, places: &[(f64, f64)]) {
        for &(x, z) in places {
            for step in 0..14 {
                let angle = f64::from(step) * std::f64::consts::TAU / 14.0;
                let eye = DVec3::new(x + 0.1 * angle.cos(), 0.0, z + 0.1 * angle.sin());
                for tilt in [-0.55, 0.05, 0.5] {
                    let ahead = DVec3::new(angle.cos(), tilt, angle.sin());
                    self.look(map, eye, eye + ahead);
                }
            }
        }
    }

    pub fn scan(&mut self, places: &[(f64, f64)]) -> Found {
        let map = self.walk(places);
        find_room(&map, &on_the_floor()).unwrap()
    }
}

pub fn on_the_floor() -> Surroundings {
    Surroundings {
        floor: FLOOR,
        walls: vec![],
        ceiling: None,
    }
}

/// Distance from each real corner to the nearest found one.
pub fn corner_errors(world: &World, found: &Found) -> Vec<f64> {
    world
        .corners
        .iter()
        .map(|&(x, z)| {
            found
                .corners
                .iter()
                .map(|c| c.distance(DVec2::new(x, z)))
                .fold(f64::INFINITY, f64::min)
        })
        .collect()
}

pub fn assert_matches(world: &World, found: &Found, within: f64) {
    assert_eq!(found.corners.len(), world.corners.len(), "{found:?}");
    for (i, error) in corner_errors(world, found).iter().enumerate() {
        assert!(*error < within, "corner {i} is off by {error}: {found:?}");
    }
}
