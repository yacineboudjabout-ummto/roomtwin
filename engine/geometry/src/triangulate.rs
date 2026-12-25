use glam::DVec2;

use crate::outline::{OutlineError, winding};

/// Twice the smallest area that counts as a real corner, in square metres.
const FLAT: f64 = 1e-12;

/// Fills a simple counter-clockwise outline with triangles by cutting off one
/// corner at a time. Returns corner indices, counter-clockwise.
///
/// The outline must not cross itself; [`crate::RoomShape::check`] ensures that.
pub fn triangulate(corners: &[DVec2]) -> Result<Vec<[u32; 3]>, OutlineError> {
    winding(corners)?;
    let mut left: Vec<u32> = (0..).take(corners.len()).collect();
    let mut triangles = Vec::with_capacity(corners.len() - 2);
    while left.len() > 3 {
        let count = left.len();
        let around = |i: usize| {
            [
                left[(i + count - 1) % count],
                left[i],
                left[(i + 1) % count],
            ]
        };
        let ear = (0..count)
            .find(|&i| is_ear(corners, &left, around(i)))
            .ok_or(OutlineError::NoArea)?;
        triangles.push(around(ear));
        left.remove(ear);
    }
    triangles.push([left[0], left[1], left[2]]);
    Ok(triangles)
}

fn is_ear(corners: &[DVec2], left: &[u32], ear: [u32; 3]) -> bool {
    let [a, b, c] = ear.map(|i| corners[i as usize]);
    let area = (b - a).perp_dot(c - a);
    if area < -FLAT {
        return false;
    }
    if area <= FLAT {
        // A corner in the middle of a straight wall can go without leaving a gap.
        return true;
    }
    left.iter().filter(|i| !ear.contains(i)).all(|&i| {
        let p = corners[i as usize];
        let outside = |a: DVec2, b: DVec2| (b - a).perp_dot(p - a) < 0.0;
        outside(a, b) || outside(b, c) || outside(c, a)
    })
}
