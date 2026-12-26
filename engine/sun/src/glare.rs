use furniture::{Item, is_shaded, screen_of};
use geometry::RoomShape;
use glam::{DVec2, DVec3};

use crate::position::{NoSun, Place, sun_position, towards};

/// The day is checked every this many minutes.
const STEP_MIN: u32 = 5;

/// Sun that only grazes the glass does not disturb, as a sine: 3 degrees.
const GRAZING: f64 = 0.05;

/// A window reflects while the sun is up, in radians: 1 degree and more.
const BRIGHT_SKY: f64 = 0.017;

/// Which parts of the screen are checked, from -1 to 1 across and up.
const SPOTS: [(f64, f64); 9] = [
    (0.0, 0.0),
    (-0.8, 0.0),
    (0.8, 0.0),
    (0.0, -0.8),
    (0.0, 0.8),
    (-0.8, -0.8),
    (0.8, -0.8),
    (-0.8, 0.8),
    (0.8, 0.8),
];

/// One day at one place.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Day {
    /// Midnight there, in seconds since 1970 UTC.
    pub starts: f64,
    /// Usually 1440. Days on which clocks change are shorter or longer.
    pub minutes: u32,
}

/// What disturbs.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum GlareKind {
    /// Sunlight falls on the screen.
    DirectSun,
    /// A bright window behind the viewer is mirrored in the screen.
    Reflection,
}

/// A time at which a screen is hard to read.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Glare {
    /// The item with the screen.
    pub item: usize,
    /// What disturbs.
    pub kind: GlareKind,
    /// Minutes since midnight.
    pub from: u32,
    /// Minutes since midnight.
    pub to: u32,
}

/// Is there a window where a line from inside meets the walls? `windows` are
/// positions in the list of openings; all others are closed.
pub fn sun_enters(room: &RoomShape, windows: &[usize], from: DVec3, along: DVec3) -> bool {
    let (start, flat) = (DVec2::new(from.x, from.z), DVec2::new(along.x, along.z));
    let mut nearest: Option<(f64, usize, f64)> = None;
    for wall in 0..room.corners.len() {
        let (a, b) = room.wall(wall);
        let cross = flat.perp_dot(b - a);
        if cross.abs() < 1e-12 {
            continue;
        }
        let t = (a - start).perp_dot(b - a) / cross;
        let place = (a - start).perp_dot(flat) / cross * a.distance(b);
        let is_hit = t > 1e-9 && place >= 0.0 && place <= a.distance(b);
        if is_hit && nearest.is_none_or(|(best, ..)| t < best) {
            nearest = Some((t, wall, place));
        }
    }
    let Some((t, wall, place)) = nearest else {
        return false;
    };
    let height = from.y + along.y * t;
    height < room.ceiling_height
        && windows
            .iter()
            .filter_map(|&i| room.openings.get(i))
            .any(|o| {
                o.wall == wall
                    && (o.offset..=o.offset + o.width).contains(&place)
                    && (o.sill..=o.sill + o.height).contains(&height)
            })
}

/// All times on one day at which light disturbs a screen, for every item that
/// has one. `heading` is the compass direction of the top of the plan.
pub fn glare(
    room: &RoomShape,
    windows: &[usize],
    items: &[Item],
    heading: f64,
    place: Place,
    day: Day,
) -> Result<Vec<Glare>, NoSun> {
    let mut sun = Vec::new();
    for minute in (0..=day.minutes).step_by(STEP_MIN as usize) {
        let at = sun_position(day.starts + f64::from(minute) * 60.0, place)?;
        sun.push((minute, at.elevation, towards(at, heading)));
    }
    let mut found = Vec::new();
    for (index, item) in items.iter().enumerate() {
        let Some(screen) = screen_of(item) else {
            continue;
        };
        let spots = SPOTS.map(|(u, v)| {
            // Just in front of the glass, so the screen does not shade itself.
            screen.middle + screen.across * u + screen.up * v + screen.facing * 0.005
        });
        let is_open = |from: DVec3, along: DVec3| {
            sun_enters(room, windows, from, along) && !is_shaded(items, from, along)
        };
        let is_sunlit = |along: DVec3| {
            along.dot(screen.facing) > GRAZING && spots.iter().any(|&spot| is_open(spot, along))
        };
        // Eyes are straight in front, further away from larger screens.
        let distance = (screen.across.length() * 2.4).clamp(0.5, 2.5);
        let eye = screen.middle + screen.facing * distance;
        let mirrors_window = spots.iter().any(|&spot| {
            let look = (spot - eye).normalize_or_zero();
            let mirrored = look - screen.facing * 2.0 * look.dot(screen.facing);
            is_open(spot, mirrored)
        });
        let sunlit = sun
            .iter()
            .map(|(m, up, along)| (*m, *up > 0.0 && is_sunlit(*along)));
        for (from, to) in periods(sunlit) {
            found.push(Glare {
                item: index,
                kind: GlareKind::DirectSun,
                from,
                to,
            });
        }
        let bright = sun
            .iter()
            .map(|(m, up, _)| (*m, mirrors_window && *up > BRIGHT_SKY));
        for (from, to) in periods(bright) {
            found.push(Glare {
                item: index,
                kind: GlareKind::Reflection,
                from,
                to,
            });
        }
    }
    Ok(found)
}

/// Joins moments that follow each other. A single moment lasts one step.
fn periods(moments: impl Iterator<Item = (u32, bool)>) -> Vec<(u32, u32)> {
    let mut found: Vec<(u32, u32)> = Vec::new();
    for (minute, is_on) in moments {
        if !is_on {
            continue;
        }
        match found.last_mut() {
            Some(last) if last.1 == minute => last.1 = minute + STEP_MIN,
            _ => found.push((minute, minute + STEP_MIN)),
        }
    }
    found
}
