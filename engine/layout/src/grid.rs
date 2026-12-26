use std::{cmp::Ordering, collections::BinaryHeap, f64::consts::SQRT_2};

use geometry::RoomShape;
use glam::DVec2;

use crate::{config::CELL_M, shapes::Block};

/// Clearances are whole centimetres, rounded down, up to this. More makes no
/// difference to any score.
const MOST_CM: u8 = 100;

/// The floor in small squares, to look for ways. The outermost squares are
/// never floor, so every floor square has eight neighbours.
#[derive(Debug, Clone)]
pub(crate) struct Grid {
    low: DVec2,
    across: usize,
    down: usize,
    /// From the middle of each square to the nearest wall. Zero outside.
    walls: Vec<f32>,
}

/// Distance from the middle of each square to something, in metres.
pub(crate) type Field = Vec<f32>;

#[derive(PartialEq)]
struct Step {
    /// Length so far, and what is left at least.
    cost: f64,
    cell: usize,
}

impl Eq for Step {}

impl Ord for Step {
    fn cmp(&self, other: &Self) -> Ordering {
        // The shortest first. Equal ones in a fixed order.
        other
            .cost
            .total_cmp(&self.cost)
            .then(other.cell.cmp(&self.cell))
    }
}

impl PartialOrd for Step {
    fn partial_cmp(&self, other: &Self) -> Option<Ordering> {
        Some(self.cmp(other))
    }
}

impl Grid {
    pub(crate) fn new(room: &RoomShape) -> Self {
        let first = room.corners[0];
        let low = room.corners.iter().fold(first, |a, b| a.min(*b));
        let high = room.corners.iter().fold(first, |a, b| a.max(*b));
        let size = ((high - low) / CELL_M).ceil();
        let (across, down) = (size.x.max(1.0) as usize + 2, size.y.max(1.0) as usize + 2);
        let mut grid = Self {
            low: low - CELL_M,
            across,
            down,
            walls: Vec::new(),
        };
        grid.walls = (0..across * down)
            .map(|cell| {
                let (i, j) = (cell % across, cell / across);
                let is_edge = i == 0 || j == 0 || i == across - 1 || j == down - 1;
                let p = grid.middle(cell);
                if !is_edge && room.contains(p) {
                    room.nearest_wall(p).1 as f32
                } else {
                    0.0
                }
            })
            .collect();
        grid
    }

    pub(crate) fn len(&self) -> usize {
        self.across * self.down
    }

    pub(crate) fn middle(&self, cell: usize) -> DVec2 {
        let (i, j) = (cell % self.across, cell / self.across);
        self.low + DVec2::new(i as f64 + 0.5, j as f64 + 0.5) * CELL_M
    }

    pub(crate) fn is_floor(&self, cell: usize) -> bool {
        self.walls[cell] > 0.0
    }

    /// Squares of the floor.
    pub(crate) fn floor(&self) -> impl Iterator<Item = usize> {
        (0..self.len()).filter(|&c| self.is_floor(c))
    }

    /// Distance to the nearest block, wherever walls are.
    pub(crate) fn field<'a>(&self, blocks: impl Iterator<Item = &'a Block>) -> Field {
        let mut field = vec![f32::INFINITY; self.len()];
        for block in blocks {
            let z = -block.x.perp();
            let from = self.middle(0) - block.centre;
            for (j, row) in field.chunks_exact_mut(self.across).enumerate() {
                let start = from + DVec2::new(0.0, j as f64 * CELL_M);
                let (x, y) = (start.dot(block.x) as f32, start.dot(z) as f32);
                let (dx, dy) = ((block.x.x * CELL_M) as f32, (z.x * CELL_M) as f32);
                let (hx, hy) = (block.half.x as f32, block.half.y as f32);
                for (i, slot) in row.iter_mut().enumerate() {
                    let along = i as f32;
                    let a = ((x + dx * along).abs() - hx).max(0.0);
                    let b = ((y + dy * along).abs() - hy).max(0.0);
                    *slot = slot.min((a * a + b * b).sqrt());
                }
            }
        }
        field
    }

    /// The nearest of several.
    pub(crate) fn nearest<'a>(&self, fields: impl Iterator<Item = &'a Field>) -> Field {
        let mut all = vec![f32::INFINITY; self.len()];
        for field in fields {
            for (slot, d) in all.iter_mut().zip(field) {
                *slot = slot.min(*d);
            }
        }
        all
    }

    /// Whole centimetres to the nearest wall or thing. Zero outside.
    pub(crate) fn clearance(&self, field: &Field) -> Vec<u8> {
        let pairs = self.walls.iter().zip(field);
        pairs
            .map(|(wall, d)| (wall.min(*d) * 100.0 + 1e-3).min(f32::from(MOST_CM)) as u8)
            .collect()
    }

    /// Floor within a distance of a point.
    pub(crate) fn near(&self, p: DVec2, within: f64) -> Vec<usize> {
        self.floor()
            .filter(|&c| self.middle(c).distance(p) <= within)
            .collect()
    }

    /// To the eight squares around one, and their distance.
    fn neighbours(&self) -> [(isize, f64); 8] {
        let row = self.across as isize;
        let far = SQRT_2 * CELL_M;
        [
            (-1, CELL_M),
            (1, CELL_M),
            (-row, CELL_M),
            (row, CELL_M),
            (-row - 1, far),
            (-row + 1, far),
            (row - 1, far),
            (row + 1, far),
        ]
    }

    /// For each square, the narrowest clearance on the widest way from any of
    /// the starts. Zero where no way leads.
    pub(crate) fn widest(&self, clearance: &[u8], starts: &[usize]) -> Vec<u8> {
        let around = self.neighbours();
        let mut best = vec![0_u8; self.len()];
        // Squares waiting to be left, sorted by how wide the way to them is.
        let mut waiting: Vec<Vec<usize>> = vec![Vec::new(); usize::from(MOST_CM) + 1];
        for &cell in starts {
            if clearance[cell] > best[cell] {
                best[cell] = clearance[cell];
                waiting[usize::from(clearance[cell])].push(cell);
            }
        }
        for width in (1..=MOST_CM).rev() {
            while let Some(cell) = waiting[usize::from(width)].pop() {
                if best[cell] != width {
                    continue;
                }
                for (step, _) in around {
                    let next = cell.wrapping_add_signed(step);
                    let through = width.min(clearance[next]);
                    if through > best[next] {
                        best[next] = through;
                        waiting[usize::from(through)].push(next);
                    }
                }
            }
        }
        best
    }

    /// Length of the shortest way between two points, with some clearance.
    pub(crate) fn shortest(&self, clearance: &[u8], from: DVec2, to: DVec2) -> Option<f64> {
        let is_open = |c: usize| clearance[c] > 5;
        let near = |p: DVec2| {
            let away = |c: usize| self.middle(c).distance_squared(p);
            self.floor()
                .filter(|&c| is_open(c) && away(c) < 0.36)
                .min_by(|&a, &b| away(a).total_cmp(&away(b)))
        };
        let (start, goal) = (near(from)?, near(to)?);
        let left = |cell: usize| {
            let i = (cell % self.across).abs_diff(goal % self.across) as f64;
            let j = (cell / self.across).abs_diff(goal / self.across) as f64;
            (i.max(j) + (SQRT_2 - 1.0) * i.min(j)) * CELL_M
        };
        let around = self.neighbours();
        let mut length = vec![f64::INFINITY; self.len()];
        length[start] = 0.0;
        let mut queue = BinaryHeap::from([Step {
            cost: left(start),
            cell: start,
        }]);
        while let Some(Step { cost, cell }) = queue.pop() {
            if cell == goal {
                return Some(length[cell]);
            }
            if cost > length[cell] + left(cell) + 1e-9 {
                continue;
            }
            for (step, far) in around {
                let next = cell.wrapping_add_signed(step);
                let total = length[cell] + far;
                if is_open(next) && total < length[next] - 1e-9 {
                    length[next] = total;
                    queue.push(Step {
                        cost: total + left(next),
                        cell: next,
                    });
                }
            }
        }
        None
    }
}
