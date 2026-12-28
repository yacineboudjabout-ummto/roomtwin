//! Errors as Dart sees them.

use capture::ScanError;
use geometry::{OutlineError, RoomError};
use layout::WrongWish;
use reconstruct::NoRoom;

/// What is wrong, for the UI to translate.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineProblem {
    TooFewCorners,
    NotFinite,
    NoArea,
    InvalidUncertainty,
    WallTooShort,
    WallTooLong,
    WallsCross,
    CeilingOutOfRange,
    OpeningOutsideWall,
    OpeningTooTall,
    OpeningsOverlap,
    CornerHoldsOpening,
    NoSuchPart,
    ItemSizeOutOfRange,
    ScanUnfinished,
    NotEnoughSeen,
    LookHigher,
    WallsNotClosed,
    NoSuchPlace,
    WrongWish,
}

/// The problem, and an English detail for logs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EngineFailure {
    pub problem: EngineProblem,
    pub detail: String,
}

fn outline_problem(error: OutlineError) -> EngineProblem {
    match error {
        OutlineError::TooFewCorners { .. } => EngineProblem::TooFewCorners,
        OutlineError::NotFinite { .. } => EngineProblem::NotFinite,
        OutlineError::NoArea => EngineProblem::NoArea,
        OutlineError::InvalidUncertainty => EngineProblem::InvalidUncertainty,
    }
}

impl From<OutlineError> for EngineFailure {
    fn from(error: OutlineError) -> Self {
        Self {
            problem: outline_problem(error),
            detail: error.to_string(),
        }
    }
}

impl From<RoomError> for EngineFailure {
    fn from(error: RoomError) -> Self {
        let problem = match error {
            RoomError::Outline(error) => outline_problem(error),
            RoomError::WallTooShort { .. } => EngineProblem::WallTooShort,
            RoomError::WallTooLong { .. } => EngineProblem::WallTooLong,
            RoomError::WallsCross => EngineProblem::WallsCross,
            RoomError::CeilingOutOfRange => EngineProblem::CeilingOutOfRange,
            RoomError::OpeningOutsideWall { .. } => EngineProblem::OpeningOutsideWall,
            RoomError::OpeningTooTall { .. } => EngineProblem::OpeningTooTall,
            RoomError::OpeningsOverlap { .. } => EngineProblem::OpeningsOverlap,
            RoomError::CornerHoldsOpening => EngineProblem::CornerHoldsOpening,
            RoomError::NoSuchPart => EngineProblem::NoSuchPart,
        };
        Self {
            problem,
            detail: error.to_string(),
        }
    }
}

impl From<ScanError> for EngineFailure {
    fn from(error: ScanError) -> Self {
        match error {
            ScanError::Room(error) => error.into(),
            ScanError::NotClosed | ScanError::NoCeiling => Self {
                problem: EngineProblem::ScanUnfinished,
                detail: error.to_string(),
            },
        }
    }
}

impl From<NoRoom> for EngineFailure {
    fn from(error: NoRoom) -> Self {
        Self {
            problem: match error {
                NoRoom::NotEnoughSeen => EngineProblem::NotEnoughSeen,
                NoRoom::LookHigher => EngineProblem::LookHigher,
                NoRoom::NotClosed => EngineProblem::WallsNotClosed,
            },
            detail: error.to_string(),
        }
    }
}

impl From<WrongWish> for EngineFailure {
    fn from(error: WrongWish) -> Self {
        Self {
            problem: EngineProblem::WrongWish,
            detail: error.to_string(),
        }
    }
}
