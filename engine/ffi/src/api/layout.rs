//! Layout suggestions. A search takes seconds, so it runs away from the UI
//! thread and can be watched and stopped.

use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};

use ::layout::{
    ALL_STEPS, Aspect, Brief, Focus, Judged, NoLayout, Rule, Scores, Spot, SunPath, Weights, Wish,
    Wishes, explain, judge, spot, suggest_with_progress,
};
use flutter_rust_bridge::frb;
use furniture::Item;

use super::{
    failure::{EngineFailure, EngineProblem},
    furniture::{EngineDoor, EngineItem, from_items, to_items, to_swings},
    light::EnginePlace,
    outline::indices,
    room::EngineRoom,
};

/// What to arrange, and where.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineBrief {
    pub room: EngineRoom,
    pub doors: Vec<EngineDoor>,
    /// Positions in the openings of the room.
    pub windows: Vec<u32>,
    /// As they stand now.
    pub items: Vec<EngineItem>,
    /// Null until the room has a place and a direction. Then glare is unknown.
    pub sun: Option<EngineSun>,
}

/// Where and when the sun shines on a room.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineSun {
    pub place: EnginePlace,
    /// Compass direction of the top of the plan, in radians.
    pub heading: f64,
    pub year: i32,
}

/// How much each score matters, compared with usual: 1 changes nothing. From
/// 0.25 to 4.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineWeights {
    pub ergonomics: f64,
    pub movement: f64,
    pub light: f64,
    pub airflow: f64,
    pub appearance: f64,
}

/// What an item should do.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineWishKind {
    /// Stays where it is.
    Stay,
    /// Stands at `spot`.
    At,
    /// Does not stand at `spot`.
    NotAt,
    /// Close to `other`.
    Near,
    /// Well away from `other`.
    Apart,
}

/// One thing the user asked for. It never holds a position.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct EngineWish {
    pub kind: EngineWishKind,
    pub item: u32,
    /// For `At` and `NotAt`.
    pub spot: Option<EngineSpot>,
    /// The other item, for `Near` and `Apart`. Not named `other`: in Dart that
    /// would break `==`.
    pub partner: Option<u32>,
}

/// Everything the user asked for.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineWishes {
    pub weights: EngineWeights,
    /// At most 12.
    pub list: Vec<EngineWish>,
}

/// What a suggestion pays most attention to.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineFocus {
    Balanced,
    Work,
    Open,
    Calm,
}

/// Points from 0 to 100. Null where a room has nothing to judge.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineScores {
    pub ergonomics: Option<f64>,
    pub movement: f64,
    pub light: Option<f64>,
    /// An estimate, not a simulation.
    pub airflow: Option<f64>,
    pub appearance: f64,
}

/// Something a layout must never do.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineRule {
    Overlap,
    OutsideRoom,
    BlocksDoor,
    CoversWindow,
    NoWay,
    TooTall,
}

/// An item that breaks a rule.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct EngineBroken {
    pub item: u32,
    pub rule: EngineRule,
}

/// Something about a layout that can be told in one sentence. Lengths are
/// metres.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineAspect {
    /// Minutes a day, averaged over a year.
    Glare,
    /// Degrees. 90 means light from the side.
    WindowAngle,
    ChairSpace,
    ScreenDistance,
    Walkway,
    /// Share of the floor.
    OpenFloor,
    /// Only for comparing.
    Daylight,
    /// Points.
    Airflow,
    /// Share of the way from the door to the wall.
    View,
}

/// A difference from the room as it is now.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineChange {
    pub aspect: EngineAspect,
    pub before: f64,
    pub after: f64,
    /// Negative when it is worse.
    pub points: f64,
}

/// Where an item stands, in words.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineSpot {
    Window,
    Corner,
    Wall,
    Middle,
}

/// An arrangement and everything there is to say about it.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineLayout {
    pub items: Vec<EngineItem>,
    /// Null for arrangements the user made.
    pub focus: Option<EngineFocus>,
    pub scores: EngineScores,
    /// Compared with the room as it is now, the most important first.
    pub changes: Vec<EngineChange>,
    pub broken: Vec<EngineBroken>,
    /// One per item.
    pub spots: Vec<EngineSpot>,
    /// For each wish of the search, whether it came true.
    pub granted: Vec<bool>,
}

/// The answer of a search.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineSuggestions {
    /// Up to three. Empty when none was found.
    pub layouts: Vec<EngineLayout>,
    /// Why there is none. Null when the search was stopped, or when there is
    /// nothing to move.
    pub obstacle: Option<EngineBroken>,
    pub is_stopped: bool,
}

/// A search that can be watched and stopped while it runs.
#[frb(opaque)]
pub struct LayoutSearch {
    brief: Brief,
    stop: AtomicBool,
    done: AtomicUsize,
}

impl LayoutSearch {
    /// The same `seed` always gives the same layouts.
    #[frb(sync)]
    pub fn new(
        brief: EngineBrief,
        seed: u32,
        wishes: Option<EngineWishes>,
    ) -> Result<Self, EngineFailure> {
        let mut brief = to_brief(brief, seed)?;
        if let Some(wishes) = wishes {
            brief.wishes = to_wishes(wishes)?;
            brief.wishes.check(brief.items.len())?;
        }
        Ok(Self {
            brief,
            stop: AtomicBool::new(false),
            done: AtomicUsize::new(0),
        })
    }

    /// Searches. Returns early after `stop`.
    pub fn run(&self) -> EngineSuggestions {
        match suggest_with_progress(&self.brief, &self.stop, &self.done) {
            Ok(found) => {
                let now = judge(&self.brief, &self.brief.items);
                let layouts = found.into_iter().map(|layout| {
                    let judged = Judged {
                        scores: layout.scores,
                        measures: layout.measures,
                        broken: Vec::new(),
                    };
                    let focus = Some(layout.focus.into());
                    EngineLayout {
                        granted: layout.granted,
                        ..describe(&self.brief, layout.items, focus, &judged, &now)
                    }
                });
                EngineSuggestions {
                    layouts: layouts.collect(),
                    obstacle: None,
                    is_stopped: false,
                }
            }
            Err(why) => EngineSuggestions {
                layouts: Vec::new(),
                obstacle: match why {
                    NoLayout::Impossible { item, rule } => Some(to_broken((item, rule))),
                    NoLayout::NothingToMove | NoLayout::Stopped => None,
                },
                is_stopped: why == NoLayout::Stopped,
            },
        }
    }

    /// Ends `run` as soon as possible.
    #[frb(sync)]
    pub fn stop(&self) {
        self.stop.store(true, Ordering::Relaxed);
    }

    /// From 0 to 1.
    #[frb(sync, getter)]
    pub fn progress(&self) -> f64 {
        (self.done.load(Ordering::Relaxed) as f64 / ALL_STEPS as f64).min(1.0)
    }
}

/// Judges the room as it is now, followed by other arrangements of furniture in
/// the same room. All are compared with the first.
pub fn judge_layouts(
    brief: EngineBrief,
    others: Vec<Vec<EngineItem>>,
) -> Result<Vec<EngineLayout>, EngineFailure> {
    let brief = to_brief(brief, 0)?;
    let now = judge(&brief, &brief.items);
    let mut found = vec![describe(&brief, brief.items.clone(), None, &now, &now)];
    for items in others {
        let items = to_items(items)?;
        let judged = judge(&brief, &items);
        found.push(describe(&brief, items, None, &judged, &now));
    }
    Ok(found)
}

fn to_brief(brief: EngineBrief, seed: u32) -> Result<Brief, EngineFailure> {
    let room: geometry::RoomShape = brief.room.into();
    room.check()?;
    let sun = brief
        .sun
        .map(|sun| SunPath::new(sun.place.into(), sun.heading, sun.year))
        .transpose()?;
    Ok(Brief {
        room,
        doors: to_swings(&brief.doors),
        windows: indices(&brief.windows),
        items: to_items(brief.items)?,
        sun,
        wishes: Wishes::default(),
        seed: u64::from(seed),
    })
}

fn to_wishes(wishes: EngineWishes) -> Result<Wishes, EngineFailure> {
    let EngineWeights {
        ergonomics,
        movement,
        light,
        airflow,
        appearance,
    } = wishes.weights;
    let list = wishes.list.into_iter().map(|wish| {
        let item = wish.item as usize;
        let (spot, other) = (wish.spot.map(Spot::from), wish.partner.map(|o| o as usize));
        match (wish.kind, spot, other) {
            (EngineWishKind::Stay, None, None) => Ok(Wish::Stay { item }),
            (EngineWishKind::At, Some(spot), None) => Ok(Wish::At { item, spot }),
            (EngineWishKind::NotAt, Some(spot), None) => Ok(Wish::NotAt { item, spot }),
            (EngineWishKind::Near, None, Some(other)) => Ok(Wish::Near { item, other }),
            (EngineWishKind::Apart, None, Some(other)) => Ok(Wish::Apart { item, other }),
            _ => Err(EngineFailure {
                problem: EngineProblem::WrongWish,
                detail: format!("incomplete wish {wish:?}"),
            }),
        }
    });
    Ok(Wishes {
        weights: Weights {
            ergonomics,
            movement,
            light,
            airflow,
            appearance,
        },
        list: list.collect::<Result<_, _>>()?,
    })
}

fn describe(
    brief: &Brief,
    items: Vec<Item>,
    focus: Option<EngineFocus>,
    judged: &Judged,
    now: &Judged,
) -> EngineLayout {
    let changes = explain(
        (&now.scores, &now.measures),
        (&judged.scores, &judged.measures),
    );
    EngineLayout {
        spots: items.iter().map(|i| spot(brief, i).into()).collect(),
        items: from_items(items),
        focus,
        scores: judged.scores.into(),
        changes: changes
            .into_iter()
            .map(|c| EngineChange {
                aspect: c.aspect.into(),
                before: c.before,
                after: c.after,
                points: c.points,
            })
            .collect(),
        broken: judged.broken.iter().copied().map(to_broken).collect(),
        granted: Vec::new(),
    }
}

fn to_broken((item, rule): (usize, Rule)) -> EngineBroken {
    EngineBroken {
        item: item as u32,
        rule: match rule {
            Rule::Overlap => EngineRule::Overlap,
            Rule::OutsideRoom => EngineRule::OutsideRoom,
            Rule::BlocksDoor => EngineRule::BlocksDoor,
            Rule::CoversWindow => EngineRule::CoversWindow,
            Rule::NoWay => EngineRule::NoWay,
            Rule::TooTall => EngineRule::TooTall,
        },
    }
}

impl From<Scores> for EngineScores {
    fn from(s: Scores) -> Self {
        Self {
            ergonomics: s.ergonomics,
            movement: s.movement,
            light: s.light,
            airflow: s.airflow,
            appearance: s.appearance,
        }
    }
}

impl From<Focus> for EngineFocus {
    fn from(focus: Focus) -> Self {
        match focus {
            Focus::Balanced => Self::Balanced,
            Focus::Work => Self::Work,
            Focus::Open => Self::Open,
            Focus::Calm => Self::Calm,
        }
    }
}

impl From<Spot> for EngineSpot {
    fn from(spot: Spot) -> Self {
        match spot {
            Spot::Window => Self::Window,
            Spot::Corner => Self::Corner,
            Spot::Wall => Self::Wall,
            Spot::Middle => Self::Middle,
        }
    }
}

impl From<EngineSpot> for Spot {
    fn from(spot: EngineSpot) -> Self {
        match spot {
            EngineSpot::Window => Self::Window,
            EngineSpot::Corner => Self::Corner,
            EngineSpot::Wall => Self::Wall,
            EngineSpot::Middle => Self::Middle,
        }
    }
}

impl From<Aspect> for EngineAspect {
    fn from(aspect: Aspect) -> Self {
        match aspect {
            Aspect::Glare => Self::Glare,
            Aspect::WindowAngle => Self::WindowAngle,
            Aspect::ChairSpace => Self::ChairSpace,
            Aspect::ScreenDistance => Self::ScreenDistance,
            Aspect::Walkway => Self::Walkway,
            Aspect::OpenFloor => Self::OpenFloor,
            Aspect::Daylight => Self::Daylight,
            Aspect::Airflow => Self::Airflow,
            Aspect::View => Self::View,
        }
    }
}
