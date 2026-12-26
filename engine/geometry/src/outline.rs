use std::fmt;

use glam::DVec2;

/// Outlines smaller than this enclose nothing useful. One square millimetre.
const MIN_AREA_M2: f64 = 1e-6;

/// Direction in which corners are listed. See the crate docs for the convention.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Winding {
    /// Positive signed area. The order used by every stored room.
    CounterClockwise,
    /// Negative signed area.
    Clockwise,
}

/// Why an outline cannot be used.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum OutlineError {
    /// A room needs at least three corners.
    TooFewCorners {
        /// How many were given.
        found: usize,
    },
    /// A coordinate is NaN or infinite.
    NotFinite {
        /// Position of the bad corner.
        index: usize,
    },
    /// The corners lie on one line or cancel out.
    NoArea,
    /// An uncertainty is negative, NaN or infinite.
    InvalidUncertainty,
}

impl fmt::Display for OutlineError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::TooFewCorners { found } => {
                write!(f, "a room needs at least 3 corners, got {found}")
            }
            Self::NotFinite { index } => write!(f, "corner {index} is not a finite position"),
            Self::NoArea => write!(f, "the corners do not enclose any area"),
            Self::InvalidUncertainty => write!(f, "uncertainty must be zero or more"),
        }
    }
}

impl std::error::Error for OutlineError {}

/// Where the error in an outline comes from. Calibration reduces only `scale`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct OutlineUncertainty {
    /// Error of each corner along any direction, in metres. Independent per corner.
    pub corner_m: f64,
    /// Relative error shared by the whole outline. 0.03 means 3%.
    pub scale: f64,
}

/// A value with the margin it may be wrong by, in the same unit.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Measured {
    /// Best estimate.
    pub value: f64,
    /// Plus or minus this much.
    pub uncertainty: f64,
}

/// Sizes derived from an outline.
#[derive(Debug, Clone, PartialEq)]
pub struct OutlineMeasurements {
    /// Floor area in square metres.
    pub area: Measured,
    /// Wall lengths in metres. Wall `i` runs from corner `i` to the next one.
    pub walls: Vec<Measured>,
}

/// How far a length read from a tape measure may be off, in metres. Design
/// assumption.
pub const TYPED_M: f64 = 0.005;

/// How far a wall that was not seen may be from where it was drawn, in metres.
/// Design assumption.
pub const GUESSED_M: f64 = 0.15;

impl OutlineMeasurements {
    /// Adds the doubt about walls whose place was guessed. It makes the walls
    /// that end at them longer or shorter.
    #[must_use]
    pub fn with_guessed_walls(mut self, guessed_walls: &[usize]) -> Self {
        let count = self.walls.len();
        for &wall in guessed_walls.iter().filter(|w| **w < count) {
            for neighbour in [(wall + count - 1) % count, (wall + 1) % count] {
                let measured = &mut self.walls[neighbour];
                measured.uncertainty = measured.uncertainty.hypot(GUESSED_M);
            }
            let swept = self.walls[wall].value * GUESSED_M;
            self.area.uncertainty = self.area.uncertainty.hypot(swept);
        }
        self
    }

    /// Makes the walls whose length was read from a tape as exact as the tape.
    /// The area keeps its error, because it depends on every corner.
    #[must_use]
    pub fn with_typed_walls(mut self, typed_walls: &[usize]) -> Self {
        for &wall in typed_walls {
            if let Some(wall) = self.walls.get_mut(wall) {
                wall.uncertainty = wall.uncertainty.min(TYPED_M);
            }
        }
        self
    }
}

/// Area in square metres. Positive when the corners run counter-clockwise.
pub fn signed_area(corners: &[DVec2]) -> Result<f64, OutlineError> {
    if corners.len() < 3 {
        return Err(OutlineError::TooFewCorners {
            found: corners.len(),
        });
    }
    if let Some(index) = corners.iter().position(|c| !c.is_finite()) {
        return Err(OutlineError::NotFinite { index });
    }
    // Measuring from the first corner keeps precision for rooms far from the origin.
    let origin = corners[0];
    let doubled: f64 = corners
        .windows(2)
        .map(|edge| (edge[0] - origin).perp_dot(edge[1] - origin))
        .sum();
    Ok(doubled / 2.0)
}

/// Floor area in square metres, whatever the winding.
pub fn floor_area(corners: &[DVec2]) -> Result<f64, OutlineError> {
    signed_area(corners).map(f64::abs)
}

/// Which way the corners run.
pub fn winding(corners: &[DVec2]) -> Result<Winding, OutlineError> {
    let area = signed_area(corners)?;
    if area.abs() < MIN_AREA_M2 {
        Err(OutlineError::NoArea)
    } else if area > 0.0 {
        Ok(Winding::CounterClockwise)
    } else {
        Ok(Winding::Clockwise)
    }
}

/// Wall lengths and floor area, each with the uncertainty that follows from the
/// corners. Independent errors add as the root of the sum of squares.
pub fn measure_outline(
    corners: &[DVec2],
    uncertainty: OutlineUncertainty,
) -> Result<OutlineMeasurements, OutlineError> {
    let OutlineUncertainty { corner_m, scale } = uncertainty;
    if ![corner_m, scale].iter().all(|u| u.is_finite() && *u >= 0.0) {
        return Err(OutlineError::InvalidUncertainty);
    }
    winding(corners)?;
    let area = floor_area(corners)?;

    let count = corners.len();
    let walls = (0..count)
        .map(|i| {
            let length = corners[i].distance(corners[(i + 1) % count]);
            Measured {
                value: length,
                uncertainty: (length * scale).hypot(corner_m * std::f64::consts::SQRT_2),
            }
        })
        .collect();

    // Moving one corner changes the area by at most half the distance between
    // its two neighbours, times the move.
    let from_corners: f64 = (0..count)
        .map(|i| {
            let before = corners[(i + count - 1) % count];
            let after = corners[(i + 1) % count];
            (corner_m * before.distance(after) / 2.0).powi(2)
        })
        .sum();
    Ok(OutlineMeasurements {
        area: Measured {
            value: area,
            uncertainty: (2.0 * area * scale).hypot(from_corners.sqrt()),
        },
        walls,
    })
}
