/// Light on a clear day. For the look of the room, not a measurement.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Daylight {
    /// From the sun itself, on a surface that faces it.
    pub sun_lux: f64,
    /// Colour of the sunlight. Design assumption.
    pub sun_kelvin: f64,
    /// From the rest of the sky, on open ground.
    pub sky_lux: f64,
}

/// Outside the air, in lux.
const ABOVE_THE_AIR: f64 = 127_500.0;

/// How strongly clear air dims the sun.
const EXTINCTION: f64 = 0.21;

/// Sky light when the sun is on the horizon, in lux.
const HORIZON_LUX: f64 = 800.0;

/// Without it, the sky would brighten at once when the sun touches the horizon.
const SOFT: f64 = 0.002;

/// How fast twilight fades, per radian: to about 3 lux at 6 degrees below the
/// horizon, where civil twilight ends.
const TWILIGHT: f64 = 52.0;

/// Clear-sky light for a height of the sun in radians. The formulas are those
/// of the Illuminating Engineering Society for a clear sky.
pub fn daylight(elevation: f64) -> Daylight {
    let sin = elevation.sin();
    // The sun is half a degree wide, so it appears and vanishes gradually.
    let risen = ((elevation.to_degrees() + 0.3) / 0.6).clamp(0.0, 1.0);
    let sun_lux = ABOVE_THE_AIR * (-EXTINCTION / sin.max(0.01)).exp() * risen;
    let sky_lux = if elevation > 0.0 {
        HORIZON_LUX + 15_500.0 * ((sin + SOFT).sqrt() - SOFT.sqrt())
    } else {
        HORIZON_LUX * (TWILIGHT * elevation).exp()
    };
    let height = elevation.to_degrees().max(0.0);
    Daylight {
        sun_lux,
        sun_kelvin: 5_600.0 - 3_300.0 * (-height / 10.0).exp(),
        sky_lux,
    }
}
