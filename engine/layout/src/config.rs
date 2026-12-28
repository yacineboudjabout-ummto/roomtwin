//! Every number that decides what a good layout is, with its source.
//!
//! "Design assumption" means: no source was found or checked.

/// Narrowest way between furniture that still counts as a way. Design
/// assumption: one person can walk through without turning sideways.
pub const WALKWAY_LEAST_M: f64 = 0.55;

/// A comfortable way: 36 inches. Source: 2010 ADA Standards for Accessible
/// Design, 403.5.1, clear width of walking surfaces (915 mm).
pub const WALKWAY_GOOD_M: f64 = 0.915;

/// Behind a desk, less than this leaves no space to get up. Design assumption.
pub const CHAIR_LEAST_M: f64 = 0.6;

/// Behind a desk, enough to push a chair back and stand up: 36 inches. Source:
/// planning guides of office furniture shops, such as officefurniture2go.com.
/// No standard was found.
pub const CHAIR_GOOD_M: f64 = 0.91;

/// Eye to screen. Source: OSHA eTool Computer Workstations, Monitors: 20 to 40
/// inches (50 to 100 cm).
pub const SCREEN_NEAR_M: f64 = 0.5;
/// See [`SCREEN_NEAR_M`].
pub const SCREEN_FAR_M: f64 = 1.0;

/// A screen should be at least this many times its width away. Design
/// assumption, so that wide screens are not watched from too near.
pub const SCREEN_WIDTHS: f64 = 0.9;

/// How far eyes are behind the front edge of a desk. Design assumption.
pub const EYES_BEHIND_EDGE_M: f64 = 0.05;

/// Score lost per metre outside the good screen distance. Design assumption.
pub const SCREEN_LOSS_PER_M: f64 = 400.0;

// Light from the side, with the screen at right angles to the window, gets the
// full score. Source: OSHA eTool Computer Workstations, Workstation Environment.

/// Glare for this long a day gives no points for low glare. Design assumption.
pub const GLARE_WORST_MIN: f64 = 360.0;

/// How quickly more window makes a desk bright. Design assumption.
pub const DAYLIGHT_RATE: f64 = 12.0;

/// Free floor has nothing within this distance. Design assumption.
pub const OPEN_FLOOR_M: f64 = 0.5;

/// With this share of free floor, a room feels open. Design assumption.
pub const OPEN_GOOD: f64 = 0.45;

/// Furniture higher than this stands in the way of air. Design assumption. The
/// whole airflow score is a rule of thumb, never a simulation.
pub const AIR_BLOCKER_M: f64 = 1.0;

/// A way for air this wide is as good as an open room. Design assumption.
pub const AIR_GOOD_M: f64 = 2.0;

/// Furniture higher than this blocks the view from the door. Design assumption.
pub const VIEW_BLOCKER_M: f64 = 0.9;

/// Between a sofa and its table. Design assumption.
pub const SOFA_TABLE_M: f64 = 0.4;

/// Two layouts closer than this are variations of one. 0 is the same, 1 means
/// everything moved far. Design assumption.
pub const DIFFERENT: f64 = 0.4;

/// Something that moved this far is somewhere else. Design assumption.
pub const FAR_M: f64 = 2.0;

/// A desk either touches a wall or leaves at least this much, enough to walk or
/// to put something. Less is wasted floor. Design assumption.
pub const WASTED_GAP_M: f64 = 0.55;

/// Kept free around everything, for skirting boards and uneven walls. Design
/// assumption.
pub const GAP_M: f64 = 0.01;

/// Someone who uses furniture stands within this distance of it. Design
/// assumption.
pub const REACH_M: f64 = 0.55;

/// A change smaller than this many points is not worth a sentence. Design
/// assumption.
pub const WORTH_TELLING: f64 = 3.0;

/// Two things with less floor than this between them are close together. Design
/// assumption.
pub const NEAR_M: f64 = 0.6;

/// Two things with at least this much floor between them are well apart. Design
/// assumption.
pub const APART_M: f64 = 1.5;

/// Points lost for a wish that did not come true. More than any score can win
/// back, less than a way that is shut. Design assumption.
pub const WISH: f64 = 60.0;

/// Size of the squares in which ways are searched, in metres.
pub(crate) const CELL_M: f64 = 0.1;

/// Steps of one search. More is better but slower. There are
/// [`RESTARTS`] searches for each of three layouts.
pub(crate) const STEPS: usize = 900;
pub(crate) const RESTARTS: usize = 4;
