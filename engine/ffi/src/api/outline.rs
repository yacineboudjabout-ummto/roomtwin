//! Measuring room outlines.

use geometry::OutlineError;
use glam::DVec2;

/// A floor corner in metres. Y points up, so the floor plane is x and z.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct FloorPoint {
    pub x: f64,
    pub z: f64,
}

/// A value with the margin it may be wrong by, in the same unit.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineMeasured {
    pub value: f64,
    pub uncertainty: f64,
}

/// Floor area in square metres and wall lengths in metres.
#[derive(Debug, Clone, PartialEq)]
pub struct OutlineReport {
    pub area: EngineMeasured,
    pub walls: Vec<EngineMeasured>,
}

/// Why the outline could not be measured.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum OutlineProblem {
    TooFewCorners,
    NotFinite,
    NoArea,
    InvalidUncertainty,
}

/// Problem kind for the UI to translate, and an English detail for logs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OutlineFailure {
    pub problem: OutlineProblem,
    pub detail: String,
}

impl From<OutlineError> for OutlineFailure {
    fn from(error: OutlineError) -> Self {
        let problem = match error {
            OutlineError::TooFewCorners { .. } => OutlineProblem::TooFewCorners,
            OutlineError::NotFinite { .. } => OutlineProblem::NotFinite,
            OutlineError::NoArea => OutlineProblem::NoArea,
            OutlineError::InvalidUncertainty => OutlineProblem::InvalidUncertainty,
        };
        Self {
            problem,
            detail: error.to_string(),
        }
    }
}

impl From<geometry::Measured> for EngineMeasured {
    fn from(m: geometry::Measured) -> Self {
        Self {
            value: m.value,
            uncertainty: m.uncertainty,
        }
    }
}

/// Measures every wall and the floor. Fast enough to call on the UI thread.
#[flutter_rust_bridge::frb(sync)]
pub fn measure_outline(
    corners: Vec<FloorPoint>,
    corner_uncertainty_m: f64,
    scale_uncertainty: f64,
) -> Result<OutlineReport, OutlineFailure> {
    let corners: Vec<_> = corners.iter().map(|p| DVec2::new(p.x, p.z)).collect();
    let measured = geometry::measure_outline(
        &corners,
        geometry::OutlineUncertainty {
            corner_m: corner_uncertainty_m,
            scale: scale_uncertainty,
        },
    )?;
    Ok(OutlineReport {
        area: measured.area.into(),
        walls: measured.walls.into_iter().map(Into::into).collect(),
    })
}
