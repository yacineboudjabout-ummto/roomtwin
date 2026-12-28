use std::{
    collections::HashMap,
    hash::{BuildHasherDefault, Hasher},
};

use glam::{DQuat, DVec2, DVec3, Vec3};

use crate::pieces::Placement;

/// Points closer together than this are one, in metres.
const VOXEL_M: f64 = 0.04;

/// Size of the squares that record free space, in metres.
pub(crate) const FREE_M: f64 = 0.06;

/// Depth from motion is best between these, in metres.
const NEAREST_M: f64 = 0.3;
const FURTHEST_M: f64 = 5.0;

/// Less certain pixels are dropped, out of 255. Design assumption.
const MIN_CONFIDENCE: u8 = 100;

/// Free space ends this far before a surface, in metres.
const BEFORE_SURFACE_M: f64 = 0.1;

/// One line of sight in this many pixels, in both directions, marks free space.
const FREE_STEP: usize = 5;

/// Quick, and without the random seed of the standard one: the same scan always
/// gives the same room, to the last digit.
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct Mixer(u64);

impl Hasher for Mixer {
    fn finish(&self) -> u64 {
        self.0 ^ (self.0 >> 29)
    }

    fn write(&mut self, bytes: &[u8]) {
        for byte in bytes {
            self.write_u64(u64::from(*byte));
        }
    }

    fn write_u64(&mut self, value: u64) {
        self.0 = (self.0.rotate_left(5) ^ value).wrapping_mul(0x517C_C1B7_2722_0A95);
    }

    fn write_i16(&mut self, value: i16) {
        self.write_u64(u64::from(value.cast_unsigned()));
    }

    fn write_i32(&mut self, value: i32) {
        self.write_u64(u64::from(value.cast_unsigned()));
    }

    fn write_usize(&mut self, value: usize) {
        self.write_u64(value as u64);
    }
}

pub(crate) type FixedMap<K, V> = HashMap<K, V, BuildHasherDefault<Mixer>>;

/// One depth image and the camera that took it.
#[derive(Debug, Clone, Copy)]
pub struct DepthImage<'a> {
    /// In pixels.
    pub width: usize,
    /// In pixels.
    pub height: usize,
    /// Distance along the viewing direction, row by row. Zero is unknown.
    pub depth_mm: &'a [u16],
    /// From 0 to 255, row by row.
    pub confidence: &'a [u8],
    /// Focal lengths, in pixels.
    pub focal: DVec2,
    /// Where the lens points, in pixels from the top left.
    pub centre: DVec2,
    /// Of the camera.
    pub position: DVec3,
    /// Turns camera axes into the world's. The camera looks along negative z,
    /// with x to the right of the image and y up.
    pub rotation: DQuat,
}

impl DepthImage<'_> {
    fn is_sound(&self) -> bool {
        let pixels = self.width * self.height;
        pixels > 0
            && self.depth_mm.len() == pixels
            && self.confidence.len() == pixels
            && self.focal.is_finite()
            && self.focal.min_element() > 0.0
            && self.centre.is_finite()
            && self.position.is_finite()
            && self.rotation.is_finite()
    }
}

/// The average of the points in one small cube.
#[derive(Debug, Clone, Copy)]
struct Voxel {
    mean: Vec3,
    weight: f32,
    count: u16,
    /// How often the camera looked through it at something behind.
    passes: u16,
}

impl Voxel {
    /// Seen more than once, and hardly ever looked through. One line of sight
    /// is checked for every 25 pixels, so on a real surface `count` is far
    /// larger.
    fn is_real(&self) -> bool {
        self.count >= 2 && u32::from(self.passes) * 3 <= u32::from(self.count)
    }
}

/// Everything seen so far, in limited memory.
#[derive(Debug, Clone, Default)]
pub struct DepthMap {
    voxels: FixedMap<[i16; 3], Voxel>,
    /// How often each square was looked through, and from how near and where at
    /// best.
    free: FixedMap<[i16; 2], (u16, f32, DVec2)>,
    path: Vec<DVec2>,
    /// There was nothing left to forget.
    is_full: bool,
}

fn cell<const N: usize>(at: [f64; N], size: f64) -> Option<[i16; N]> {
    let mut key = [0; N];
    for (key, value) in key.iter_mut().zip(at) {
        let index = (value / size).floor();
        if index.abs() >= f64::from(i16::MAX) {
            return None;
        }
        *key = index as i16;
    }
    Some(key)
}

impl DepthMap {
    /// About 10 MB.
    pub const MAX_VOXELS: usize = 200_000;
    const MAX_FREE: usize = 60_000;

    /// Nothing seen yet.
    pub fn new() -> Self {
        Self::default()
    }

    /// Number of separate points.
    pub fn len(&self) -> usize {
        self.voxels.len()
    }

    /// Nothing seen yet.
    pub fn is_empty(&self) -> bool {
        self.voxels.is_empty()
    }

    /// Adds what one image shows. Damaged images change nothing.
    pub fn add(&mut self, image: &DepthImage<'_>) {
        if !image.is_sound() {
            return;
        }
        let eye = DVec2::new(image.position.x, image.position.z);
        if self
            .path
            .last()
            .is_none_or(|last| last.distance(eye) > 0.05)
        {
            self.path.push(eye);
        }
        for v in 0..image.height {
            for u in 0..image.width {
                let i = v * image.width + u;
                let depth = f64::from(image.depth_mm[i]) / 1000.0;
                let confidence = image.confidence[i];
                if confidence < MIN_CONFIDENCE || !(NEAREST_M..=FURTHEST_M).contains(&depth) {
                    continue;
                }
                let pixel = DVec2::new(u as f64 + 0.5, v as f64 + 0.5) - image.centre;
                let seen = DVec3::new(
                    pixel.x / image.focal.x * depth,
                    -pixel.y / image.focal.y * depth,
                    -depth,
                );
                let point = image.position + image.rotation * seen;
                // Errors grow with the square of the distance.
                let weight = f64::from(confidence) / 255.0 / (depth * depth).max(0.25);
                self.add_point(point, weight as f32);
                if u % FREE_STEP == 0 && v % FREE_STEP == 0 {
                    self.add_free(eye, DVec2::new(point.x, point.z));
                    self.look_through(image.position, point);
                }
            }
        }
    }

    /// Adds everything another map has seen, laid at `place`.
    pub(crate) fn absorb(&mut self, other: &Self, place: &Placement) {
        for voxel in other.voxels.values().filter(|v| v.is_real()) {
            let mean = place.apply(voxel.mean.as_dvec3());
            let Some(key) = cell(mean.to_array(), VOXEL_M) else {
                continue;
            };
            let mean = mean.as_vec3();
            if let Some(known) = self.voxels.get_mut(&key) {
                known.weight += voxel.weight;
                known.mean += (mean - known.mean) * (voxel.weight / known.weight);
                known.count = known.count.saturating_add(voxel.count);
                known.passes = known.passes.saturating_add(voxel.passes);
            } else {
                self.voxels.insert(key, Voxel { mean, ..*voxel });
            }
        }
        for (key, (passes, away, from)) in &other.free {
            let middle = DVec2::new(f64::from(key[0]) + 0.5, f64::from(key[1]) + 0.5) * FREE_M;
            let Some(key) = cell(place.flat(middle).to_array(), FREE_M) else {
                continue;
            };
            let seen = self
                .free
                .entry(key)
                .or_insert((0, f32::INFINITY, DVec2::ZERO));
            seen.0 = seen.0.saturating_add(*passes);
            if *away < seen.1 {
                (seen.1, seen.2) = (*away, place.flat(*from));
            }
        }
        self.path.extend(other.path.iter().map(|p| place.flat(*p)));
    }

    fn add_point(&mut self, point: DVec3, weight: f32) {
        let Some(key) = cell(point.to_array(), VOXEL_M) else {
            return;
        };
        if self.voxels.len() >= Self::MAX_VOXELS && !self.is_full {
            self.forget_noise();
        }
        if let Some(voxel) = self.voxels.get_mut(&key) {
            voxel.weight += weight;
            voxel.mean += (point.as_vec3() - voxel.mean) * (weight / voxel.weight);
            voxel.count = voxel.count.saturating_add(1);
        } else if self.voxels.len() < Self::MAX_VOXELS {
            self.voxels.insert(
                key,
                Voxel {
                    mean: point.as_vec3(),
                    weight,
                    count: 1,
                    passes: 0,
                },
            );
        }
    }

    /// Drops what was looked through, then what was seen least. Real surfaces are
    /// seen many times.
    fn forget_noise(&mut self) {
        for seen in 1..=4 {
            self.voxels
                .retain(|_, voxel| voxel.count > seen && voxel.is_real());
            if self.voxels.len() < Self::MAX_VOXELS * 3 / 4 {
                return;
            }
        }
        self.is_full = self.voxels.len() >= Self::MAX_VOXELS;
    }

    /// Counts against every point between the camera and what it sees.
    fn look_through(&mut self, from: DVec3, to: DVec3) {
        let length = from.distance(to) - BEFORE_SURFACE_M;
        let Some(along) = (to - from).try_normalize() else {
            return;
        };
        for i in 0..(length.max(0.0) / VOXEL_M) as usize {
            let at = from + along * ((i as f64 + 0.5) * VOXEL_M);
            if let Some(voxel) =
                cell(at.to_array(), VOXEL_M).and_then(|key| self.voxels.get_mut(&key))
            {
                voxel.passes = voxel.passes.saturating_add(1);
            }
        }
    }

    fn add_free(&mut self, from: DVec2, to: DVec2) {
        let length = from.distance(to) - BEFORE_SURFACE_M;
        let Some(along) = (to - from).try_normalize() else {
            return;
        };
        let mut last = None;
        for i in 0..=(length.max(0.0) / (FREE_M / 2.0)) as usize {
            let at = from + along * (i as f64 * FREE_M / 2.0);
            let key = cell(at.to_array(), FREE_M);
            if key == last {
                continue;
            }
            last = key;
            let Some(key) = key else { return };
            if self.free.len() < Self::MAX_FREE || self.free.contains_key(&key) {
                let away = at.distance(from) as f32;
                let seen = self.free.entry(key).or_insert((0, away, from));
                seen.0 = seen.0.saturating_add(1);
                if away < seen.1 {
                    (seen.1, seen.2) = (away, from);
                }
            }
        }
    }

    /// Points that were seen more than once, and how much each can be trusted,
    /// up to 1. A few looks from nearby are worth more than many from afar.
    pub(crate) fn points(&self) -> impl Iterator<Item = (DVec3, f64)> {
        self.voxels
            .values()
            .filter(|v| v.is_real())
            .map(|v| (v.mean.as_dvec3(), f64::from(v.weight.min(1.0))))
    }

    /// Middles of the squares the camera looked through more than once, each
    /// with the nearest place it was seen from.
    pub(crate) fn free(&self) -> impl Iterator<Item = (DVec2, DVec2)> {
        self.free
            .iter()
            .filter(|(_, (passes, _, _))| *passes >= 2)
            .map(|(key, (_, _, from))| {
                let middle = DVec2::new(f64::from(key[0]) + 0.5, f64::from(key[1]) + 0.5);
                (middle * FREE_M, *from)
            })
    }

    /// Where the camera has been.
    pub(crate) fn path(&self) -> &[DVec2] {
        &self.path
    }
}
