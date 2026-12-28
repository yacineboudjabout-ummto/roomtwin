//! What a user asked for, as numbers and simple facts the search can use. It
//! holds no positions: only the search decides where things stand.

use std::fmt;

use furniture::Item;

use crate::{
    Brief, Spot, config,
    explain::{is_at_window, walls_touched},
    shapes::blocks,
};

/// How much each score matters, compared with usual. 1 changes nothing.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Weights {
    /// Screen distance, space for the chair, light from the side.
    pub ergonomics: f64,
    /// Wide ways and open floor.
    pub movement: f64,
    /// Daylight and little glare.
    pub light: f64,
    /// A way for air.
    pub airflow: f64,
    /// Straight, balanced, and calm to look at.
    pub appearance: f64,
}

impl Weights {
    /// Nothing can be switched off altogether.
    pub const LEAST: f64 = 0.25;
    /// See [`Weights::LEAST`].
    pub const MOST: f64 = 4.0;

    pub(crate) fn all(&self) -> [f64; 5] {
        [
            self.ergonomics,
            self.movement,
            self.light,
            self.airflow,
            self.appearance,
        ]
    }
}

impl Default for Weights {
    fn default() -> Self {
        Self {
            ergonomics: 1.0,
            movement: 1.0,
            light: 1.0,
            airflow: 1.0,
            appearance: 1.0,
        }
    }
}

/// One thing a layout should do. Items are positions in the list of the brief.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Wish {
    /// Stays exactly where it is, with everything that belongs to it.
    Stay {
        /// Which item.
        item: usize,
    },
    /// Stands at such a place.
    At {
        /// Which item.
        item: usize,
        /// Where.
        spot: Spot,
    },
    /// Does not stand at such a place.
    NotAt {
        /// Which item.
        item: usize,
        /// Where not.
        spot: Spot,
    },
    /// The two stand close together.
    Near {
        /// Which item.
        item: usize,
        /// Close to this one.
        other: usize,
    },
    /// The two stand well apart.
    Apart {
        /// Which item.
        item: usize,
        /// Far from this one.
        other: usize,
    },
}

/// Everything a user asked for. By default nothing.
#[derive(Debug, Clone, PartialEq, Default)]
pub struct Wishes {
    /// What matters more or less than usual.
    pub weights: Weights,
    /// Facts that should be so. Rules always come first.
    pub list: Vec<Wish>,
}

/// Why wishes were refused.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum WrongWish {
    /// There is no item with this number.
    NoSuchItem(usize),
    /// An item cannot be near itself.
    ItemWithItself(usize),
    /// More than [`Wishes::MOST`].
    TooMany(usize),
    /// Outside [`Weights::LEAST`] and [`Weights::MOST`], or not a number.
    WeightOutOfRange(f64),
}

impl fmt::Display for WrongWish {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::NoSuchItem(i) => write!(f, "there is no item {i}"),
            Self::ItemWithItself(i) => write!(f, "item {i} is compared with itself"),
            Self::TooMany(n) => write!(f, "{n} wishes are more than {}", Wishes::MOST),
            Self::WeightOutOfRange(w) => write!(f, "weight {w} is out of range"),
        }
    }
}

impl std::error::Error for WrongWish {}

impl Wishes {
    /// How many there may be.
    pub const MOST: usize = 12;

    /// Whether they make sense for this many items.
    pub fn check(&self, items: usize) -> Result<(), WrongWish> {
        let good = Weights::LEAST..=Weights::MOST;
        if let Some(&wrong) = self.weights.all().iter().find(|w| !good.contains(w)) {
            return Err(WrongWish::WeightOutOfRange(wrong));
        }
        if self.list.len() > Self::MOST {
            return Err(WrongWish::TooMany(self.list.len()));
        }
        for wish in &self.list {
            let (item, other) = match *wish {
                Wish::Stay { item } | Wish::At { item, .. } | Wish::NotAt { item, .. } => {
                    (item, None)
                }
                Wish::Near { item, other } | Wish::Apart { item, other } => (item, Some(other)),
            };
            if let Some(missing) = [Some(item), other]
                .into_iter()
                .flatten()
                .find(|&i| i >= items)
            {
                return Err(WrongWish::NoSuchItem(missing));
            }
            if other == Some(item) {
                return Err(WrongWish::ItemWithItself(item));
            }
        }
        Ok(())
    }
}

/// Whether an arrangement does what was asked.
pub fn is_granted(brief: &Brief, items: &[Item], wish: Wish) -> bool {
    missing(brief, items, wish) <= 0.0
}

/// How far an arrangement is from what was asked: 0 when it is so, up to 1.
pub(crate) fn missing(brief: &Brief, items: &[Item], wish: Wish) -> f64 {
    let unless = |is_so: bool| if is_so { 0.0 } else { 1.0 };
    match wish {
        Wish::Stay { item } => {
            let (was, is) = (&brief.items[item], &items[item]);
            unless(was.position == is.position && was.rotation == is.rotation)
        }
        Wish::At { item, spot } => unless(stands_at(brief, &items[item], spot)),
        Wish::NotAt { item, spot } => unless(!stands_at(brief, &items[item], spot)),
        Wish::Near { item, other } => {
            let over = gap(&items[item], &items[other]) - config::NEAR_M;
            if over <= 0.0 {
                0.0
            } else {
                // Closer is better, so that the search finds its way.
                (0.5 + over / config::FAR_M / 2.0).min(1.0)
            }
        }
        Wish::Apart { item, other } => {
            let short = config::APART_M - gap(&items[item], &items[other]);
            if short <= 0.0 {
                0.0
            } else {
                (0.5 + short / config::APART_M / 2.0).min(1.0)
            }
        }
    }
}

/// Unlike [`crate::spot`], which gives one name, a desk in a corner under a
/// window is at the window, in the corner and at the wall.
fn stands_at(brief: &Brief, item: &Item, spot: Spot) -> bool {
    match spot {
        Spot::Window => is_at_window(brief, item),
        Spot::Corner => walls_touched(brief, item) >= 2,
        Spot::Wall => walls_touched(brief, item) >= 1,
        Spot::Middle => walls_touched(brief, item) == 0,
    }
}

/// The floor between two items.
fn gap(a: &Item, b: &Item) -> f64 {
    let (a, b) = (blocks(a), blocks(b));
    a.iter()
        .flat_map(|a| b.iter().map(move |b| a.gap(b)))
        .fold(f64::INFINITY, f64::min)
}
