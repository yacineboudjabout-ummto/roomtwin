use furniture::Item;

use crate::{
    Brief, Measures, Scores, config,
    score::ramp,
    shapes::{blocks, floor_point},
};

/// Something about a layout that can be told in one sentence.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Aspect {
    /// Minutes a day.
    Glare,
    /// Degrees between screen and window.
    WindowAngle,
    /// Metres behind the desk.
    ChairSpace,
    /// Metres from eye to screen.
    ScreenDistance,
    /// Metres at the narrowest place.
    Walkway,
    /// Share of the floor.
    OpenFloor,
    /// Share, only for comparing.
    Daylight,
    /// Points.
    Airflow,
    /// Share of the way from the door to the wall.
    View,
}

/// One difference between two arrangements.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Change {
    /// What changed.
    pub aspect: Aspect,
    /// The value in the first one.
    pub before: f64,
    /// The value in the second one.
    pub after: f64,
    /// Points this adds to its score. Negative when it is worse.
    pub points: f64,
}

/// Points for a value.
type Worth<'a> = &'a dyn Fn(f64) -> f64;

/// What an arrangement does better and worse than another one, the most important
/// first.
pub fn explain(before: (&Scores, &Measures), after: (&Scores, &Measures)) -> Vec<Change> {
    use Aspect as A;
    let airflow = [before.0.airflow, after.0.airflow];
    let (b, a) = (before.1, after.1);
    // With no glare to judge, daylight is the whole light score.
    let light = if a.glare_minutes.is_some() {
        50.0
    } else {
        100.0
    };
    let screen = |d: f64| {
        let off = (config::SCREEN_NEAR_M - d).max(d - config::SCREEN_FAR_M);
        (30.0 - off.max(0.0) * config::SCREEN_LOSS_PER_M * 0.3).max(0.0)
    };
    let walk = |w: f64| ramp(w, config::WALKWAY_LEAST_M, config::WALKWAY_GOOD_M) * 50.0;
    let chair = |s: f64| ramp(s, config::CHAIR_LEAST_M, config::CHAIR_GOOD_M) * 40.0;
    let all: [(Aspect, Option<f64>, Option<f64>, Worth<'_>); 9] = [
        (A::Glare, b.glare_minutes, a.glare_minutes, &|m| {
            -50.0 * (m / config::GLARE_WORST_MIN).min(1.0)
        }),
        (A::WindowAngle, b.window_angle, a.window_angle, &|d| d / 3.0),
        (A::ChairSpace, b.chair_space_m, a.chair_space_m, &chair),
        (
            A::ScreenDistance,
            b.screen_distance_m,
            a.screen_distance_m,
            &screen,
        ),
        (A::Walkway, b.walkway_m, a.walkway_m, &walk),
        (A::OpenFloor, Some(b.open_floor), Some(a.open_floor), &|o| {
            (o / config::OPEN_GOOD).min(1.0) * 50.0
        }),
        (A::Daylight, b.daylight, a.daylight, &|d| d * light),
        (A::Airflow, airflow[0], airflow[1], &|s| s * 0.5),
        (A::View, b.view, a.view, &|v| v * 20.0),
    ];
    let mut found: Vec<_> = all
        .into_iter()
        .filter_map(|(aspect, before, after, worth)| {
            let (before, after) = (before?, after?);
            let points = worth(after) - worth(before);
            (points.abs() >= config::WORTH_TELLING).then_some(Change {
                aspect,
                before,
                after,
                points,
            })
        })
        .collect();
    found.sort_by(|a, b| b.points.abs().total_cmp(&a.points.abs()));
    found
}

/// Where something stands, in words.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Spot {
    /// Within reach of a window.
    Window,
    /// Close to two walls.
    Corner,
    /// Along a wall.
    Wall,
    /// Away from all walls.
    Middle,
}

/// Names the place of an item.
pub fn spot(brief: &Brief, item: &Item) -> Spot {
    if is_at_window(brief, item) {
        return Spot::Window;
    }
    match walls_touched(brief, item) {
        0 => Spot::Middle,
        1 => Spot::Wall,
        _ => Spot::Corner,
    }
}

/// Whether it is within reach of a window.
pub(crate) fn is_at_window(brief: &Brief, item: &Item) -> bool {
    const WINDOW: f64 = 0.8;
    let room = &brief.room;
    let own = blocks(item);
    brief
        .windows
        .iter()
        .filter_map(|&w| room.openings.get(w))
        .any(|o| {
            let (start, end) = room.wall(o.wall);
            let along = (end - start).normalize_or_zero();
            (0..=10).any(|i| {
                let p = start + along * (o.offset + o.width * f64::from(i) / 10.0);
                own.iter().any(|b| b.distance(p) < WINDOW)
            })
        })
}

/// How many walls it stands against.
pub(crate) fn walls_touched(brief: &Brief, item: &Item) -> usize {
    const WALL: f64 = 0.15;
    let room = &brief.room;
    let own = blocks(item);
    (0..room.corners.len())
        .filter(|&w| {
            let (start, end) = room.wall(w);
            let along = (end - start).normalize_or_zero();
            let middle = (floor_point(item) - start).dot(along);
            let is_beside = (0.0..start.distance(end)).contains(&middle);
            let inwards = room.wall_inwards(w);
            let gaps = own.iter().flat_map(|b| b.corners());
            is_beside
                && gaps
                    .map(|c| (c - start).dot(inwards))
                    .any(|d| d.abs() < WALL)
        })
        .count()
}
