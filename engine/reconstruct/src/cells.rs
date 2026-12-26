//! Lines cut the floor into areas. Each area is inside or outside the room.

use std::collections::{HashMap, VecDeque};

use glam::DVec2;

use crate::{lines::Line, map::FREE_M};

/// Cost of a border without a wall, compared with one square metre of wrongly
/// judged floor.
const OPEN_BORDER: f64 = 0.25;

/// Cost of a border where a wall was seen.
const WALL_BORDER: f64 = 0.02;

/// How much an area that was not looked through speaks against being inside.
///
/// Nearly all of a room is looked through. Of the space behind an open door,
/// only a wedge is.
const UNSEEN: f64 = 1.5;

/// A piece of floor with straight edges, counter-clockwise.
struct Cell {
    /// Indices of shared corners.
    corners: Vec<usize>,
    /// For each edge, the line it lies on. None at the outer edge of the world.
    edges: Vec<Option<usize>>,
}

/// One side of the room: the line it lies on, and where it starts.
#[derive(Debug, Clone, Copy)]
pub(crate) struct Side {
    pub(crate) line: usize,
    pub(crate) from: DVec2,
}

struct Floor {
    points: Vec<DVec2>,
    cells: Vec<Cell>,
}

impl Floor {
    fn new(low: DVec2, high: DVec2) -> Self {
        Self {
            points: vec![
                low,
                DVec2::new(high.x, low.y),
                high,
                DVec2::new(low.x, high.y),
            ],
            cells: vec![Cell {
                corners: vec![0, 1, 2, 3],
                edges: vec![None; 4],
            }],
        }
    }

    /// Cuts every cell the line passes through. Corners on the line are shared,
    /// so neighbours always have exactly the same edge.
    fn cut(&mut self, line: &Line, index: usize) {
        const ON: f64 = 1e-7;
        let mut crossings: HashMap<(usize, usize), usize> = HashMap::new();
        for cell in std::mem::take(&mut self.cells) {
            let n = cell.corners.len();
            let mut left = (Vec::new(), Vec::new());
            let mut right = (Vec::new(), Vec::new());
            for i in 0..n {
                let (a, b) = (cell.corners[i], cell.corners[(i + 1) % n]);
                let edge = cell.edges[i];
                let (sa, sb) = (line.side(self.points[a]), line.side(self.points[b]));
                if sa >= -ON {
                    left.0.push(a);
                    // Leaving to the other side: the next edge is the cut.
                    left.1.push(if sa <= ON && sb < -ON {
                        Some(index)
                    } else {
                        edge
                    });
                }
                if sa <= ON {
                    right.0.push(a);
                    right.1.push(if sa >= -ON && sb > ON {
                        Some(index)
                    } else {
                        edge
                    });
                }
                if (sa > ON && sb < -ON) || (sa < -ON && sb > ON) {
                    let key = (a.min(b), a.max(b));
                    let points = &mut self.points;
                    let c = *crossings.entry(key).or_insert_with(|| {
                        let (p, q) = (points[key.0], points[key.1]);
                        let (sp, sq) = (line.side(p), line.side(q));
                        points.push(p + (q - p) * (sp / (sp - sq)));
                        points.len() - 1
                    });
                    left.0.push(c);
                    right.0.push(c);
                    left.1.push(if sb < 0.0 { Some(index) } else { edge });
                    right.1.push(if sb > 0.0 { Some(index) } else { edge });
                }
            }
            let is_cut = [&left.0, &right.0]
                .iter()
                .all(|c| c.len() >= 3 && c.iter().any(|&p| line.side(self.points[p]).abs() > ON));
            if is_cut {
                for (corners, edges) in [left, right] {
                    self.cells.push(Cell { corners, edges });
                }
            } else {
                self.cells.push(cell);
            }
        }
    }

    fn area(&self, cell: &Cell) -> f64 {
        let first = self.points[cell.corners[0]];
        cell.corners[1..]
            .windows(2)
            .map(|w| (self.points[w[0]] - first).perp_dot(self.points[w[1]] - first))
            .sum::<f64>()
            / 2.0
    }

    fn contains(&self, cell: &Cell, p: DVec2) -> bool {
        let n = cell.corners.len();
        (0..n).all(|i| {
            let (a, b) = (
                self.points[cell.corners[i]],
                self.points[cell.corners[(i + 1) % n]],
            );
            (b - a).perp_dot(p - a) >= 0.0
        })
    }
}

/// The outline of the room, counter-clockwise. Empty when there is none.
pub(crate) fn outline(lines: &[Line], free: &[DVec2], path: &[DVec2]) -> Vec<Side> {
    let Some(&first) = free.first() else {
        return Vec::new();
    };
    let (mut low, mut high) = (first, first);
    for p in free {
        low = low.min(*p);
        high = high.max(*p);
    }
    let mut floor = Floor::new(low - 1.0, high + 1.0);
    for (index, line) in lines.iter().enumerate() {
        floor.cut(line, index);
    }
    let count = floor.cells.len();
    let mut seen = vec![0.0; count];
    for p in free {
        if let Some(i) = floor.cells.iter().position(|c| floor.contains(c, *p)) {
            seen[i] += FREE_M * FREE_M;
        }
    }
    let inside = divide(&floor, lines, &seen);
    let room = reachable(&floor, &inside, path);
    trace(&floor, &room)
}

/// Edges with the cell on their left.
fn edge_owners(floor: &Floor) -> HashMap<(usize, usize), usize> {
    let mut owners = HashMap::new();
    for (i, cell) in floor.cells.iter().enumerate() {
        let n = cell.corners.len();
        for e in 0..n {
            owners.insert((cell.corners[e], cell.corners[(e + 1) % n]), i);
        }
    }
    owners
}

/// Finds the cheapest division into inside and outside, exactly, as a minimum
/// cut between a source (inside) and a sink (outside).
fn divide(floor: &Floor, lines: &[Line], seen: &[f64]) -> Vec<bool> {
    let count = floor.cells.len();
    let (source, sink) = (count, count + 1);
    let mut network = Network::new(count + 2);
    let owners = edge_owners(floor);
    for (i, cell) in floor.cells.iter().enumerate() {
        let area = floor.area(cell).max(1e-9);
        let share = (seen[i] / area).min(1.0);
        network.join(source, i, area * share, 0.0);
        let at_the_edge = cell.edges.iter().any(Option::is_none);
        let unseen = if at_the_edge {
            1e6
        } else {
            UNSEEN * area * (1.0 - share)
        };
        network.join(i, sink, unseen, 0.0);
        let n = cell.corners.len();
        for e in 0..n {
            let (a, b) = (cell.corners[e], cell.corners[(e + 1) % n]);
            let (Some(line), Some(&other)) = (cell.edges[e], owners.get(&(b, a))) else {
                continue;
            };
            if other > i {
                let (a, b) = (floor.points[a], floor.points[b]);
                let line = &lines[line];
                let wall = line.seen_between(line.place(a), line.place(b));
                let cost = WALL_BORDER * wall + OPEN_BORDER * (a.distance(b) - wall).max(0.0);
                network.join(i, other, cost, cost);
            }
        }
    }
    network.source_side(source, sink)
}

/// The connected inside cells where the camera spent most of its time.
fn reachable(floor: &Floor, inside: &[bool], path: &[DVec2]) -> Vec<bool> {
    let owners = edge_owners(floor);
    let mut group = vec![usize::MAX; inside.len()];
    let mut groups = 0;
    for start in 0..inside.len() {
        if !inside[start] || group[start] != usize::MAX {
            continue;
        }
        let mut queue = VecDeque::from([start]);
        group[start] = groups;
        while let Some(i) = queue.pop_front() {
            let corners = &floor.cells[i].corners;
            for e in 0..corners.len() {
                let edge = (corners[(e + 1) % corners.len()], corners[e]);
                if let Some(&next) = owners.get(&edge)
                    && inside[next]
                    && group[next] == usize::MAX
                {
                    group[next] = groups;
                    queue.push_back(next);
                }
            }
        }
        groups += 1;
    }
    let mut visits = vec![0; groups];
    for p in path {
        if let Some(i) = floor.cells.iter().position(|c| floor.contains(c, *p))
            && inside[i]
        {
            visits[group[i]] += 1;
        }
    }
    let home = (0..groups).max_by_key(|&g| visits[g]);
    group
        .iter()
        .map(|g| home == Some(*g) && visits[*g] > 0)
        .collect()
}

/// Walks around the outside of the chosen cells.
fn trace(floor: &Floor, room: &[bool]) -> Vec<Side> {
    let owners = edge_owners(floor);
    let mut next: HashMap<usize, (usize, usize)> = HashMap::new();
    for (i, cell) in floor.cells.iter().enumerate().filter(|(i, _)| room[*i]) {
        let n = cell.corners.len();
        for e in 0..n {
            let (a, b) = (cell.corners[e], cell.corners[(e + 1) % n]);
            let is_border = owners.get(&(b, a)).is_none_or(|&other| !room[other]);
            if let (true, Some(line)) = (is_border, cell.edges[e]) {
                next.insert(a, (b, line));
            }
        }
        debug_assert!(i < room.len());
    }
    let mut best: (f64, Vec<Side>) = (0.0, Vec::new());
    // Holes, such as pillars, run the other way round and have negative areas.
    while let Some(&start) = next.keys().min() {
        let mut sides: Vec<Side> = Vec::new();
        let mut at = start;
        while let Some((to, line)) = next.remove(&at) {
            if sides.last().is_none_or(|s| s.line != line) {
                sides.push(Side {
                    line,
                    from: floor.points[at],
                });
            }
            at = to;
        }
        if at != start {
            continue;
        }
        if sides.len() > 1 && sides[0].line == sides[sides.len() - 1].line {
            sides[0].from = sides[sides.len() - 1].from;
            sides.pop();
        }
        let area: f64 = (0..sides.len())
            .map(|i| sides[i].from.perp_dot(sides[(i + 1) % sides.len()].from))
            .sum();
        if area > best.0 {
            best = (area, sides);
        }
    }
    best.1
}

/// Pipes with limited capacity, for the minimum cut.
struct Network {
    /// Pairs of opposite pipes: where they lead and how much still fits.
    pipes: Vec<(usize, f64)>,
    from: Vec<Vec<usize>>,
}

impl Network {
    const DUST: f64 = 1e-9;

    fn new(nodes: usize) -> Self {
        Self {
            pipes: Vec::new(),
            from: vec![Vec::new(); nodes],
        }
    }

    fn join(&mut self, a: usize, b: usize, there: f64, back: f64) {
        self.from[a].push(self.pipes.len());
        self.pipes.push((b, there));
        self.from[b].push(self.pipes.len());
        self.pipes.push((a, back));
    }

    /// Fills the network and says which nodes the source still reaches.
    fn source_side(&mut self, source: usize, sink: usize) -> Vec<bool> {
        loop {
            let mut arrived_by = vec![usize::MAX; self.from.len()];
            let mut reached = vec![false; self.from.len()];
            reached[source] = true;
            let mut queue = VecDeque::from([source]);
            while let Some(node) = queue.pop_front() {
                for &pipe in &self.from[node] {
                    let (to, room) = self.pipes[pipe];
                    if room > Self::DUST && !reached[to] {
                        reached[to] = true;
                        arrived_by[to] = pipe;
                        queue.push_back(to);
                    }
                }
            }
            if !reached[sink] {
                reached.truncate(source);
                return reached;
            }
            let mut way = Vec::new();
            let mut at = sink;
            while at != source {
                way.push(arrived_by[at]);
                at = self.pipes[arrived_by[at] ^ 1].0;
            }
            let flow = way
                .iter()
                .map(|&p| self.pipes[p].1)
                .fold(f64::INFINITY, f64::min);
            for pipe in way {
                self.pipes[pipe].1 -= flow;
                self.pipes[pipe ^ 1].1 += flow;
            }
        }
    }
}
