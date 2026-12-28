//! Suggests furniture layouts.
//!
//! Things that belong together, such as a desk, its chair and its monitor, move
//! as one [`units::Unit`]. The search tries many arrangements, keeps the hard
//! rules at every step, and improves the scores by simulated annealing. Before a
//! layout leaves this crate, the fit engine checks every item once more.

pub mod config;
mod explain;
mod grid;
mod score;
mod search;
mod shapes;
mod units;
mod wishes;

pub use explain::{Aspect, Change, Spot, explain, spot};
pub use score::{Judged, Measures, Scores, SunPath, judge};
pub use search::{ALL_STEPS, difference, suggest, suggest_with_progress};
pub use wishes::{Weights, Wish, Wishes, WrongWish, is_granted};

use furniture::{DoorSwing, Item};
use geometry::RoomShape;

/// What to arrange, and where.
#[derive(Debug, Clone)]
pub struct Brief {
    /// The room with its openings.
    pub room: RoomShape,
    /// How its doors open.
    pub doors: Vec<DoorSwing>,
    /// Which openings are windows.
    pub windows: Vec<usize>,
    /// The furniture as it stands now.
    pub items: Vec<Item>,
    /// Where the sun goes, if the place and direction of the room are known.
    pub sun: Option<SunPath>,
    /// What the user asked for.
    pub wishes: Wishes,
    /// The same seed always gives the same layouts.
    pub seed: u64,
}

/// What a layout pays most attention to.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Focus {
    /// A bit of everything.
    Balanced,
    /// A good place to work: screen, chair and daylight.
    Work,
    /// Wide ways and much free floor.
    Open,
    /// Calm to look at. For rooms without a desk.
    Calm,
}

/// One suggestion.
#[derive(Debug, Clone, PartialEq)]
pub struct Layout {
    /// The same items in the same order, in new places.
    pub items: Vec<Item>,
    /// From 0 to 100.
    pub scores: Scores,
    /// What the scores are based on.
    pub measures: Measures,
    /// What it pays most attention to.
    pub focus: Focus,
    /// For each wish, in the same order, whether it came true.
    pub granted: Vec<bool>,
}

/// Something a layout must never do.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Rule {
    /// Two things in the same place.
    Overlap,
    /// Reaches into or past a wall.
    OutsideRoom,
    /// A door cannot open, or cannot be walked through.
    BlocksDoor,
    /// Tall furniture in front of a window.
    CoversWindow,
    /// Nobody can walk there from the door.
    NoWay,
    /// Higher than the room.
    TooTall,
}

/// Why there are no suggestions.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NoLayout {
    /// There is no furniture, or all of it is locked.
    NothingToMove,
    /// This item cannot be placed without breaking this rule.
    Impossible {
        /// Position in the list of items.
        item: usize,
        /// The rule that failed most often.
        rule: Rule,
    },
    /// The caller stopped the search.
    Stopped,
}
