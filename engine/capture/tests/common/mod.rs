//! A simulated phone in a simulated room. The floor is at y = -1.4, because
//! the phone calls its own starting point zero.
#![allow(dead_code, clippy::unwrap_used)]

use capture::{Anchor, CameraPose, Frame, Marked, Plane, TapScan, Tracking, View};
use glam::{DQuat, DVec2, DVec3};

pub const FLOOR: f64 = -1.4;

pub struct Phone {
    pub scan: TapScan,
    pub time: f64,
    /// Aiming error, in radians. Changes a little every frame.
    pub shake: f64,
    pub planes: Vec<Plane>,
    pub anchors: Vec<Anchor>,
    pub tracking: Tracking,
    step: u32,
}

/// A camera at `eye` that looks at `target`. Cameras look along their own -z.
pub fn looking(eye: DVec3, target: DVec3) -> CameraPose {
    let back = (eye - target).normalize();
    let right = DVec3::Y.cross(back).normalize_or(DVec3::X);
    let up = back.cross(right);
    CameraPose {
        position: eye,
        rotation: DQuat::from_mat3(&glam::DMat3::from_cols(right, up, back)),
    }
}

pub fn floor_plane() -> Plane {
    Plane {
        id: 1,
        faces_up: true,
        height: FLOOR,
        area: 4.0,
    }
}

impl Phone {
    pub fn new() -> Self {
        Self {
            scan: TapScan::new(false),
            time: 0.0,
            shake: 0.0,
            planes: vec![floor_plane()],
            anchors: vec![],
            tracking: Tracking::Good,
            step: 0,
        }
    }

    pub fn frame(&mut self, camera: CameraPose) -> View {
        self.time += 1.0 / 30.0;
        self.scan.on_frame(&Frame {
            time: self.time,
            tracking: self.tracking,
            camera,
            centre: DVec2::ZERO,
            planes: self.planes.clone(),
            anchors: self.anchors.clone(),
            uprights: vec![],
        })
    }

    /// Holds the phone on a target for half a second.
    pub fn aim(&mut self, eye: DVec3, target: DVec3) -> View {
        let mut view = None;
        for _ in 0..15 {
            self.step += 1;
            let a = f64::from(self.step) * 2.4;
            let mut camera = looking(eye, target);
            camera.rotation *= DQuat::from_rotation_x(self.shake * a.sin())
                * DQuat::from_rotation_y(self.shake * a.cos());
            view = Some(self.frame(camera));
        }
        view.unwrap()
    }

    /// Stands 1.2 m from a corner, towards the middle of the room, and marks it.
    pub fn mark_corner(&mut self, corner: (f64, f64), middle: (f64, f64)) -> Marked {
        let target = DVec3::new(corner.0, FLOOR, corner.1);
        let inwards = DVec3::new(middle.0 - corner.0, 0.0, middle.1 - corner.1).normalize();
        let eye = DVec3::new(corner.0, 0.0, corner.1) + inwards * 1.2;
        self.aim(eye, target);
        let marked = self.scan.mark().unwrap();
        if let Marked::Corner { id, at } = marked {
            self.anchors.push(Anchor { id, position: at });
        }
        marked
    }

    /// Marks every corner, closes the room and measures the ceiling.
    pub fn walk(&mut self, corners: &[(f64, f64)], ceiling: f64) {
        let n = corners.len() as f64;
        let middle = (
            corners.iter().map(|c| c.0).sum::<f64>() / n,
            corners.iter().map(|c| c.1).sum::<f64>() / n,
        );
        for &c in corners {
            assert!(matches!(self.mark_corner(c, middle), Marked::Corner { .. }));
        }
        assert_eq!(self.mark_corner(corners[0], middle), Marked::Closed);
        let (x, z) = corners[1];
        let eye = DVec3::new((x + middle.0) / 2.0, 0.0, (z + middle.1) / 2.0);
        self.aim(eye, DVec3::new(x, FLOOR + ceiling, z));
        assert!(matches!(self.scan.mark(), Ok(Marked::Ceiling { .. })));
    }
}
