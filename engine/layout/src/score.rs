use std::f64::consts::PI;

use furniture::{Accuracy, Axis, Item, ItemKind, Mount, Obstacle, Verdict, check_fit, screen_of};
use geometry::RoomShape;
use glam::DVec2;
use sun::{Day, NoSun, Place, SunCourse, glare_along};

use crate::{
    Brief, Focus, Rule, Weights, config,
    grid::{Field, Grid},
    shapes::{Block, axes, blocks, floor_point, is_desk, is_out_of_the_way, is_table, needs_way},
    units::{good_range, groups, screen_distance, seat},
};

/// The numbers a layout is judged by, as they were measured.
const EXACT: Accuracy<'static> = Accuracy {
    corner_m: 0.0,
    scale: 0.0,
    ceiling_m: 0.0,
    item_m: 0.0,
    typed_walls: &[],
    guessed_walls: &[],
};

/// The sun is checked every this many minutes.
const SUN_STEP_MIN: u32 = 15;

/// The sun on four days that stand for a whole year.
#[derive(Debug, Clone, PartialEq)]
pub struct SunPath {
    days: Vec<SunCourse>,
}

impl SunPath {
    /// `heading` is the compass direction of the top of the plan.
    pub fn new(place: Place, heading: f64, year: i32) -> Result<Self, NoSun> {
        // 21 March, June, September and December.
        let days = [79.0, 171.0, 263.0, 354.0].map(|day| {
            let since_1970 = f64::from(year - 1970) * 365.2425 + day;
            let day = Day {
                // Midnight by the sun, so that no day is cut in two.
                starts: since_1970.floor() * 86_400.0 - place.longitude * 240.0,
                minutes: 1440,
            };
            SunCourse::new(heading, place, day, SUN_STEP_MIN)
        });
        Ok(Self {
            days: days.into_iter().collect::<Result<_, _>>()?,
        })
    }

    /// Minutes a day with glare on any screen, averaged over the year.
    fn glare_minutes(&self, room: &RoomShape, windows: &[usize], items: &[Item]) -> f64 {
        let total: u32 = self
            .days
            .iter()
            .map(|day| {
                let mut times: Vec<_> = glare_along(room, windows, items, day)
                    .into_iter()
                    .map(|g| (g.from, g.to))
                    .collect();
                times.sort_unstable();
                // Sun and reflection at the same time count once.
                let mut until = 0;
                let mut sum = 0;
                for (from, to) in times {
                    sum += to.saturating_sub(from.max(until));
                    until = until.max(to);
                }
                sum
            })
            .sum();
        f64::from(total) / self.days.len() as f64
    }
}

/// Points from 0 to 100. Missing where a room has nothing to judge.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Scores {
    /// Chair space, screen distance and light from the side.
    pub ergonomics: Option<f64>,
    /// Width of the ways and free floor.
    pub movement: f64,
    /// Daylight at the desk and little glare.
    pub light: Option<f64>,
    /// An estimate of how freely air passes between openings.
    pub airflow: Option<f64>,
    /// Backs against walls, balance, grouping and the view from the door.
    pub appearance: f64,
}

impl Scores {
    /// Those that apply.
    pub fn all(&self) -> impl Iterator<Item = f64> {
        [
            self.ergonomics,
            Some(self.movement),
            self.light,
            self.airflow,
            Some(self.appearance),
        ]
        .into_iter()
        .flatten()
    }

    /// One number for what matters most here, and to the user.
    pub fn total(&self, focus: Focus, wished: &Weights) -> f64 {
        let weights = weights(focus);
        let scores = [
            self.ergonomics,
            Some(self.movement),
            self.light,
            self.airflow,
            Some(self.appearance),
        ];
        let weights = weights.into_iter().zip(wished.all()).map(|(a, b)| a * b);
        mean(scores.into_iter().zip(weights))
    }
}

/// Ergonomics, movement, light, airflow and appearance. Design assumption.
fn weights(focus: Focus) -> [f64; 5] {
    match focus {
        Focus::Balanced => [1.0, 1.0, 1.0, 0.5, 1.0],
        Focus::Work => [3.0, 0.7, 2.0, 0.3, 0.5],
        Focus::Open => [0.6, 3.0, 0.6, 0.8, 0.6],
        Focus::Calm => [0.6, 0.7, 0.6, 0.3, 3.0],
    }
}

/// What the scores are based on. Missing where there is nothing to measure.
#[derive(Debug, Clone, Copy, PartialEq, Default)]
pub struct Measures {
    /// The narrowest place on the way from the door to the main items. It is at
    /// least this wide.
    pub walkway_m: Option<f64>,
    /// Share of the floor with nothing near it.
    pub open_floor: f64,
    /// Free space behind the front edge of the desk.
    pub chair_space_m: Option<f64>,
    /// Eye to screen.
    pub screen_distance_m: Option<f64>,
    /// Between the screen and the brightest window. 90 means light from the side.
    pub window_angle: Option<f64>,
    /// How much daylight reaches the desk, from 0 to 1. Only for comparing.
    pub daylight: Option<f64>,
    /// A day, averaged over a year.
    pub glare_minutes: Option<f64>,
    /// How far one sees from the door, as a share of the way to the wall.
    pub view: Option<f64>,
}

/// A judged arrangement.
#[derive(Debug, Clone, PartialEq)]
pub struct Judged {
    /// From 0 to 100.
    pub scores: Scores,
    /// What they are based on.
    pub measures: Measures,
    /// Items that break a rule, and which.
    pub broken: Vec<(usize, Rule)>,
}

/// Judges furniture where it stands. The rules are checked by the fit engine.
pub fn judge(brief: &Brief, items: &[Item]) -> Judged {
    let scene = Scene::new(brief);
    let groups = groups(items);
    let standing: Vec<_> = groups
        .iter()
        .map(|group| {
            let solid = group.iter().filter(|&&i| !is_out_of_the_way(&items[i]));
            let bodies = solid.flat_map(|&item| {
                let blocks = blocks(&items[item]).into_iter();
                blocks.map(move |block| Body { item, block })
            });
            scene.stand(items, bodies.collect())
        })
        .collect();
    let found = scene.score(items, &standing.iter().collect::<Vec<_>>(), &groups, None);
    let mut broken: Vec<_> = (0..items.len())
        .flat_map(|i| broken_by(brief, items, i))
        .collect();
    broken.extend(found.unreached.iter().map(|&i| (i, Rule::NoWay)));
    Judged {
        scores: found.scores,
        measures: found.measures,
        broken,
    }
}

/// Rules an item breaks, according to the fit engine.
fn broken_by(brief: &Brief, items: &[Item], i: usize) -> Vec<(usize, Rule)> {
    let item = &items[i];
    let fit = check_fit(&brief.room, &brief.doors, items, i, EXACT);
    let mut found = Vec::new();
    let is_too_tall = item.position.y + item.size.height > brief.room.ceiling_height + 1e-6;
    if is_too_tall {
        found.push(Rule::TooTall);
    }
    match fit.overlap.map(|o| o.with) {
        Some(Obstacle::Wall(_)) => found.push(Rule::OutsideRoom),
        Some(_) => found.push(Rule::Overlap),
        None if fit.verdict == Verdict::TooBig && !is_too_tall => found.push(match fit.axis {
            Axis::Height => Rule::TooTall,
            _ => Rule::Overlap,
        }),
        None => {}
    }
    if fit.sticks_out.is_some() {
        found.push(Rule::Overlap);
    }
    if fit.blocks_door.is_some() {
        found.push(Rule::BlocksDoor);
    }
    // A screen on a desk may stand in front of a window. Furniture may not.
    if fit.covers_window.is_some() && item.kind.mount() != Mount::Surface {
        found.push(Rule::CoversWindow);
    }
    found.dedup();
    found.into_iter().map(|rule| (i, rule)).collect()
}

/// One box of one item.
#[derive(Debug, Clone, Copy)]
pub(crate) struct Body {
    pub(crate) item: usize,
    pub(crate) block: Block,
}

/// The things of one group where they stand, and how far everything else is
/// from them.
#[derive(Debug)]
pub(crate) struct Standing {
    pub(crate) bodies: Vec<Body>,
    field: Field,
    /// Only what stops air, if anything does.
    tall: Option<Field>,
}

impl Standing {
    pub(crate) fn stops_air(&self) -> bool {
        self.tall.is_some()
    }
}

/// A door, window or passage.
#[derive(Debug, Clone, Copy)]
struct Hole {
    /// On the wall.
    middle: DVec2,
    inwards: DVec2,
    is_way: bool,
}

/// How air passes between two openings when the room is empty.
#[derive(Debug, Clone)]
struct Draught {
    from: DVec2,
    to: DVec2,
    from_cells: Vec<usize>,
    to_cells: Vec<usize>,
    width: f64,
    length: f64,
}

/// What stays the same while furniture moves.
#[derive(Debug)]
pub(crate) struct Scene<'a> {
    brief: &'a Brief,
    grid: Grid,
    floor_cells: f64,
    centre: DVec2,
    ways_in: Vec<Hole>,
    /// Where people come in.
    starts: Vec<usize>,
    draughts: Vec<Draught>,
}

/// Scores, and what cannot be reached.
#[derive(Debug, Clone)]
pub(crate) struct Found {
    pub(crate) scores: Scores,
    pub(crate) measures: Measures,
    pub(crate) unreached: Vec<usize>,
}

impl<'a> Scene<'a> {
    pub(crate) fn new(brief: &'a Brief) -> Self {
        let room = &brief.room;
        let grid = Grid::new(room);
        let floor: Vec<_> = grid.floor().collect();
        let holes: Vec<_> = room
            .openings
            .iter()
            .map(|o| {
                let (start, end) = room.wall(o.wall);
                let along = (end - start).normalize_or_zero();
                Hole {
                    middle: start + along * (o.offset + o.width / 2.0),
                    inwards: room.wall_inwards(o.wall),
                    is_way: o.sill < 0.05,
                }
            })
            .collect();
        let empty = grid.clearance(&vec![f32::INFINITY; grid.len()]);
        let mut draughts = Vec::new();
        for (i, a) in holes.iter().enumerate() {
            for b in &holes[i + 1..] {
                let (from, to) = (air_point(a), air_point(b));
                let mut way = Draught {
                    from,
                    to,
                    from_cells: grid.near(from, 0.5),
                    to_cells: grid.near(to, 0.5),
                    width: 1.0,
                    length: 1.0,
                };
                way.width = way.width_in(&grid, &empty);
                if let Some(length) = grid.shortest(&empty, from, to)
                    && way.width > 0.0
                {
                    way.length = length.max(0.1);
                    draughts.push(way);
                }
            }
        }
        let sum: DVec2 = floor.iter().map(|&c| grid.middle(c)).sum();
        Self {
            brief,
            floor_cells: floor.len().max(1) as f64,
            centre: sum / floor.len().max(1) as f64,
            starts: holes
                .iter()
                .filter(|h| h.is_way)
                .flat_map(|h| grid.near(h.middle + h.inwards * 0.5, 0.2))
                .collect(),
            ways_in: holes.into_iter().filter(|h| h.is_way).collect(),
            draughts,
            grid,
        }
    }

    /// The middle of every square of the floor.
    pub(crate) fn floor(&self) -> impl Iterator<Item = DVec2> {
        self.grid.floor().map(|c| self.grid.middle(c))
    }

    pub(crate) fn floor_count(&self) -> usize {
        self.floor_cells as usize
    }

    /// Works out the distances to things where they stand.
    pub(crate) fn stand(&self, items: &[Item], bodies: Vec<Body>) -> Standing {
        let tall: Vec<_> = bodies
            .iter()
            .filter(|b| b.block.high > config::AIR_BLOCKER_M && stops_air(items[b.item].kind))
            .map(|b| &b.block)
            .collect();
        Standing {
            field: self.grid.field(bodies.iter().map(|b| &b.block)),
            tall: (!tall.is_empty()).then(|| self.grid.field(tall.into_iter())),
            bodies,
        }
    }

    /// `standing` and `groups` are in the same order. The airflow score is the
    /// slowest, so it can be passed in when nothing that stops air has moved.
    pub(crate) fn score(
        &self,
        items: &[Item],
        standing: &[&Standing],
        groups: &[Vec<usize>],
        known_airflow: Option<Option<f64>>,
    ) -> Found {
        let bodies: Vec<_> = standing.iter().flat_map(|s| &s.bodies).copied().collect();
        let bodies = bodies.as_slice();
        let field = self.grid.nearest(standing.iter().map(|s| &s.field));
        let clearance = self.grid.clearance(&field);
        let (walkway, unreached) = self.walkway(items, standing, groups, &clearance);
        let free = self
            .grid
            .floor()
            .filter(|&c| f64::from(field[c]) >= config::OPEN_FLOOR_M)
            .count();
        let mut measures = Measures {
            walkway_m: walkway,
            open_floor: free as f64 / self.floor_cells,
            view: self.view(bodies),
            ..Measures::default()
        };
        let ergonomics = self.desks(items, bodies, groups, &mut measures);
        let has_screen = items.iter().any(|i| screen_of(i).is_some());
        if let Some(sun) = &self.brief.sun
            && has_screen
            && !self.brief.windows.is_empty()
        {
            measures.glare_minutes =
                Some(sun.glare_minutes(&self.brief.room, &self.brief.windows, items));
        }
        let calm = measures
            .glare_minutes
            .map(|m| 1.0 - (m / config::GLARE_WORST_MIN).min(1.0));
        let light = measures
            .daylight
            .or(calm)
            .map(|_| mean([(measures.daylight, 1.0), (calm, 1.0)].into_iter()) * 100.0);
        let width = walkway.map(|w| ramp(w, config::WALKWAY_LEAST_M, config::WALKWAY_GOOD_M));
        let open = (measures.open_floor / config::OPEN_GOOD).min(1.0);
        Found {
            scores: Scores {
                ergonomics,
                movement: mean([(width, 1.0), (Some(open), 1.0)].into_iter()) * 100.0,
                light,
                airflow: known_airflow.unwrap_or_else(|| self.airflow(standing)),
                appearance: self.appearance(items, bodies, groups, measures.view),
            },
            measures,
            unreached,
        }
    }

    /// Width of the narrowest place on the ways to all main items, and items to
    /// which no way leads.
    fn walkway(
        &self,
        items: &[Item],
        standing: &[&Standing],
        groups: &[Vec<usize>],
        clearance: &[u8],
    ) -> (Option<f64>, Vec<usize>) {
        let grid = &self.grid;
        let best = if self.starts.is_empty() {
            // No door is drawn. Then all main items must be reachable from the
            // most open place.
            let open = (0..grid.len()).max_by_key(|&c| clearance[c]);
            grid.widest(clearance, open.as_slice())
        } else {
            grid.widest(clearance, &self.starts)
        };
        let mut narrowest: Option<f64> = None;
        let mut unreached = Vec::new();
        for (group, own) in groups.iter().zip(standing) {
            let main = &items[group[0]];
            if !needs_way(main.kind) {
                continue;
            }
            let [_, front] = axes(main.rotation);
            let is_open_all_round = main.kind == ItemKind::Bed || is_table(main.kind);
            let mut most = 0;
            for (cell, width) in best.iter().enumerate() {
                if *width > most
                    && f64::from(own.field[cell]) <= config::REACH_M
                    && (is_open_all_round
                        || (grid.middle(cell) - floor_point(main)).dot(front)
                            > main.size.depth / 2.0)
                {
                    most = *width;
                }
            }
            let width = f64::from(most) * 0.02;
            if width < config::WALKWAY_LEAST_M {
                unreached.push(group[0]);
            }
            narrowest = Some(narrowest.map_or(width, |n| n.min(width)));
        }
        (narrowest, unreached)
    }

    /// The ergonomics score, averaged over all desks. Measures are those of the
    /// worst one.
    fn desks(
        &self,
        items: &[Item],
        bodies: &[Body],
        groups: &[Vec<usize>],
        measures: &mut Measures,
    ) -> Option<f64> {
        let mut scores = Vec::new();
        for group in groups.iter().filter(|g| is_desk(items[g[0]].kind)) {
            let desk = &items[group[0]];
            let space = self.chair_space(desk, group, bodies);
            keep_least(&mut measures.chair_space_m, space);
            let screen = group[1..]
                .iter()
                .map(|&i| &items[i])
                .find(|i| screen_of(i).is_some());
            let distance = screen.and_then(|s| {
                let distance = screen_distance(desk, s)?;
                measures.screen_distance_m = Some(distance);
                let (near, far) = good_range(s.size.width);
                let off = (near - distance).max(distance - far).max(0.0);
                Some((1.0 - off * config::SCREEN_LOSS_PER_M / 100.0).max(0.0))
            });
            let facing = axes(screen.unwrap_or(desk).rotation)[1];
            let angle = self.brightest(desk, bodies).map(|(light, window)| {
                let angle = facing.dot(window).abs().min(1.0).acos().to_degrees();
                keep_least(&mut measures.window_angle, angle);
                keep_least(
                    &mut measures.daylight,
                    1.0 - (-light * config::DAYLIGHT_RATE).exp(),
                );
                angle / 90.0
            });
            let chair = ramp(space, config::CHAIR_LEAST_M, config::CHAIR_GOOD_M);
            scores.push(mean(
                [(Some(chair), 0.4), (distance, 0.3), (angle, 0.3)].into_iter(),
            ));
        }
        (!scores.is_empty()).then(|| scores.iter().sum::<f64>() / scores.len() as f64 * 100.0)
    }

    /// From the front edge of a desk to the next thing behind the chair.
    fn chair_space(&self, desk: &Item, group: &[usize], bodies: &[Body]) -> f64 {
        const FAR: f64 = 20.0;
        let (x, front) = seat(desk);
        let [side, ahead] = axes(desk.rotation);
        let room = &self.brief.room;
        [-0.25, 0.0, 0.25]
            .map(|off| {
                let from = floor_point(desk) + side * (x + off) + ahead * front;
                let to = from + ahead * FAR;
                let wall = (0..room.corners.len())
                    .filter_map(|w| crossing(from, to, room.wall(w)))
                    .fold(1.0, f64::min);
                bodies
                    .iter()
                    .filter(|b| !group.contains(&b.item) && b.block.low < 1.2)
                    .filter_map(|b| b.block.entered_by(from, to))
                    .fold(wall, f64::min)
                    * FAR
            })
            .into_iter()
            .fold(FAR, f64::min)
    }

    /// How much daylight reaches a desk, and the direction of the window that
    /// gives most of it.
    fn brightest(&self, desk: &Item, bodies: &[Body]) -> Option<(f64, DVec2)> {
        let room = &self.brief.room;
        let at = floor_point(desk);
        let (mut sum, mut best) = (0.0, (-1.0, DVec2::ZERO));
        for o in self
            .brief
            .windows
            .iter()
            .filter_map(|&w| room.openings.get(w))
        {
            let (start, end) = room.wall(o.wall);
            let along = (end - start).normalize_or_zero();
            let inwards = room.wall_inwards(o.wall);
            let height = (o.sill + o.height / 2.0 - desk.size.height).max(0.0);
            let mut light = 0.0;
            for part in [0.17, 0.5, 0.83] {
                let glass = start + along * (o.offset + o.width * part);
                let way = at - glass;
                let square = (way.length_squared() + height * height).max(0.05);
                let is_hidden = bodies.iter().any(|b| {
                    b.block.high > config::AIR_BLOCKER_M
                        && is_large(b, desk)
                        && b.block.entered_by(glass + inwards * 0.02, at).is_some()
                });
                if !is_hidden {
                    let straight = (way.dot(inwards) / square.sqrt()).max(0.0);
                    light += o.width * o.height / 3.0 * straight / (PI * square);
                }
            }
            sum += light;
            if light > best.0 {
                best = (light, inwards);
            }
        }
        (best.0 >= 0.0).then_some((sum, best.1))
    }

    /// How far one sees from the doors.
    fn view(&self, bodies: &[Body]) -> Option<f64> {
        let room = &self.brief.room;
        let views: Vec<_> = self
            .ways_in
            .iter()
            .map(|h| {
                let side = h.inwards.perp();
                let rays = [-0.25, 0.0, 0.25].map(|off| {
                    let from = h.middle + side * off + h.inwards * 0.01;
                    let to = from + h.inwards * 20.0;
                    let wall = (0..room.corners.len())
                        .filter_map(|w| crossing(from, to, room.wall(w)))
                        .fold(1.0, f64::min);
                    let seen = bodies
                        .iter()
                        .filter(|b| b.block.high > config::VIEW_BLOCKER_M)
                        .filter_map(|b| b.block.entered_by(from, to))
                        .fold(wall, f64::min);
                    seen / wall.max(1e-6)
                });
                rays.iter().sum::<f64>() / 3.0
            })
            .collect();
        (!views.is_empty()).then(|| views.iter().sum::<f64>() / views.len() as f64)
    }

    /// Compares the ways between openings with those in the empty room. A rule
    /// of thumb, not a simulation.
    fn airflow(&self, standing: &[&Standing]) -> Option<f64> {
        if self.draughts.is_empty() {
            return None;
        }
        let tall: Vec<_> = standing.iter().filter_map(|s| s.tall.as_ref()).collect();
        if tall.is_empty() {
            return Some(100.0);
        }
        let clearance = self.grid.clearance(&self.grid.nearest(tall.into_iter()));
        let sum: f64 = self
            .draughts
            .iter()
            .map(|d| {
                let width = d.width_in(&self.grid, &clearance) / d.width;
                let direct = self
                    .grid
                    .shortest(&clearance, d.from, d.to)
                    .map_or(0.0, |length| d.length / length.max(0.1));
                f64::midpoint(width.min(1.0), direct.min(1.0))
            })
            .sum();
        Some(sum / self.draughts.len() as f64 * 100.0)
    }

    fn appearance(
        &self,
        items: &[Item],
        bodies: &[Body],
        groups: &[Vec<usize>],
        view: Option<f64>,
    ) -> f64 {
        let room = &self.brief.room;
        let mut backs: Vec<f64> = groups
            .iter()
            .map(|g| &items[g[0]])
            .filter(|i| wants_wall(i.kind))
            .map(|item| {
                let back = axes(item.rotation)[1] * -(item.size.depth / 2.0);
                let gap = room.nearest_wall(floor_point(item) + back).1;
                1.0 - ramp(gap, 0.05, 0.4)
            })
            .collect();
        backs.extend(
            groups
                .iter()
                .map(|g| &items[g[0]])
                .filter(|i| is_desk(i.kind))
                .map(|desk| self.wasted_beside(desk)),
        );
        let (mut mass, mut centre) = (0.0, DVec2::ZERO);
        for b in bodies {
            let weight = b.block.half.x * b.block.half.y * (b.block.high - b.block.low);
            mass += weight;
            centre += b.block.centre * weight;
        }
        let size = (self.floor_cells * config::CELL_M * config::CELL_M).sqrt();
        let balance = (mass > 0.0)
            .then(|| 1.0 - (centre / mass).distance(self.centre) / (size * 0.35))
            .map(|b| b.max(0.0));
        let together = together(items, groups);
        let backs = average(&backs);
        mean([(backs, 1.0), (balance, 0.6), (together, 0.8), (view, 0.6)].into_iter()) * 100.0
    }
}

impl Scene<'_> {
    /// 1 when a desk touches the walls near it or stands well away from them.
    fn wasted_beside(&self, desk: &Item) -> f64 {
        let [x, z] = axes(desk.rotation);
        let half = DVec2::new(desk.size.width, desk.size.depth) / 2.0;
        [-z * half.y, x * half.x, -x * half.x]
            .map(|side| {
                let gap = self.brief.room.nearest_wall(floor_point(desk) + side).1;
                let is_wasted = (0.05..config::WASTED_GAP_M).contains(&gap);
                f64::from(u8::from(!is_wasted))
            })
            .iter()
            .sum::<f64>()
            / 3.0
    }
}

/// Things that belong together and do stand together.
fn together(items: &[Item], groups: &[Vec<usize>]) -> Option<f64> {
    let mut found = Vec::new();
    for group in groups {
        let main = &items[group[0]];
        for item in group[1..].iter().map(|&i| &items[i]) {
            if item.kind.mount() == Mount::Floor && item.kind != ItemKind::Rug {
                let reach = main.size.width.hypot(main.size.depth) / 2.0 + item.size.depth;
                let away = floor_point(item).distance(floor_point(main));
                found.push(1.0 - ramp(away, reach, reach + 1.0));
            }
        }
        // A sofa looks at the television.
        if main.kind == ItemKind::TvStand {
            let sofas = items.iter().filter(|i| i.kind == ItemKind::Sofa);
            found.extend(
                sofas
                    .map(|sofa| {
                        let way = (floor_point(main) - floor_point(sofa)).normalize_or_zero();
                        let looks = axes(sofa.rotation)[1].dot(way);
                        let shows = -axes(main.rotation)[1].dot(way);
                        ramp(looks.min(shows), 0.5, 0.95)
                    })
                    .reduce(f64::max),
            );
        }
    }
    average(&found)
}

fn average(values: &[f64]) -> Option<f64> {
    (!values.is_empty()).then(|| values.iter().sum::<f64>() / values.len() as f64)
}

fn is_large(body: &Body, desk: &Item) -> bool {
    // What stands on the desk or at it does not hide the window.
    body.block.low < 0.05 && body.block.distance(floor_point(desk)) > desk.size.depth
}

/// Chairs, screens and lamps let air pass.
fn stops_air(kind: ItemKind) -> bool {
    needs_way(kind) || kind == ItemKind::Custom
}

/// Looks wrong with its back to the room.
pub(crate) fn wants_wall(kind: ItemKind) -> bool {
    use ItemKind as K;
    matches!(
        kind,
        K::Bed | K::Wardrobe | K::Bookcase | K::Drawers | K::TvStand | K::Sofa
    )
}

fn air_point(hole: &Hole) -> DVec2 {
    hole.middle + hole.inwards * 0.5
}

impl Draught {
    fn width_in(&self, grid: &Grid, clearance: &[u8]) -> f64 {
        let best = grid.widest(clearance, &self.from_cells);
        let reached = self.to_cells.iter().map(|&c| best[c]).max().unwrap_or(0);
        (f64::from(reached) * 0.02).min(config::AIR_GOOD_M)
    }
}

/// Where a line meets a wall, as a share of its length.
fn crossing(from: DVec2, to: DVec2, (a, b): (DVec2, DVec2)) -> Option<f64> {
    let (d, wall) = (to - from, b - a);
    let cross = d.perp_dot(wall);
    if cross.abs() < 1e-12 {
        return None;
    }
    let t = (a - from).perp_dot(wall) / cross;
    let u = (a - from).perp_dot(d) / cross;
    (t > 1e-9 && (0.0..=1.0).contains(&u)).then_some(t)
}

fn keep_least(slot: &mut Option<f64>, value: f64) {
    *slot = Some(slot.map_or(value, |known| known.min(value)));
}

/// 0 at `from` and below, 1 at `to` and above.
pub(crate) fn ramp(value: f64, from: f64, to: f64) -> f64 {
    ((value - from) / (to - from)).clamp(0.0, 1.0)
}

/// Weighted mean of what is there.
fn mean(parts: impl Iterator<Item = (Option<f64>, f64)>) -> f64 {
    let (sum, weight) = parts
        .filter_map(|(value, weight)| Some((value? * weight, weight)))
        .fold((0.0, 0.0), |a, b| (a.0 + b.0, a.1 + b.1));
    if weight > 0.0 { sum / weight } else { 0.0 }
}
