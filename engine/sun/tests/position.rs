//! The sun must be where published tables say.
#![allow(clippy::unwrap_used)]

use std::f64::consts::FRAC_PI_2;

use glam::DVec3;
use proptest::prelude::*;
use sun::{Place, daylight, sun_position, towards};

/// Seconds since 1970 for times such as 2010-06-15T06:30:00Z.
fn unix(text: &str) -> f64 {
    let n = |range: std::ops::Range<usize>| text[range].parse::<i64>().unwrap();
    let (y, m, d) = (n(0..4), n(5..7), n(8..10));
    // Days since 1970, by Howard Hinnant's method.
    let y = if m <= 2 { y - 1 } else { y };
    let era = y.div_euclid(400);
    let yoe = y - era * 400;
    let doy = (153 * ((m + 9) % 12) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    let days = era * 146_097 + doe - 719_468;
    (days * 86_400 + n(11..13) * 3600 + n(14..16) * 60 + n(17..19)) as f64
}

fn rows(text: &str) -> Vec<Vec<&str>> {
    text.lines()
        .filter(|l| !l.starts_with('#'))
        .map(|l| l.split(',').collect())
        .collect()
}

#[test]
fn the_example_of_the_nrel_report() {
    // Table A5.1: 17 October 2003, 12:30:30 in Golden, Colorado (UTC-7).
    let place = Place {
        latitude: 39.742476,
        longitude: -105.1786,
    };
    let sun = sun_position(unix("2003-10-17T19:30:30Z"), place).unwrap();
    assert!((sun.azimuth.to_degrees() - 194.34024).abs() < 0.001);
    // The report has thin mountain air, which bends light a little less.
    assert!((90.0 - sun.elevation.to_degrees() - 50.11162).abs() < 0.01);
}

#[test]
fn positions_match_the_reference_implementation() {
    let rows = rows(include_str!("data/nrel.csv"));
    assert!(rows.len() >= 30);
    for row in rows {
        let n = |i: usize| row[i].parse::<f64>().unwrap();
        let place = Place {
            latitude: n(1),
            longitude: n(2),
        };
        let sun = sun_position(unix(row[0]), place).unwrap();
        // Compared as a direction: straight overhead, the azimuth says little.
        // They assume slightly thinner air, which matters near the horizon.
        let ours = towards(sun, 0.0);
        let (azimuth, elevation) = (n(3).to_radians(), (90.0 - n(4)).to_radians());
        let theirs = towards(sun::SunPosition { azimuth, elevation }, 0.0);
        let apart = ours.angle_between(theirs).to_degrees();
        assert!(apart < 0.03, "{row:?} is off by {apart} degrees");
    }
}

#[test]
fn it_rises_and_sets_when_the_naval_observatory_says() {
    for row in rows(include_str!("data/usno.csv")) {
        let place = Place {
            latitude: row[1].parse().unwrap(),
            longitude: row[2].parse().unwrap(),
        };
        for time in [row[3], row[4]] {
            let at = unix(&format!("{}T{time}:00Z", &row[0][..10]));
            let height = |t: f64| sun_position(t, place).unwrap().elevation.to_degrees();
            // The upper edge touches the horizon: the middle is 16' below it.
            let before = height(at - 120.0) + 0.267;
            let after = height(at + 120.0) + 0.267;
            assert!(
                before * after <= 0.0 || before.abs().min(after.abs()) < 0.15,
                "{row:?} {time}: {before} to {after}"
            );
        }
    }
}

#[test]
fn directions_follow_the_heading_of_the_room() {
    let sun = |azimuth: f64, elevation: f64| sun::SunPosition {
        azimuth: azimuth.to_radians(),
        elevation: elevation.to_radians(),
    };
    let close = |a: DVec3, b: DVec3| assert!(a.distance(b) < 1e-9, "{a} is not {b}");
    // The top of the plan, negative z, faces north.
    close(towards(sun(0.0, 0.0), 0.0), DVec3::NEG_Z);
    close(towards(sun(90.0, 0.0), 0.0), DVec3::X);
    close(towards(sun(180.0, 0.0), 0.0), DVec3::Z);
    close(towards(sun(10.0, 90.0), 0.0), DVec3::Y);
    // The top of the plan faces east, so the morning sun is straight ahead.
    close(towards(sun(90.0, 0.0), FRAC_PI_2), DVec3::NEG_Z);
    close(towards(sun(180.0, 0.0), FRAC_PI_2), DVec3::X);
}

#[test]
fn impossible_places_are_refused() {
    for (latitude, longitude) in [(91.0, 0.0), (0.0, 181.0), (f64::NAN, 0.0)] {
        assert!(
            sun_position(
                0.0,
                Place {
                    latitude,
                    longitude
                }
            )
            .is_err()
        );
    }
    let place = Place {
        latitude: 0.0,
        longitude: 0.0,
    };
    assert!(sun_position(f64::INFINITY, place).is_err());
}

#[test]
fn daylight_fades_from_noon_to_night() {
    let at = |degrees: f64| daylight(degrees.to_radians());
    let noon = at(60.0);
    assert!(noon.sun_lux > 90_000.0 && noon.sun_lux < 110_000.0);
    assert!(noon.sky_lux > 10_000.0 && noon.sky_lux < 20_000.0);
    assert!(at(3.0).sun_kelvin < at(30.0).sun_kelvin);
    assert_eq!(at(-1.0).sun_lux, 0.0);
    // Civil twilight ends at about 3 lux.
    assert!((1.0..10.0).contains(&at(-6.0).sky_lux));
    assert!(at(-20.0).sky_lux < 0.01);
}

proptest! {
    #[test]
    fn daylight_never_jumps(degrees in -20.0f64..89.95) {
        // Never beyond straight overhead, where the sun would sink again.
        let (a, b) = (daylight(degrees.to_radians()), daylight((degrees + 0.05).to_radians()));
        prop_assert!(b.sky_lux >= a.sky_lux && b.sun_lux >= a.sun_lux);
        prop_assert!(b.sky_lux < a.sky_lux * 1.1 + 200.0);
        prop_assert!(b.sun_lux - a.sun_lux < 1_500.0);
    }

    #[test]
    fn directions_have_length_one(azimuth in 0.0f64..6.3, elevation in -1.5f64..1.5, heading in 0.0f64..6.3) {
        let d = towards(sun::SunPosition { azimuth, elevation }, heading);
        prop_assert!((d.length() - 1.0).abs() < 1e-9);
        prop_assert!((d.y - elevation.sin()).abs() < 1e-12);
    }
}
