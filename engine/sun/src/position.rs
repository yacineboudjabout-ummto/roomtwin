use std::fmt;

use glam::DVec3;
use solar_positioning::{Location, RefractionCorrection, SolarPositions, time::JulianDate};

/// 1 January 1970, 0:00 UTC, as a Julian date.
const UNIX_EPOCH: f64 = 2_440_587.5;

/// How far the slowing earth lags behind atomic clocks, in seconds. It changes
/// by about a second in ten years, which moves the sun by 0.004 degrees.
const CLOCK_DIFFERENCE: f64 = 69.2;

/// A place on earth, in degrees. North and east are positive.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Place {
    /// From -90 to 90.
    pub latitude: f64,
    /// From -180 to 180.
    pub longitude: f64,
}

/// Where the middle of the sun appears in the sky, in radians.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SunPosition {
    /// Compass direction, clockwise from true north.
    pub azimuth: f64,
    /// Above the horizon. Negative at night.
    pub elevation: f64,
}

/// The place or time does not exist.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct NoSun;

impl fmt::Display for NoSun {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "this place or time does not exist")
    }
}

impl std::error::Error for NoSun {}

/// The position by NREL's algorithm, with the bending of light in normal air at
/// sea level. `unix_seconds` count from 1970 in UTC.
pub fn sun_position(unix_seconds: f64, place: Place) -> Result<SunPosition, NoSun> {
    let time = JulianDate::new(unix_seconds / 86_400.0 + UNIX_EPOCH, CLOCK_DIFFERENCE);
    let location = Location {
        latitude: place.latitude,
        longitude: place.longitude,
    };
    let found = SolarPositions::new()
        .at_from_julian(
            time.map_err(|_| NoSun)?,
            location,
            0.0,
            Some(RefractionCorrection::standard()),
        )
        .map_err(|_| NoSun)?;
    Ok(SunPosition {
        azimuth: found.azimuth().to_radians(),
        elevation: found.elevation_angle().to_radians(),
    })
}

/// The direction towards the sun in the axes of a room. `heading` is the compass
/// direction of the room's negative z axis, the top of its plan.
pub fn towards(sun: SunPosition, heading: f64) -> DVec3 {
    let (sin, cos) = (sun.azimuth - heading).sin_cos();
    let (up, flat) = sun.elevation.sin_cos();
    DVec3::new(sin * flat, up, -cos * flat)
}
