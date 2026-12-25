use std::fmt;

use glam::DVec2;

use crate::outline::{OutlineError, Winding, winding};

/// Outside these limits a size is almost certainly a typing mistake.
const WALL_M: std::ops::RangeInclusive<f64> = 0.1..=50.0;
const CEILING_M: std::ops::RangeInclusive<f64> = 1.5..=10.0;

/// Walls that do not share a corner must stay at least this far apart.
const MIN_GAP_M: f64 = 1e-3;

/// Slack for floating point error when comparing lengths.
const EPS: f64 = 1e-9;

/// A door, window or passage in a wall. Lengths are metres.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct WallOpening {
    /// Wall `i` runs from corner `i` to the next one.
    pub wall: usize,
    /// Distance from the wall's first corner to the near edge.
    pub offset: f64,
    /// Size along the wall.
    pub width: f64,
    /// Size upwards.
    pub height: f64,
    /// Height of the lower edge above the floor.
    pub sill: f64,
}

/// The measurable part of a room. Corners run counter-clockwise.
#[derive(Debug, Clone, PartialEq)]
pub struct RoomShape {
    /// Floor corners in order.
    pub corners: Vec<DVec2>,
    /// Floor to ceiling, in metres.
    pub ceiling_height: f64,
    /// Edits keep the order, so an opening can be followed by its position.
    pub openings: Vec<WallOpening>,
}

/// Why a room or an edit is refused.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RoomError {
    /// The corners do not form a floor.
    Outline(OutlineError),
    /// A wall is under 10 cm.
    WallTooShort {
        /// The wall.
        wall: usize,
    },
    /// A wall is over 50 m.
    WallTooLong {
        /// The wall.
        wall: usize,
    },
    /// The outline crosses or touches itself, or runs the wrong way round.
    WallsCross,
    /// The ceiling is lower than 1.5 m or higher than 10 m.
    CeilingOutOfRange,
    /// An opening does not fit on its wall.
    OpeningOutsideWall {
        /// The opening.
        opening: usize,
    },
    /// An opening reaches above the ceiling.
    OpeningTooTall {
        /// The opening.
        opening: usize,
    },
    /// Two openings cover the same piece of wall.
    OpeningsOverlap {
        /// The earlier opening.
        first: usize,
        /// The later opening.
        second: usize,
    },
    /// The corner cannot change while an opening is in the way.
    CornerHoldsOpening,
    /// The wall or corner does not exist.
    NoSuchPart,
}

impl fmt::Display for RoomError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Outline(error) => error.fmt(f),
            Self::WallTooShort { wall } => write!(f, "wall {wall} is shorter than 10 cm"),
            Self::WallTooLong { wall } => write!(f, "wall {wall} is longer than 50 m"),
            Self::WallsCross => write!(f, "the walls cross each other"),
            Self::CeilingOutOfRange => write!(f, "the ceiling is not between 1.5 m and 10 m"),
            Self::OpeningOutsideWall { opening } => {
                write!(f, "opening {opening} does not fit on its wall")
            }
            Self::OpeningTooTall { opening } => {
                write!(f, "opening {opening} is higher than the ceiling")
            }
            Self::OpeningsOverlap { first, second } => {
                write!(f, "openings {first} and {second} overlap")
            }
            Self::CornerHoldsOpening => write!(f, "an opening is in the way of this corner"),
            Self::NoSuchPart => write!(f, "there is no such wall or corner"),
        }
    }
}

impl std::error::Error for RoomError {}

impl From<OutlineError> for RoomError {
    fn from(error: OutlineError) -> Self {
        Self::Outline(error)
    }
}

impl RoomShape {
    /// A rectangle with one corner at the origin.
    pub fn rectangle(width: f64, depth: f64, ceiling_height: f64) -> Self {
        Self::from_corners(
            &[(0.0, 0.0), (width, 0.0), (width, depth), (0.0, depth)],
            ceiling_height,
        )
    }

    /// A rectangle with a smaller rectangle cut from one corner.
    pub fn l_shape(
        width: f64,
        depth: f64,
        cut_width: f64,
        cut_depth: f64,
        ceiling_height: f64,
    ) -> Self {
        let (x, z) = (width - cut_width, depth - cut_depth);
        Self::from_corners(
            &[
                (0.0, 0.0),
                (width, 0.0),
                (width, z),
                (x, z),
                (x, depth),
                (0.0, depth),
            ],
            ceiling_height,
        )
    }

    fn from_corners(corners: &[(f64, f64)], ceiling_height: f64) -> Self {
        Self {
            corners: corners.iter().map(|&(x, z)| DVec2::new(x, z)).collect(),
            ceiling_height,
            openings: Vec::new(),
        }
    }

    /// First and last point of a wall.
    pub fn wall(&self, index: usize) -> (DVec2, DVec2) {
        let next = (index + 1) % self.corners.len();
        (self.corners[index], self.corners[next])
    }

    /// Direction into the room, at right angles to a wall.
    pub fn wall_inwards(&self, index: usize) -> DVec2 {
        let (a, b) = self.wall(index);
        (b - a).normalize_or_zero().perp()
    }

    /// Is the point on the floor of the room?
    pub fn contains(&self, p: DVec2) -> bool {
        let crossings = (0..self.corners.len())
            .filter(|&i| {
                let (a, b) = self.wall(i);
                (a.y > p.y) != (b.y > p.y) && p.x < a.x + (b.x - a.x) * (p.y - a.y) / (b.y - a.y)
            })
            .count();
        crossings % 2 == 1
    }

    /// The wall closest to a point, and how far away it is.
    pub fn nearest_wall(&self, p: DVec2) -> (usize, f64) {
        (0..self.corners.len())
            .map(|i| (i, point_segment_distance(p, self.wall(i))))
            .min_by(|a, b| a.1.total_cmp(&b.1))
            .unwrap_or((0, f64::INFINITY))
    }

    /// Length of a wall in metres.
    pub fn wall_length(&self, index: usize) -> f64 {
        let (a, b) = self.wall(index);
        a.distance(b)
    }

    /// Is this a room that can exist?
    pub fn check(&self) -> Result<(), RoomError> {
        // Validates corner count and coordinates before anything else uses them.
        let direction = winding(&self.corners)?;
        for wall in 0..self.corners.len() {
            let length = self.wall_length(wall);
            if length < WALL_M.start() - EPS {
                return Err(RoomError::WallTooShort { wall });
            }
            if length > WALL_M.end() + EPS {
                return Err(RoomError::WallTooLong { wall });
            }
        }
        if !CEILING_M.contains(&self.ceiling_height) {
            return Err(RoomError::CeilingOutOfRange);
        }
        if direction == Winding::Clockwise || self.crosses_itself() {
            return Err(RoomError::WallsCross);
        }
        self.check_openings()
    }

    fn crosses_itself(&self) -> bool {
        let count = self.corners.len();
        let folds_back = (0..count).any(|i| {
            let (a, b) = self.wall(i);
            let (_, c) = self.wall((i + 1) % count);
            let (u, v) = ((b - a).normalize(), (c - b).normalize());
            u.perp_dot(v).abs() < 1e-6 && u.dot(v) < 0.0
        });
        let too_close = (0..count).any(|i| {
            (i + 2..count)
                .filter(|&j| (j + 1) % count != i)
                .any(|j| segment_distance(self.wall(i), self.wall(j)) < MIN_GAP_M)
        });
        folds_back || too_close
    }

    fn check_openings(&self) -> Result<(), RoomError> {
        for (index, o) in self.openings.iter().enumerate() {
            let sizes = [o.offset, o.width, o.height, o.sill];
            let fits = o.wall < self.corners.len()
                && sizes.iter().all(|s| s.is_finite())
                && o.width > 0.0
                && o.height > 0.0
                && o.offset >= -EPS
                && o.offset + o.width <= self.wall_length(o.wall) + EPS;
            if !fits {
                return Err(RoomError::OpeningOutsideWall { opening: index });
            }
            if o.sill < 0.0 || o.sill + o.height > self.ceiling_height + EPS {
                return Err(RoomError::OpeningTooTall { opening: index });
            }
            let overlapping = self.openings[..index].iter().position(|other| {
                other.wall == o.wall
                    && other.offset + other.width > o.offset + EPS
                    && o.offset + o.width > other.offset + EPS
                    && other.sill + other.height > o.sill + EPS
                    && o.sill + o.height > other.sill + EPS
            });
            if let Some(first) = overlapping {
                return Err(RoomError::OpeningsOverlap {
                    first,
                    second: index,
                });
            }
        }
        Ok(())
    }

    fn has_part(&self, index: usize) -> Result<(), RoomError> {
        if index < self.corners.len() {
            Ok(())
        } else {
            Err(RoomError::NoSuchPart)
        }
    }

    /// Moves one corner.
    pub fn with_corner_moved(&self, corner: usize, to: DVec2) -> Result<Self, RoomError> {
        self.has_part(corner)?;
        let mut corners = self.corners.clone();
        corners[corner] = to;
        self.with_corners(corners)
    }

    /// Gives a wall an exact length by sliding the next wall along it, so
    /// right angles stay right angles.
    pub fn with_wall_length(&self, wall: usize, length: f64) -> Result<Self, RoomError> {
        self.has_part(wall)?;
        let (a, b) = self.wall(wall);
        let count = self.corners.len();
        let mut corners = self.corners.clone();
        let end = a + (b - a).normalize_or_zero() * length;
        corners[(wall + 1) % count] = end;
        corners[(wall + 2) % count] += end - b;
        self.with_corners(corners)
    }

    /// Splits a wall in two at `offset` from its first corner.
    pub fn with_corner_added(&self, wall: usize, offset: f64) -> Result<Self, RoomError> {
        self.has_part(wall)?;
        let (a, b) = self.wall(wall);
        let mut next = self.clone();
        next.corners
            .insert(wall + 1, a + (b - a).normalize_or_zero() * offset);
        for o in &mut next.openings {
            if o.wall > wall {
                o.wall += 1;
            } else if o.wall == wall && o.offset >= offset {
                o.wall += 1;
                o.offset -= offset;
            } else if o.wall == wall && o.offset + o.width > offset {
                return Err(RoomError::CornerHoldsOpening);
            }
        }
        next.check()?;
        Ok(next)
    }

    /// Removes a corner and joins its two walls.
    pub fn with_corner_removed(&self, corner: usize) -> Result<Self, RoomError> {
        self.has_part(corner)?;
        let before = (corner + self.corners.len() - 1) % self.corners.len();
        let mut next = self.clone();
        next.corners.remove(corner);
        for o in &mut next.openings {
            if o.wall == corner || o.wall == before {
                return Err(RoomError::CornerHoldsOpening);
            }
            if o.wall > corner {
                o.wall -= 1;
            }
        }
        next.check()?;
        Ok(next)
    }

    /// Replaces the corners. Each opening keeps its place in the world, or
    /// slides along its wall to the nearest place that exists.
    fn with_corners(&self, corners: Vec<DVec2>) -> Result<Self, RoomError> {
        let mut next = Self {
            corners,
            ceiling_height: self.ceiling_height,
            openings: Vec::new(),
        };
        next.check()?;
        for (index, o) in self.openings.iter().enumerate() {
            let (old_start, old_end) = self.wall(o.wall);
            let (start, end) = next.wall(o.wall);
            let place = old_start + (old_end - old_start).normalize_or_zero() * o.offset;
            let room = start.distance(end) - o.width;
            if room < -EPS {
                return Err(RoomError::OpeningOutsideWall { opening: index });
            }
            let offset = (place - start).dot((end - start).normalize_or_zero());
            next.openings.push(WallOpening {
                offset: offset.clamp(0.0, room.max(0.0)),
                ..*o
            });
        }
        next.check()?;
        Ok(next)
    }
}

/// Where a dragged corner should land.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Snap {
    /// The adjusted position.
    pub position: DVec2,
    /// True when it lined up with a neighbouring corner.
    pub aligned: bool,
}

/// Lines a dragged corner up with its neighbours when it is within `tolerance`
/// metres, so walls end up square. Otherwise rounds to whole centimetres.
pub fn snap_corner(
    shape: &RoomShape,
    corner: usize,
    to: DVec2,
    tolerance: f64,
) -> Result<Snap, RoomError> {
    shape.has_part(corner)?;
    let count = shape.corners.len();
    let neighbours = [
        shape.corners[(corner + count - 1) % count],
        shape.corners[(corner + 1) % count],
    ];
    let align = |value: f64, options: [f64; 2]| {
        options
            .into_iter()
            .filter(|o| (o - value).abs() <= tolerance)
            .min_by(|a, b| (a - value).abs().total_cmp(&(b - value).abs()))
    };
    let x = align(to.x, neighbours.map(|n| n.x));
    let z = align(to.y, neighbours.map(|n| n.y));
    let centimetres = |v: f64| (v * 100.0).round() / 100.0;
    Ok(Snap {
        position: DVec2::new(
            x.unwrap_or_else(|| centimetres(to.x)),
            z.unwrap_or_else(|| centimetres(to.y)),
        ),
        aligned: x.is_some() || z.is_some(),
    })
}

fn point_segment_distance(p: DVec2, (a, b): (DVec2, DVec2)) -> f64 {
    let along = b - a;
    let t = ((p - a).dot(along) / along.length_squared()).clamp(0.0, 1.0);
    p.distance(a + along * t)
}

fn segment_distance(s: (DVec2, DVec2), t: (DVec2, DVec2)) -> f64 {
    let side = |(a, b): (DVec2, DVec2), p: DVec2| (b - a).perp_dot(p - a);
    let cross = side(s, t.0) * side(s, t.1) < 0.0 && side(t, s.0) * side(t, s.1) < 0.0;
    if cross {
        return 0.0;
    }
    point_segment_distance(s.0, t)
        .min(point_segment_distance(s.1, t))
        .min(point_segment_distance(t.0, s))
        .min(point_segment_distance(t.1, s))
}
