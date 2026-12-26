use std::f64::consts::FRAC_PI_2;

use geometry::{RoomError, RoomShape};
use glam::DVec2;

/// Walls this close to a right angle are meant to have one: 4 degrees.
const SQUARE_WITHIN: f64 = 0.07;

/// How far the numbers of a room may be off.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Calibration {
    /// Each corner, in metres.
    pub corner_m: f64,
    /// The whole room, as a share.
    pub scale: f64,
    /// Ceiling height, in metres.
    pub ceiling_m: f64,
    /// The ceiling height came from a tape, not from the scan.
    pub ceiling_typed: bool,
    /// What every scanned length was multiplied by.
    pub factor: f64,
}

/// Makes the whole room larger or smaller so that one wall has the length a
/// tape measure gave. Corners stay as uncertain as they were: scaling cannot
/// repair a mark that was off. Doors, windows and a typed ceiling height came
/// from a tape, so they keep their sizes.
pub fn calibrate(
    room: &RoomShape,
    before: Calibration,
    wall: usize,
    real: f64,
    tape_error: f64,
) -> Result<(RoomShape, Calibration), RoomError> {
    if wall >= room.corners.len() {
        return Err(RoomError::NoSuchPart);
    }
    if !(real.is_finite() && real > 0.0) {
        return Err(RoomError::WallTooShort { wall });
    }
    let factor = real / room.wall_length(wall);
    let after = RoomShape {
        corners: room.corners.iter().map(|c| *c * factor).collect(),
        ceiling_height: if before.ceiling_typed {
            room.ceiling_height
        } else {
            room.ceiling_height * factor
        },
        openings: room.openings.clone(),
    };
    after.check()?;
    // The wall was marked at both ends, and the tape was read once.
    let error = (2.0 * before.corner_m.powi(2) + tape_error.powi(2)).sqrt();
    let scale = (error / real).min(before.scale);
    // The ceiling had its own aiming error and a share of the scale error.
    let aiming = before.ceiling_m.powi(2) - (before.scale * room.ceiling_height).powi(2);
    let ceiling_m = if before.ceiling_typed {
        before.ceiling_m
    } else {
        (aiming.max(0.0) + (scale * after.ceiling_height).powi(2))
            .sqrt()
            .min(before.ceiling_m)
    };
    Ok((
        after,
        Calibration {
            corner_m: before.corner_m,
            scale,
            ceiling_m,
            ceiling_typed: before.ceiling_typed,
            factor,
        },
    ))
}

/// A wall as an endless line: a point on it and its direction.
#[derive(Debug, Clone, Copy)]
struct Line {
    point: DVec2,
    along: DVec2,
    /// Which of the two main directions it follows, if any.
    main: Option<bool>,
}

/// Makes corners exactly square where they almost are. Walls that really lean
/// keep their direction. When a corner would have to move further than
/// `within`, the room is not what it seems and stays as it was.
pub fn straighten(corners: &[DVec2], within: f64) -> Vec<DVec2> {
    let count = corners.len();
    if count < 3 {
        return corners.to_vec();
    }
    let walls: Vec<_> = (0..count)
        .map(|i| corners[(i + 1) % count] - corners[i])
        .collect();
    let Some(main) = main_direction(&walls) else {
        return corners.to_vec();
    };
    let mut lines: Vec<_> = (0..count)
        .map(|i| {
            let quarters = ((walls[i].to_angle() - main) / FRAC_PI_2).round();
            let square = off_square(walls[i], main).abs() <= SQUARE_WITHIN;
            Line {
                point: corners[i] + walls[i] / 2.0,
                along: if square {
                    DVec2::from_angle(main + quarters * FRAC_PI_2)
                } else {
                    walls[i].normalize_or(DVec2::X)
                },
                main: square.then_some(quarters as i64 % 2 == 0),
            }
        })
        .collect();
    share_lines(&mut lines, &walls);
    let after: Vec<_> = (0..count)
        .map(|i| meeting(&lines[(i + count - 1) % count], &lines[i], corners[i]))
        .collect();
    let trusted = corners
        .iter()
        .zip(&after)
        .all(|(a, b)| b.is_finite() && a.distance(*b) <= within);
    if trusted { after } else { corners.to_vec() }
}

/// Angle from a wall to the nearest of the four main directions.
fn off_square(wall: DVec2, main: f64) -> f64 {
    let angle = wall.to_angle() - main;
    angle - (angle / FRAC_PI_2).round() * FRAC_PI_2
}

/// The direction that most of the wall length agrees with.
fn main_direction(walls: &[DVec2]) -> Option<f64> {
    let agreeing = |main: f64| {
        walls
            .iter()
            .filter(move |w| off_square(**w, main).abs() <= SQUARE_WITHIN)
    };
    let best = walls.iter().map(|w| w.to_angle()).max_by(|a, b| {
        let length = |main: f64| agreeing(main).map(|w| w.length()).sum::<f64>();
        length(*a).total_cmp(&length(*b))
    })?;
    let total: f64 = agreeing(best).map(|w| w.length()).sum();
    let mean: f64 = agreeing(best)
        .map(|w| off_square(*w, best) * w.length())
        .sum();
    Some(best + mean / total)
}

/// Two walls in a row with the same main direction are one line.
fn share_lines(lines: &mut [Line], walls: &[DVec2]) {
    let count = lines.len();
    let same = |a: &Line, b: &Line| a.main.is_some() && a.main == b.main;
    let Some(start) = (0..count).find(|&i| !same(&lines[(i + count - 1) % count], &lines[i]))
    else {
        return;
    };
    let mut i = 0;
    while i < count {
        let first = (start + i) % count;
        let mut group = vec![first];
        while i + group.len() < count
            && same(&lines[first], &lines[(start + i + group.len()) % count])
        {
            group.push((start + i + group.len()) % count);
        }
        let total: f64 = group.iter().map(|&g| walls[g].length()).sum();
        let point = group
            .iter()
            .map(|&g| lines[g].point * walls[g].length())
            .sum::<DVec2>()
            / total;
        for &g in &group {
            lines[g].point = point;
        }
        i += group.len();
    }
}

/// Where two walls meet. Walls in one line keep the corner that was marked,
/// moved onto the line.
fn meeting(before: &Line, after: &Line, marked: DVec2) -> DVec2 {
    let cross = before.along.perp_dot(after.along);
    if cross.abs() < 0.1 {
        return after.point + after.along * (marked - after.point).dot(after.along);
    }
    let t = (after.point - before.point).perp_dot(after.along) / cross;
    before.point + before.along * t
}
