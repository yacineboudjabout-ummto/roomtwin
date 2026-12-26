//! Sun, daylight and glare. Fast enough for the UI thread.

use sun::{Day, GlareKind, NoSun, Place};

use super::{
    failure::{EngineFailure, EngineProblem},
    furniture::{EngineItem, EngineVector, to_items},
    outline::indices,
    room::EngineRoom,
};

/// A place on earth, in degrees. North and east are positive.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EnginePlace {
    pub latitude: f64,
    pub longitude: f64,
}

/// The sun and sky at one moment on a clear day.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineSky {
    /// Compass direction of the sun in radians, clockwise from north.
    pub azimuth: f64,
    /// Height above the horizon in radians. Negative at night.
    pub elevation: f64,
    /// From the room towards the sun, in the axes of the room.
    pub towards: EngineVector,
    pub sun_lux: f64,
    pub sun_kelvin: f64,
    pub sky_lux: f64,
}

/// What disturbs a screen.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineGlareKind {
    DirectSun,
    Reflection,
}

/// Minutes since midnight at which a screen is hard to read.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct EngineGlare {
    pub item: u32,
    pub kind: EngineGlareKind,
    pub from: u32,
    pub to: u32,
}

impl From<NoSun> for EngineFailure {
    fn from(error: NoSun) -> Self {
        Self {
            problem: EngineProblem::NoSuchPlace,
            detail: error.to_string(),
        }
    }
}

impl From<EnginePlace> for Place {
    fn from(p: EnginePlace) -> Self {
        Self {
            latitude: p.latitude,
            longitude: p.longitude,
        }
    }
}

/// `heading` is the compass direction of the top of the plan, in radians.
#[flutter_rust_bridge::frb(sync)]
pub fn sky_at(
    unix_seconds: f64,
    place: EnginePlace,
    heading: f64,
) -> Result<EngineSky, EngineFailure> {
    let at = sun::sun_position(unix_seconds, place.into())?;
    let light = sun::daylight(at.elevation);
    let towards = sun::towards(at, heading);
    Ok(EngineSky {
        azimuth: at.azimuth,
        elevation: at.elevation,
        towards: EngineVector {
            x: towards.x,
            y: towards.y,
            z: towards.z,
        },
        sun_lux: light.sun_lux,
        sun_kelvin: light.sun_kelvin,
        sky_lux: light.sky_lux,
    })
}

/// Every time on one day at which light disturbs a screen. `windows` are
/// positions in the openings of the room. `day_starts` is midnight there, in
/// seconds since 1970 UTC.
#[flutter_rust_bridge::frb(sync)]
pub fn glare_on_day(
    room: EngineRoom,
    windows: Vec<u32>,
    items: Vec<EngineItem>,
    heading: f64,
    place: EnginePlace,
    day_starts: f64,
    day_minutes: u32,
) -> Result<Vec<EngineGlare>, EngineFailure> {
    let day = Day {
        starts: day_starts,
        // The longest day, when clocks go back, has 25 hours.
        minutes: day_minutes.min(1500),
    };
    let found = sun::glare(
        &room.into(),
        &indices(&windows),
        &to_items(items)?,
        heading,
        place.into(),
        day,
    )?;
    Ok(found
        .into_iter()
        .map(|g| EngineGlare {
            item: g.item as u32,
            kind: match g.kind {
                GlareKind::DirectSun => EngineGlareKind::DirectSun,
                GlareKind::Reflection => EngineGlareKind::Reflection,
            },
            from: g.from,
            to: g.to,
        })
        .collect())
}
