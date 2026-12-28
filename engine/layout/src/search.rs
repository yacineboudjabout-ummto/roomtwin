use std::{
    f64::consts::{FRAC_PI_2, PI},
    sync::{
        Arc,
        atomic::{AtomicBool, AtomicUsize, Ordering},
    },
    thread,
};

use furniture::{Item, ItemKind, Mount};
use glam::DVec2;

use crate::{
    Brief, Focus, Layout, NoLayout, Rule, Weights, Wish, config,
    score::{Body, Found, Scene, Standing, judge, wants_wall},
    shapes::{Block, axes, blocks, floor_point, is_desk, is_out_of_the_way},
    units::{Pose, Unit, tidy, units},
    wishes::{is_granted, missing},
};

/// How many layouts there are at most.
const WANTED: usize = 3;

/// Space in front of a door, and in front of a window. A little more than the
/// fit engine asks for.
const DOOR_ZONE_M: f64 = 0.605;
const WINDOW_ZONE_M: f64 = 0.305;

/// Tries to place everything before giving up, and places tried for each item.
const STARTS: usize = 300;
const PLACES: usize = 250;

/// Points lost for every main item without a way to it.
const NO_WAY: f64 = 100.0;

/// Points lost for being the same as an earlier layout.
const SAME: f64 = 80.0;

/// Every search reports this many steps in all.
pub const ALL_STEPS: usize = WANTED * config::RESTARTS * config::STEPS;

/// Finds up to three layouts that keep every rule and really differ.
pub fn suggest(brief: &Brief, stop: &AtomicBool) -> Result<Vec<Layout>, NoLayout> {
    suggest_with_progress(brief, stop, &AtomicUsize::new(0))
}

/// Like [`suggest`], and counts up to [`ALL_STEPS`] on the way.
pub fn suggest_with_progress(
    brief: &Brief,
    stop: &AtomicBool,
    done: &AtomicUsize,
) -> Result<Vec<Layout>, NoLayout> {
    // What should stay is locked, but only while searching.
    let mut held = brief.clone();
    for wish in &brief.wishes.list {
        if let Wish::Stay { item } = *wish {
            held.items[item].locked = true;
        }
    }
    let mut found = search(&held, stop, done)?;
    for layout in &mut found {
        for (item, was) in layout.items.iter_mut().zip(&brief.items) {
            item.locked = was.locked;
        }
        let wishes = brief.wishes.list.iter();
        layout.granted = wishes
            .map(|&w| is_granted(brief, &layout.items, w))
            .collect();
    }
    Ok(found)
}

fn search(brief: &Brief, stop: &AtomicBool, done: &AtomicUsize) -> Result<Vec<Layout>, NoLayout> {
    let search = Search::new(brief)?;
    search.check_each_alone()?;
    let has_desk = brief.items.iter().any(|i| is_desk(i.kind));
    let focuses = [
        Focus::Balanced,
        if has_desk { Focus::Work } else { Focus::Calm },
        Focus::Open,
    ];
    let mut found: Vec<Layout> = Vec::new();
    let mut trouble = None;
    for (round, focus) in focuses.into_iter().enumerate() {
        let known: Vec<_> = found.iter().map(|l| l.items.clone()).collect();
        // The threads share nothing, so the result does not depend on timing.
        let runs: Vec<_> = thread::scope(|scope| {
            let handles: Vec<_> = (0..config::RESTARTS)
                .map(|run| {
                    let (search, known) = (&search, &known);
                    let number = (round * config::RESTARTS + run) as u64;
                    let dice = Dice::new(brief.seed, number);
                    scope.spawn(move || search.run(focus, known, dice, stop, done))
                })
                .collect();
            handles
                .into_iter()
                .map(thread::ScopedJoinHandle::join)
                .collect()
        });
        let mut best: Option<(f64, Vec<Item>)> = None;
        for run in runs {
            match run {
                Ok(Ok((worth, items))) => {
                    if best.as_ref().is_none_or(|b| worth > b.0) {
                        best = Some((worth, items));
                    }
                }
                Ok(Err(NoLayout::Stopped)) => return Err(NoLayout::Stopped),
                Ok(Err(why)) => trouble = trouble.or(Some(why)),
                Err(panic) => std::panic::resume_unwind(panic),
            }
        }
        let Some((_, items)) = best else { continue };
        if known
            .iter()
            .any(|k| difference(k, &items) < config::DIFFERENT)
        {
            continue;
        }
        let judged = judge(brief, &items);
        // The fit engine has the last word.
        if let Some(&(item, rule)) = judged.broken.first() {
            trouble = trouble.or(Some(NoLayout::Impossible { item, rule }));
            continue;
        }
        found.push(Layout {
            items,
            scores: judged.scores,
            measures: judged.measures,
            focus,
            granted: Vec::new(),
        });
    }
    if found.is_empty() {
        return Err(trouble.unwrap_or(NoLayout::NothingToMove));
    }
    name_by_strength(&mut found, &brief.wishes.weights);
    Ok(found)
}

/// Gives each focus to the layout that is best at it, all three together.
fn name_by_strength(found: &mut [Layout], wished: &Weights) {
    let focuses: Vec<_> = found.iter().map(|l| l.focus).collect();
    let mut orders = vec![vec![]];
    for _ in 0..found.len() {
        orders = orders
            .into_iter()
            .flat_map(|order: Vec<usize>| {
                (0..focuses.len())
                    .filter(|i| !order.contains(i))
                    .map(|i| [order.clone(), vec![i]].concat())
                    .collect::<Vec<_>>()
            })
            .collect();
    }
    let worth = |order: &[usize]| -> f64 {
        let pairs = order.iter().zip(&focuses);
        pairs.map(|(&i, &f)| found[i].scores.total(f, wished)).sum()
    };
    let mut best = orders[0].clone();
    for order in orders {
        if worth(&order) > worth(&best) + 1e-9 {
            best = order;
        }
    }
    let sorted: Vec<_> = best
        .iter()
        .zip(&focuses)
        .map(|(&i, &focus)| Layout {
            focus,
            ..found[i].clone()
        })
        .collect();
    found.clone_from_slice(&sorted);
}

/// How much two arrangements of the same items differ: 0 is the same, 1 means
/// everything moved far. Larger things count more, and at least one of the two
/// largest must have moved.
pub fn difference(a: &[Item], b: &[Item]) -> f64 {
    let mut moves: Vec<_> = a
        .iter()
        .filter(|i| !i.locked && !is_out_of_the_way(i) && i.position.y <= 0.05)
        .map(|item| {
            // Two equal chairs that change places change nothing.
            let moved = b
                .iter()
                .filter(|o| o.kind == item.kind && o.size == item.size)
                .map(|o| {
                    let far = floor_point(o).distance(floor_point(item)) / config::FAR_M;
                    // Turning alone is never a new idea.
                    let turned = tidy(o.rotation - item.rotation).abs() / PI * 0.3;
                    (far + turned).min(1.0)
                })
                .fold(1.0, f64::min);
            (item.size.width * item.size.depth, moved)
        })
        .collect();
    moves.sort_by(|a, b| b.0.total_cmp(&a.0));
    let all: f64 = moves.iter().map(|m| m.0).sum();
    let sum: f64 = moves.iter().map(|m| m.0 * m.1).sum();
    let largest = moves.iter().take(2).map(|m| m.1).fold(0.0, f64::max);
    if all > 0.0 {
        (sum / all).min(largest)
    } else {
        0.0
    }
}

/// Numbers that look random but are the same for the same seed.
#[derive(Debug, Clone)]
struct Dice(u64);

impl Dice {
    fn new(seed: u64, number: u64) -> Self {
        Self(seed.wrapping_mul(0x9E37_79B9_7F4A_7C15) ^ number.wrapping_mul(0xD1B5_4A32_D192_ED03))
    }

    /// `SplitMix64`.
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        z ^ (z >> 31)
    }

    /// From 0 to 1.
    fn share(&mut self) -> f64 {
        (self.next() >> 11) as f64 / (1_u64 << 53) as f64
    }

    fn between(&mut self, low: f64, high: f64) -> f64 {
        low + (high - low) * self.share()
    }

    fn below(&mut self, count: usize) -> usize {
        (self.next() % count.max(1) as u64) as usize
    }
}

/// Floor that must stay free, up to a height.
#[derive(Debug)]
struct Zone {
    shape: Vec<DVec2>,
    /// Things that hang higher do not matter.
    from: f64,
    /// Things that end lower do not matter.
    above: f64,
    rule: Rule,
}

/// A unit with its boxes, as they are when it stands at the origin.
#[derive(Debug)]
struct Shape {
    unit: Unit,
    bodies: Vec<Body>,
    /// A rug has no body, but must stay inside the room.
    flat: Vec<Block>,
}

#[derive(Debug)]
struct Search<'a> {
    brief: &'a Brief,
    scene: Scene<'a>,
    /// Those that may move, largest first.
    shapes: Vec<Shape>,
    fixed: Vec<Standing>,
    zones: Vec<Zone>,
    /// Those that may move in the order of `shapes`, then the fixed ones.
    groups: Vec<Vec<usize>>,
}

/// One arrangement during the search.
#[derive(Debug, Clone)]
struct State {
    poses: Vec<Pose>,
    /// For each unit. Shared, because most of them stay where they are.
    standing: Vec<Arc<Standing>>,
    items: Vec<Item>,
    /// Known while nothing that stops air moves.
    airflow: Option<Option<f64>>,
}

/// The best arrangement so far: its worth, and an item without a way to it.
type Best = (f64, State, Option<usize>);

/// How often placing each item failed because of each rule.
type Failures = Vec<(usize, Rule, usize)>;

fn note(failures: &mut Failures, item: usize, rule: Rule) {
    match failures.iter_mut().find(|f| (f.0, f.1) == (item, rule)) {
        Some(known) => known.2 += 1,
        None => failures.push((item, rule, 1)),
    }
}

fn most_common(failures: &Failures) -> Option<NoLayout> {
    // The first of equals, so that the answer is repeatable.
    let most = failures.iter().map(|f| f.2).max()?;
    let &(item, rule, _) = failures.iter().find(|f| f.2 == most)?;
    Some(NoLayout::Impossible { item, rule })
}

impl<'a> Search<'a> {
    fn new(brief: &'a Brief) -> Result<Self, NoLayout> {
        let (still, moving): (Vec<_>, Vec<_>) =
            units(&brief.items).into_iter().partition(|u| u.is_fixed);
        if moving.is_empty() {
            return Err(NoLayout::NothingToMove);
        }
        let body = |item: usize, items: &[Item]| -> Vec<Body> {
            let blocks = blocks(&items[item]).into_iter();
            blocks.map(|block| Body { item, block }).collect()
        };
        let mut shapes: Vec<_> = moving
            .into_iter()
            .map(|unit| {
                let mut items = brief.items.clone();
                let origin = Pose {
                    at: DVec2::ZERO,
                    rotation: 0.0,
                };
                unit.put(origin, &mut items);
                let (flat, solid): (Vec<_>, Vec<_>) =
                    unit.items().partition(|&i| is_out_of_the_way(&items[i]));
                Shape {
                    bodies: solid.into_iter().flat_map(|i| body(i, &items)).collect(),
                    flat: flat.into_iter().flat_map(|i| blocks(&items[i])).collect(),
                    unit,
                }
            })
            .collect();
        let area = |s: &Shape| -> f64 {
            s.bodies
                .iter()
                .map(|b| b.block.half.element_product())
                .sum()
        };
        shapes.sort_by(|a, b| area(b).total_cmp(&area(a)));
        let scene = Scene::new(brief);
        let fixed = still
            .iter()
            .map(|unit| {
                let solid = unit
                    .items()
                    .filter(|&i| !is_out_of_the_way(&brief.items[i]));
                scene.stand(
                    &brief.items,
                    solid.flat_map(|i| body(i, &brief.items)).collect(),
                )
            })
            .collect();
        let movable = shapes.iter().map(|s| &s.unit);
        let search = Self {
            groups: movable
                .chain(&still)
                .map(|unit| unit.items().collect())
                .collect(),
            scene,
            shapes,
            fixed,
            zones: zones(brief),
            brief,
        };
        search.check_fixed(&still)?;
        Ok(search)
    }

    /// Locked items that break a rule by themselves can never be solved.
    fn check_fixed(&self, still: &[Unit]) -> Result<(), NoLayout> {
        let kept: Vec<_> = still.iter().flat_map(Unit::items).collect();
        let items: Vec<_> = kept.iter().map(|&i| self.brief.items[i]).collect();
        let broken = judge(self.brief, &items).broken;
        // Whether a way leads there depends on the others too.
        match broken.iter().find(|b| b.1 != Rule::NoWay) {
            Some(&(i, rule)) => Err(NoLayout::Impossible {
                item: kept[i],
                rule,
            }),
            None => Ok(()),
        }
    }

    /// Something that has no place even in the empty room needs no search.
    fn check_each_alone(&self) -> Result<(), NoLayout> {
        for shape in &self.shapes {
            let main = shape.unit.main;
            for i in shape.unit.items() {
                let item = &self.brief.items[i];
                if item.position.y.max(0.0) + item.size.height > self.brief.room.ceiling_height {
                    return Err(NoLayout::Impossible {
                        item: i,
                        rule: Rule::TooTall,
                    });
                }
            }
            let mut failures = Vec::new();
            let fits = self.everywhere(shape).any(|pose| {
                let bodies = shape.at(pose);
                match self.check(
                    shape,
                    pose,
                    &bodies,
                    self.fixed.iter().flat_map(|s| &s.bodies),
                ) {
                    Ok(()) => true,
                    Err(rule) => {
                        note(&mut failures, main, rule);
                        false
                    }
                }
            });
            if !fits {
                return Err(most_common(&failures).unwrap_or(NoLayout::Impossible {
                    item: main,
                    rule: Rule::OutsideRoom,
                }));
            }
        }
        Ok(())
    }

    /// Places along all walls, then all over the floor.
    fn everywhere<'s>(&'s self, shape: &'s Shape) -> impl Iterator<Item = Pose> + 's {
        let room = &self.brief.room;
        let walls = (0..room.corners.len()).flat_map(move |wall| {
            let steps = (room.wall_length(wall) / 0.05).ceil() as usize;
            [0.0, FRAC_PI_2, PI, -FRAC_PI_2]
                .into_iter()
                .flat_map(move |turn| (0..=steps).map(move |i| (turn, i as f64 / steps as f64)))
                .map(move |(turn, share)| self.at_wall(shape, wall, turn, share))
        });
        let first = {
            let inwards = room.wall_inwards(0);
            inwards.x.atan2(inwards.y)
        };
        let floor = self.scene.floor().flat_map(move |at| {
            (0..4).map(move |i| Pose {
                at,
                rotation: tidy(first + f64::from(i) * FRAC_PI_2),
            })
        });
        walls.chain(floor.filter(|_| !shape.unit.hangs))
    }

    /// Against a wall, turned by `turn` from having its back there, at a share
    /// of the free length.
    fn at_wall(&self, shape: &Shape, wall: usize, turn: f64, share: f64) -> Pose {
        let room = &self.brief.room;
        let (start, end) = room.wall(wall);
        let along = (end - start).normalize_or_zero();
        let inwards = room.wall_inwards(wall);
        let rotation = tidy(inwards.x.atan2(inwards.y) + turn);
        let gap = if shape.unit.hangs {
            0.001
        } else {
            config::GAP_M
        };
        let corners: Vec<_> = shape
            .at(Pose {
                at: DVec2::ZERO,
                rotation,
            })
            .iter()
            .flat_map(|b| b.block.corners())
            .collect();
        let least = |axis: DVec2| {
            corners
                .iter()
                .map(|c| c.dot(axis))
                .fold(f64::INFINITY, f64::min)
        };
        let from = config::GAP_M - least(along);
        let to = start.distance(end) - config::GAP_M + least(-along);
        let u = if to < from {
            f64::midpoint(from, to)
        } else {
            from + (to - from) * share
        };
        Pose {
            at: start + along * u + inwards * (gap - least(inwards)),
            rotation,
        }
    }

    fn check<'b>(
        &self,
        shape: &Shape,
        pose: Pose,
        bodies: &[Body],
        mut others: impl Iterator<Item = &'b Body> + Clone,
    ) -> Result<(), Rule> {
        let room = &self.brief.room;
        let is_inside = bodies.iter().all(|b| b.block.is_inside(room))
            && shape.flat.iter().all(|b| b.moved(pose).is_inside(room));
        if !is_inside {
            return Err(Rule::OutsideRoom);
        }
        for body in bodies {
            let is_surface = self.brief.items[body.item].kind.mount() == Mount::Surface;
            for zone in &self.zones {
                let matters = body.block.low < zone.from && body.block.high > zone.above;
                let is_allowed = zone.rule == Rule::CoversWindow && is_surface;
                if matters && !is_allowed && body.block.meets_shape(&zone.shape) {
                    return Err(zone.rule);
                }
            }
        }
        if others.any(|o| bodies.iter().any(|b| b.block.grown().meets(&o.block))) {
            return Err(Rule::Overlap);
        }
        Ok(())
    }

    fn others<'s>(
        &'s self,
        state: &'s State,
        unit: usize,
    ) -> impl Iterator<Item = &'s Body> + Clone {
        let rest = state.standing.iter().enumerate();
        let rest = rest.filter(move |(i, _)| *i != unit).map(|(_, s)| &**s);
        self.fixed.iter().chain(rest).flat_map(|s| &s.bodies)
    }

    /// A sensible place: usually with the back to a wall, often in a corner.
    fn propose(&self, shape: &Shape, dice: &mut Dice) -> Pose {
        let room = &self.brief.room;
        let kind = self.brief.items[shape.unit.main].kind;
        let at_wall = if shape.unit.hangs || wants_wall(kind) {
            1.0
        } else {
            0.8
        };
        if dice.share() > at_wall {
            let cells = self.scene.floor_count();
            let at = self
                .scene
                .floor()
                .nth(dice.below(cells))
                .unwrap_or_default();
            let inwards = room.wall_inwards(dice.below(room.corners.len()));
            return Pose {
                at,
                rotation: tidy(inwards.x.atan2(inwards.y)),
            };
        }
        // Longer walls more often.
        let lengths: Vec<_> = (0..room.corners.len())
            .map(|w| room.wall_length(w))
            .collect();
        let mut left = dice.share() * lengths.iter().sum::<f64>();
        let mut wall = 0;
        while wall + 1 < lengths.len() && left > lengths[wall] {
            left -= lengths[wall];
            wall += 1;
        }
        let is_free_to_turn = is_desk(kind) || kind == ItemKind::Sofa;
        let turn = match dice.share() {
            t if shape.unit.hangs || !is_free_to_turn || t < 0.7 => 0.0,
            t if t < 0.8 => FRAC_PI_2,
            t if t < 0.9 => -FRAC_PI_2,
            _ => PI,
        };
        let share = match dice.share() {
            s if s < 0.2 => 0.0,
            s if s < 0.4 => 1.0,
            s if s < 0.5 => 0.5,
            _ => dice.share(),
        };
        self.at_wall(shape, wall, turn, share)
    }

    /// Slides, shifts or turns a little.
    fn nudge(&self, shape: &Shape, pose: Pose, dice: &mut Dice) -> Pose {
        let room = &self.brief.room;
        let kind = dice.share();
        let reach = if dice.share() < 0.5 { 0.15 } else { 0.8 };
        let mut to = pose;
        if needs_its_back_at_a_wall(self.brief.items[shape.unit.main].kind) {
            to.at += axes(pose.rotation)[0] * dice.between(-reach, reach);
            return to;
        }
        let (wall, _) = room.nearest_wall(pose.at);
        let (start, end) = room.wall(wall);
        let inwards = room.wall_inwards(wall);
        let along = (end - start).normalize_or_zero();
        if kind < 0.55 {
            to.at += along * dice.between(-reach, reach);
        } else if kind < 0.75 {
            let shift = DVec2::new(dice.between(-reach, reach), dice.between(-reach, reach));
            to.at += shift;
        } else {
            // Turn, and stand against the wall again.
            let turn = f64::from(1 + dice.below(3) as u32) * FRAC_PI_2;
            let back = tidy(pose.rotation - inwards.x.atan2(inwards.y) + turn);
            let length = start.distance(end).max(0.1);
            let share = ((pose.at - start).dot(along) / length).clamp(0.0, 1.0);
            to = self.at_wall(shape, wall, back, share);
        }
        to
    }

    /// Places everything, largest first.
    fn start(&self, dice: &mut Dice, failures: &mut Failures) -> Option<State> {
        let mut state = State {
            poses: Vec::new(),
            standing: Vec::new(),
            items: self.brief.items.clone(),
            airflow: None,
        };
        for shape in &self.shapes {
            let mut found = None;
            let mut here = Vec::new();
            for _ in 0..PLACES {
                let pose = self.propose(shape, dice);
                let bodies = shape.at(pose);
                match self.check(shape, pose, &bodies, self.others(&state, usize::MAX)) {
                    Ok(()) => {
                        found = Some((pose, bodies));
                        break;
                    }
                    Err(rule) => note(&mut here, shape.unit.main, rule),
                }
            }
            let Some((pose, bodies)) = found else {
                if let Some(NoLayout::Impossible { item, rule }) = most_common(&here) {
                    note(failures, item, rule);
                }
                return None;
            };
            shape.unit.put(pose, &mut state.items);
            state.poses.push(pose);
            let standing = self.scene.stand(&state.items, bodies);
            state.standing.push(Arc::new(standing));
        }
        Some(state)
    }

    fn score(&self, state: &State) -> Found {
        let moving = state.standing.iter().map(|s| &**s);
        let standing: Vec<_> = moving.chain(&self.fixed).collect();
        self.scene
            .score(&state.items, &standing, &self.groups, state.airflow)
    }

    /// What the search improves. Also says whether every way is open.
    fn worth(&self, state: &mut State, focus: Focus, known: &[Vec<Item>]) -> (f64, Option<usize>) {
        let found = self.score(state);
        state.airflow = Some(found.scores.airflow);
        let same: f64 = known
            .iter()
            .map(|k| {
                // A little more than needed, so that it stays above the limit.
                let far = difference(k, &state.items) / (config::DIFFERENT * 1.05);
                (1.0 - far).max(0.0) * SAME
            })
            .sum();
        let shut = found.unreached.len() as f64 * NO_WAY;
        let wishes = &self.brief.wishes;
        let unmet: f64 = wishes
            .list
            .iter()
            .map(|&w| missing(self.brief, &state.items, w) * config::WISH)
            .sum();
        (
            found.scores.total(focus, &wishes.weights) - same - shut - unmet,
            found.unreached.first().copied(),
        )
    }

    /// One search by simulated annealing.
    fn run(
        &self,
        focus: Focus,
        known: &[Vec<Item>],
        mut dice: Dice,
        stop: &AtomicBool,
        done: &AtomicUsize,
    ) -> Result<(f64, Vec<Item>), NoLayout> {
        let mut failures = Vec::new();
        let mut begun = None;
        for _ in 0..STARTS {
            if stop.load(Ordering::Relaxed) {
                return Err(NoLayout::Stopped);
            }
            begun = self.start(&mut dice, &mut failures);
            if begun.is_some() {
                break;
            }
        }
        let Some(mut state) = begun else {
            return Err(most_common(&failures).unwrap_or(NoLayout::NothingToMove));
        };
        let (mut now, mut shut) = self.worth(&mut state, focus, known);
        let mut best = (now, state.clone(), shut);
        for step in 0..config::STEPS {
            if stop.load(Ordering::Relaxed) {
                return Err(NoLayout::Stopped);
            }
            done.fetch_add(1, Ordering::Relaxed);
            let progress = step as f64 / config::STEPS as f64;
            let warmth = 8.0 * (0.02_f64).powf(progress);
            // Some proposals fail at once and cost almost nothing.
            let Some(mut next) = (0..20).find_map(|_| self.change(&state, progress, &mut dice))
            else {
                continue;
            };
            let (worth, blocked) = self.worth(&mut next, focus, known);
            if worth >= now || dice.share() < ((worth - now) / warmth).exp() {
                (state, now, shut) = (next, worth, blocked);
                if now > best.0 {
                    best = (now, state.clone(), shut);
                }
            }
        }
        let best = self.straighten(best, focus, known);
        match best.2 {
            Some(item) => Err(NoLayout::Impossible {
                item,
                rule: Rule::NoWay,
            }),
            None => Ok((best.0, best.1.items)),
        }
    }

    /// Pushes everything that is almost against a wall against it.
    fn straighten(&self, best: Best, focus: Focus, known: &[Vec<Item>]) -> Best {
        const NEAR: f64 = config::WASTED_GAP_M;
        /// Points a straight room may cost.
        const PRICE: f64 = 1.0;
        let room = &self.brief.room;
        let mut best = best;
        for unit in 0..self.shapes.len() {
            for wall in 0..room.corners.len() {
                let (start, _) = room.wall(wall);
                let inwards = room.wall_inwards(wall);
                let shape = &self.shapes[unit];
                let gap = best.1.standing[unit]
                    .bodies
                    .iter()
                    .flat_map(|b| b.block.corners())
                    .map(|c| (c - start).dot(inwards))
                    .fold(f64::INFINITY, f64::min)
                    - config::GAP_M;
                let mut pose = best.1.poses[unit];
                let kind = self.brief.items[shape.unit.main].kind;
                let is_in_front = axes(pose.rotation)[1].dot(inwards) < -0.5;
                if shape.unit.hangs
                    || !(0.001..NEAR).contains(&gap)
                    || (is_in_front && needs_its_back_at_a_wall(kind))
                {
                    continue;
                }
                pose.at -= inwards * gap;
                let Some(mut next) = self.moved(&best.1, unit, pose) else {
                    continue;
                };
                let (worth, shut) = self.worth(&mut next, focus, known);
                if worth >= best.0 - PRICE && (shut.is_none() || best.2.is_some()) {
                    best = (worth, next, shut);
                }
            }
        }
        best
    }

    /// The same arrangement with one unit elsewhere, if that breaks no rule.
    fn moved(&self, state: &State, unit: usize, pose: Pose) -> Option<State> {
        let shape = &self.shapes[unit];
        let bodies = shape.at(pose);
        self.check(shape, pose, &bodies, self.others(state, unit))
            .ok()?;
        let mut next = state.clone();
        shape.unit.put(pose, &mut next.items);
        next.poses[unit] = pose;
        self.replace(&mut next, unit, bodies);
        Some(next)
    }

    /// One changed arrangement, if it breaks no rule.
    fn change(&self, state: &State, progress: f64, dice: &mut Dice) -> Option<State> {
        let unit = dice.below(self.shapes.len());
        let shape = &self.shapes[unit];
        let kind = dice.share();
        // Large jumps early, small corrections late.
        let jump = 0.55 - 0.4 * progress;
        if kind < 0.1 && self.shapes.len() > 1 {
            let other = (unit + 1 + dice.below(self.shapes.len() - 1)) % self.shapes.len();
            return self.swap(state, unit, other);
        }
        let pose = if kind < 0.1 + jump {
            self.propose(shape, dice)
        } else {
            self.nudge(shape, state.poses[unit], dice)
        };
        self.moved(state, unit, pose)
    }

    /// Two units change places, each against the wall of the other.
    fn swap(&self, state: &State, a: usize, b: usize) -> Option<State> {
        let room = &self.brief.room;
        if self.shapes[a].unit.hangs || self.shapes[b].unit.hangs {
            return None;
        }
        let mut next = state.clone();
        for (from, to) in [(a, b), (b, a)] {
            let at = state.poses[to].at;
            let (wall, _) = room.nearest_wall(at);
            let (start, end) = room.wall(wall);
            let along = (end - start).normalize_or_zero();
            let share = ((at - start).dot(along) / start.distance(end).max(0.1)).clamp(0.0, 1.0);
            let pose = self.at_wall(&self.shapes[from], wall, 0.0, share);
            next.poses[from] = pose;
            self.shapes[from].unit.put(pose, &mut next.items);
        }
        let [first, second] = [a, b].map(|unit| self.shapes[unit].at(next.poses[unit]));
        let others = || {
            let others = self.others(state, a);
            others.filter(|body| !self.groups[b].contains(&body.item))
        };
        let (shape, pose) = (&self.shapes[a], next.poses[a]);
        self.check(shape, pose, &first, others()).ok()?;
        let (shape, pose) = (&self.shapes[b], next.poses[b]);
        self.check(shape, pose, &second, others().chain(&first))
            .ok()?;
        self.replace(&mut next, a, first);
        self.replace(&mut next, b, second);
        Some(next)
    }

    fn replace(&self, state: &mut State, unit: usize, bodies: Vec<Body>) {
        let standing = self.scene.stand(&state.items, bodies);
        if standing.stops_air() || state.standing[unit].stops_air() {
            state.airflow = None;
        }
        state.standing[unit] = Arc::new(standing);
    }
}

impl Shape {
    fn at(&self, pose: Pose) -> Vec<Body> {
        let bodies = self.bodies.iter();
        bodies
            .map(|b| Body {
                item: b.item,
                block: b.block.moved(pose),
            })
            .collect()
    }
}

/// Beds and cupboards keep the wall behind them. A sofa may stand free.
fn needs_its_back_at_a_wall(kind: ItemKind) -> bool {
    (wants_wall(kind) && kind != ItemKind::Sofa) || kind.mount() == Mount::Wall
}

/// Floor in front of doors and windows.
fn zones(brief: &Brief) -> Vec<Zone> {
    let room = &brief.room;
    let mut found = Vec::new();
    for (index, o) in room.openings.iter().enumerate() {
        let (start, end) = room.wall(o.wall);
        let along = (end - start).normalize_or_zero();
        let inwards = room.wall_inwards(o.wall);
        let a = start + along * o.offset;
        let b = a + along * o.width;
        let front = |deep: f64| vec![a, b, b + inwards * deep, a + inwards * deep];
        if o.sill > 1e-6 {
            found.push(Zone {
                shape: front(WINDOW_ZONE_M),
                from: o.sill + o.height,
                above: o.sill,
                rule: Rule::CoversWindow,
            });
            continue;
        }
        let mut free = |shape| {
            found.push(Zone {
                shape,
                from: o.height,
                above: 0.0,
                rule: Rule::BlocksDoor,
            });
        };
        free(front(DOOR_ZONE_M));
        for door in brief
            .doors
            .iter()
            .filter(|d| d.opening == index && d.inward)
        {
            let (hinge, latch) = if door.hinge_at_start { (a, b) } else { (b, a) };
            let mut swept = vec![hinge];
            swept.extend((0..=12).map(|i| {
                let (sin, cos) = (f64::from(i) / 12.0 * FRAC_PI_2).sin_cos();
                hinge + ((latch - hinge) * cos + inwards * o.width * sin) * 1.005
            }));
            free(swept);
        }
    }
    found
}
