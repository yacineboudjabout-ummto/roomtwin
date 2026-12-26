//! Measuring room outlines.

use glam::DVec2;

use super::failure::EngineFailure;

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

impl From<geometry::Measured> for EngineMeasured {
    fn from(m: geometry::Measured) -> Self {
        Self {
            value: m.value,
            uncertainty: m.uncertainty,
        }
    }
}

pub(super) fn indices(from_dart: &[u32]) -> Vec<usize> {
    from_dart.iter().map(|i| *i as usize).collect()
}

/// Measures every wall and the floor. Fast enough to call on the UI thread.
#[flutter_rust_bridge::frb(sync)]
pub fn measure_outline(
    corners: Vec<FloorPoint>,
    corner_uncertainty_m: f64,
    scale_uncertainty: f64,
    typed_walls: Vec<u32>,
    guessed_walls: Vec<u32>,
) -> Result<OutlineReport, EngineFailure> {
    let corners: Vec<_> = corners.iter().map(|p| DVec2::new(p.x, p.z)).collect();
    let measured = geometry::measure_outline(
        &corners,
        geometry::OutlineUncertainty {
            corner_m: corner_uncertainty_m,
            scale: scale_uncertainty,
        },
    )?
    .with_guessed_walls(&indices(&guessed_walls))
    .with_typed_walls(&indices(&typed_walls));
    Ok(OutlineReport {
        area: measured.area.into(),
        walls: measured.walls.into_iter().map(Into::into).collect(),
    })
}
