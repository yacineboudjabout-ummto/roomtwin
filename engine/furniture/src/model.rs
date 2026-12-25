use glam::DVec3;

use crate::kind::ItemKind;

/// Outer size in metres.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Size {
    /// Along the item's x axis.
    pub width: f64,
    /// Along the item's z axis, from back to front.
    pub depth: f64,
    /// Upwards.
    pub height: f64,
}

/// Sizes outside these limits are typing mistakes, in metres.
const FLOOR_SIZE_M: std::ops::RangeInclusive<f64> = 0.005..=10.0;
const HEIGHT_M: std::ops::RangeInclusive<f64> = 0.003..=10.0;

impl Size {
    /// Can something have this size?
    pub fn is_possible(&self) -> bool {
        FLOOR_SIZE_M.contains(&self.width)
            && FLOOR_SIZE_M.contains(&self.depth)
            && HEIGHT_M.contains(&self.height)
    }
}

/// What a part is made of. The app picks the colours.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Role {
    /// Legs, stands and bodies.
    Frame,
    /// Table tops, shelves and fronts.
    Surface,
    /// Cushions and fabric.
    Soft,
    /// Displays.
    Screen,
    /// Plants.
    Leaf,
    /// Parts that give light.
    Glow,
}

/// Shape of a part inside its bounds.
#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Shape {
    /// A box whose edges are cut off by `chamfer` metres.
    Box {
        /// Width of the cut.
        chamfer: f64,
    },
    /// An upright round shape. Radii are fractions of the bounds.
    Round {
        /// At the bottom.
        bottom: f64,
        /// At the top.
        top: f64,
    },
    /// An egg shape.
    Egg,
}

/// One piece of an item, in the item's own axes.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Part {
    /// Lowest corner.
    pub min: DVec3,
    /// Highest corner.
    pub max: DVec3,
    /// Shape inside those bounds.
    pub shape: Shape,
    /// Material.
    pub role: Role,
    /// Takes up space that nothing else can use.
    pub solid: bool,
    /// Other things can stand on top.
    pub supports: bool,
}

/// Width and height of a screen in metres, from its diagonal and proportions.
pub fn monitor_panel(diagonal: f64, across: f64, up: f64) -> (f64, f64) {
    let scale = diagonal / across.hypot(up);
    (across * scale, up * scale)
}

/// A thickness that stays the same when the item is resized, but never takes
/// more than `share` of the space there is.
fn fixed(thickness: f64, space: f64, share: f64) -> f64 {
    thickness.min(space * share)
}

struct Builder {
    size: Size,
    parts: Vec<Part>,
}

impl Builder {
    fn left(&self) -> f64 {
        -self.size.width / 2.0
    }

    fn right(&self) -> f64 {
        self.size.width / 2.0
    }

    fn back(&self) -> f64 {
        -self.size.depth / 2.0
    }

    fn front(&self) -> f64 {
        self.size.depth / 2.0
    }

    fn add(
        &mut self,
        role: Role,
        shape: Shape,
        x: (f64, f64),
        y: (f64, f64),
        z: (f64, f64),
    ) -> &mut Part {
        self.parts.push(Part {
            min: DVec3::new(x.0, y.0, z.0),
            max: DVec3::new(x.1, y.1, z.1),
            shape,
            role,
            solid: true,
            supports: false,
        });
        let last = self.parts.len() - 1;
        &mut self.parts[last]
    }

    fn slab(&mut self, role: Role, x: (f64, f64), y: (f64, f64), z: (f64, f64)) -> &mut Part {
        self.add(role, Shape::Box { chamfer: 0.004 }, x, y, z)
    }

    fn cushion(&mut self, x: (f64, f64), y: (f64, f64), z: (f64, f64)) {
        self.add(Role::Soft, Shape::Box { chamfer: 0.03 }, x, y, z);
    }

    /// A round part around the point (`x`, `z`).
    fn round(
        &mut self,
        role: Role,
        at: (f64, f64),
        across: (f64, f64),
        y: (f64, f64),
        taper: (f64, f64),
    ) {
        self.add(
            role,
            Shape::Round {
                bottom: taper.0,
                top: taper.1,
            },
            (at.0 - across.0 / 2.0, at.0 + across.0 / 2.0),
            y,
            (at.1 - across.1 / 2.0, at.1 + across.1 / 2.0),
        );
    }

    fn egg(&mut self, role: Role, x: (f64, f64), y: (f64, f64), z: (f64, f64)) {
        self.add(role, Shape::Egg, x, y, z);
    }

    fn full_x(&self) -> (f64, f64) {
        (self.left(), self.right())
    }

    fn full_z(&self) -> (f64, f64) {
        (self.back(), self.front())
    }

    /// Four square legs in the corners, up to `top`.
    fn corner_legs(&mut self, thickness: f64, top: f64) {
        let t = fixed(thickness, self.size.width.min(self.size.depth), 0.2);
        for x in [
            (self.left(), self.left() + t),
            (self.right() - t, self.right()),
        ] {
            for z in [
                (self.back(), self.back() + t),
                (self.front() - t, self.front()),
            ] {
                self.slab(Role::Frame, x, (0.0, top), z);
            }
        }
    }

    /// A top over the whole footprint. Returns the height of its underside.
    fn table_top(&mut self, thickness: f64) -> f64 {
        let h = self.size.height;
        let under = h - fixed(thickness, h, 0.3);
        self.slab(Role::Surface, self.full_x(), (under, h), self.full_z())
            .supports = true;
        under
    }

    /// A closed body with a grid of fronts.
    fn cabinet(&mut self, columns: usize, rows: usize) {
        let h = self.size.height;
        let front = fixed(0.018, self.size.depth, 0.2);
        let gap = fixed(0.003, self.size.width.min(h), 0.01);
        self.slab(
            Role::Frame,
            self.full_x(),
            (0.0, h),
            (self.back(), self.front() - front),
        )
        .supports = true;
        let (w, left, z) = (self.size.width, self.left(), self.front());
        for column in 0..columns {
            for row in 0..rows {
                let cell = |i: usize, n: usize, from: f64, length: f64| {
                    let step = length / n as f64;
                    (
                        from + step * i as f64 + if i == 0 { 0.0 } else { gap },
                        from + step * (i + 1) as f64 - if i + 1 == n { 0.0 } else { gap },
                    )
                };
                self.slab(
                    Role::Surface,
                    cell(column, columns, left, w),
                    cell(row, rows, 0.0, h),
                    (z - front, z),
                );
            }
        }
    }

    fn seat_with_arms(&mut self) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let arm = fixed(0.16, width, 0.2);
        let back = fixed(0.2, depth, 0.3);
        let seat = fixed(0.42, height, 0.55);
        let base = seat * 0.6;
        self.slab(Role::Frame, self.full_x(), (0.0, base * 0.3), self.full_z());
        self.cushion(self.full_x(), (base * 0.3, base), self.full_z());
        self.cushion(
            self.full_x(),
            (base, height),
            (self.back(), self.back() + back),
        );
        let arm_top = seat + (height - seat) * 0.5;
        let inner = (self.left() + arm, self.right() - arm);
        let z = (self.back() + back, self.front());
        self.cushion((self.left(), inner.0), (base, arm_top), z);
        self.cushion((inner.1, self.right()), (base, arm_top), z);
        let seats = ((inner.1 - inner.0) / 0.7).round().clamp(1.0, 4.0);
        let step = (inner.1 - inner.0) / seats;
        for i in 0..seats as usize {
            let from = inner.0 + step * i as f64;
            self.cushion((from, from + step), (base, seat), z);
        }
    }

    fn bed(&mut self) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let head = fixed(0.06, depth, 0.1);
        let mattress = fixed(0.5, height, 0.7);
        let frame = mattress * 0.55;
        self.slab(
            Role::Frame,
            self.full_x(),
            (0.0, height),
            (self.back(), self.back() + head),
        );
        let z = (self.back() + head, self.front());
        self.slab(Role::Frame, self.full_x(), (0.0, frame), z);
        let inset = fixed(0.02, width, 0.05);
        let x = (self.left() + inset, self.right() - inset);
        self.cushion(x, (frame, mattress), z);
        let pillows = if width > 1.2 { 2 } else { 1 };
        let step = (x.1 - x.0) / f64::from(pillows);
        let pillow_top = mattress + (height - mattress) * 0.5_f64.min(0.12 / (height - mattress));
        let length = fixed(0.4, depth, 0.3);
        for i in 0..pillows {
            let from = x.0 + step * f64::from(i);
            self.cushion(
                (from + step * 0.08, from + step * 0.92),
                (mattress, pillow_top),
                (z.0 + length * 0.1, z.0 + length),
            );
        }
    }

    fn corner_desk(&mut self, mirrored: bool) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let wing = 0.6_f64.min(width.min(depth) * 0.5);
        let under = height - fixed(0.03, height, 0.3);
        let flip = |x: (f64, f64)| if mirrored { (-x.1, -x.0) } else { x };
        let (left, right, back, front) = (self.left(), self.right(), self.back(), self.front());
        self.slab(
            Role::Surface,
            self.full_x(),
            (under, height),
            (back, back + wing),
        )
        .supports = true;
        self.slab(
            Role::Surface,
            flip((left, left + wing)),
            (under, height),
            (back + wing, front),
        )
        .supports = true;
        let t = fixed(0.05, width.min(depth), 0.1);
        for (x, z) in [
            (left, back),
            (right - t, back),
            (right - t, back + wing - t),
            (left, front - t),
            (left + wing - t, front - t),
        ] {
            self.slab(Role::Frame, flip((x, x + t)), (0.0, under), (z, z + t));
        }
    }

    fn standing_desk(&mut self) {
        let Size { width, depth, .. } = self.size;
        let under = self.table_top(0.03);
        let foot = fixed(0.03, under, 0.1);
        let column = fixed(0.08, width, 0.15);
        let inset = fixed(0.18, width, 0.15);
        let deep = fixed(0.06, depth, 0.2);
        for x in [self.left() + inset, self.right() - inset - column] {
            let x = (x, x + column);
            self.slab(
                Role::Frame,
                x,
                (0.0, foot),
                (self.back() * 0.92, self.front() * 0.92),
            );
            self.slab(Role::Frame, x, (foot, under), (-deep / 2.0, deep / 2.0));
        }
        let bar = fixed(0.05, under - foot, 0.2);
        self.slab(
            Role::Frame,
            (self.left() + inset + column, self.right() - inset - column),
            (under - bar, under),
            (-deep / 2.0, deep / 2.0),
        );
    }

    fn office_chair(&mut self) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let seat = fixed(0.5, height, 0.5);
        let under = seat - fixed(0.09, seat, 0.3);
        let base = fixed(0.07, under, 0.3);
        self.round(
            Role::Frame,
            (0.0, 0.0),
            (width, depth),
            (0.0, base),
            (1.0, 0.25),
        );
        let stem = fixed(0.06, width.min(depth), 0.2);
        self.round(
            Role::Frame,
            (0.0, 0.0),
            (stem, stem),
            (base, under),
            (1.0, 1.0),
        );
        let x = (self.left() * 0.78, self.right() * 0.78);
        self.cushion(x, (under, seat), (self.back() * 0.72, self.front() * 0.8));
        let back = fixed(0.08, depth, 0.2);
        self.cushion(
            (x.0 * 0.95, x.1 * 0.95),
            (seat + (height - seat) * 0.08, height),
            (self.back() * 0.8, self.back() * 0.8 + back),
        );
    }

    fn dining_chair(&mut self) {
        let Size { depth, height, .. } = self.size;
        let seat = fixed(0.46, height, 0.55);
        let under = seat - fixed(0.05, seat, 0.3);
        self.corner_legs(0.035, under);
        self.slab(Role::Surface, self.full_x(), (under, seat), self.full_z());
        let back = fixed(0.035, depth, 0.2);
        self.slab(
            Role::Surface,
            self.full_x(),
            (seat, height),
            (self.back(), self.back() + back),
        );
    }

    fn bookcase(&mut self) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let t = fixed(0.022, width.min(height), 0.1);
        let rear = fixed(0.008, depth, 0.1);
        for x in [
            (self.left(), self.left() + t),
            (self.right() - t, self.right()),
        ] {
            self.slab(Role::Frame, x, (0.0, height), self.full_z())
                .supports = true;
        }
        let x = (self.left() + t, self.right() - t);
        self.slab(
            Role::Frame,
            x,
            (0.0, height),
            (self.back(), self.back() + rear),
        );
        let boards = (height / 0.36).round().clamp(1.0, 8.0) as usize;
        for i in 0..=boards {
            let y = (height - t) * i as f64 / boards as f64;
            self.slab(
                Role::Surface,
                x,
                (y, y + t),
                (self.back() + rear, self.front()),
            )
            .supports = i == boards;
        }
    }

    fn monitor(&mut self, on_arm: bool) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let gap = fixed(0.12, height, 0.35);
        let thin = fixed(0.03, depth, 0.3);
        // On an arm the pole is behind the desk edge; on a stand the foot is
        // in the middle.
        let z = if on_arm {
            self.front() - thin
        } else {
            -thin / 2.0
        };
        let glass = thin * 0.2;
        self.slab(
            Role::Frame,
            self.full_x(),
            (gap, height),
            (z, z + thin - glass),
        );
        self.slab(
            Role::Screen,
            self.full_x(),
            (gap, height),
            (z + thin - glass, z + thin),
        );
        let neck = fixed(0.05, width, 0.2);
        if on_arm {
            let pole = fixed(0.05, depth, 0.25);
            let rear = (self.back(), self.back() + pole);
            let middle = gap + (height - gap) * 0.5;
            self.slab(Role::Frame, (-neck / 2.0, neck / 2.0), (0.0, middle), rear);
            self.slab(
                Role::Frame,
                (-neck / 2.0, neck / 2.0),
                (middle - neck.min(gap) * 0.5, middle),
                (rear.1, z),
            );
        } else {
            let foot = fixed(0.015, gap, 0.3);
            let across = fixed(0.26, width, 0.7);
            self.slab(
                Role::Frame,
                (-across / 2.0, across / 2.0),
                (0.0, foot),
                self.full_z(),
            );
            self.slab(
                Role::Frame,
                (-neck / 2.0, neck / 2.0),
                (foot, gap + (height - gap) * 0.3),
                (z - thin * 0.6, z),
            );
        }
    }

    fn laptop(&mut self) {
        let Size { depth, height, .. } = self.size;
        let base = fixed(0.018, height, 0.4);
        let lid = fixed(0.008, depth, 0.2);
        self.slab(Role::Frame, self.full_x(), (0.0, base), self.full_z());
        let z = self.back();
        self.slab(
            Role::Frame,
            self.full_x(),
            (base, height),
            (z, z + lid * 0.6),
        );
        self.slab(
            Role::Screen,
            self.full_x(),
            (base, height),
            (z + lid * 0.6, z + lid),
        );
    }

    fn lamp(&mut self, pole: f64) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let base = fixed(0.025, height, 0.1);
        let shade = height - fixed(0.28, height, 0.35);
        let across = (width * 0.7, depth * 0.7);
        self.round(Role::Frame, (0.0, 0.0), across, (0.0, base), (1.0, 1.0));
        let p = fixed(pole, width.min(depth), 0.2);
        self.round(Role::Frame, (0.0, 0.0), (p, p), (base, shade), (1.0, 1.0));
        self.round(
            Role::Glow,
            (0.0, 0.0),
            (width, depth),
            (shade, height),
            (1.0, 0.65),
        );
    }

    fn plant(&mut self, tall: bool) {
        let Size {
            width,
            depth,
            height,
        } = self.size;
        let pot = if tall {
            fixed(0.32, height, 0.3)
        } else {
            height * 0.4
        };
        let across = if tall {
            (width * 0.7, depth * 0.7)
        } else {
            (width * 0.8, depth * 0.8)
        };
        self.round(Role::Surface, (0.0, 0.0), across, (0.0, pot), (0.75, 1.0));
        if tall {
            let stem = fixed(0.03, width.min(depth), 0.15);
            let crown = pot + (height - pot) * 0.25;
            self.round(
                Role::Frame,
                (0.0, 0.0),
                (stem, stem),
                (pot, crown + 0.1 * (height - crown)),
                (1.0, 1.0),
            );
            let (w, d) = (width / 2.0, depth / 2.0);
            let y = |share: f64| crown + (height - crown) * share;
            self.egg(Role::Leaf, (-w, w * 0.5), (crown, y(0.65)), (-d * 0.6, d));
            self.egg(Role::Leaf, (-w * 0.4, w), (y(0.2), y(0.85)), (-d, d * 0.5));
            self.egg(
                Role::Leaf,
                (-w * 0.6, w * 0.6),
                (y(0.4), height),
                (-d * 0.6, d * 0.6),
            );
        } else {
            self.egg(
                Role::Leaf,
                self.full_x(),
                (pot * 0.9, height),
                self.full_z(),
            );
        }
    }
}

/// The pieces of an item. Together they fill exactly `size`. Legs, tops and
/// frames keep their thickness when the item is resized.
pub fn parts(kind: ItemKind, size: Size) -> Vec<Part> {
    let mut b = Builder {
        size,
        parts: Vec::new(),
    };
    let Size {
        width,
        depth,
        height,
    } = size;
    match kind {
        ItemKind::Desk => {
            let under = b.table_top(0.03);
            b.corner_legs(0.05, under);
        }
        ItemKind::StandingDesk => b.standing_desk(),
        ItemKind::CornerDesk => b.corner_desk(false),
        ItemKind::CornerDeskRight => b.corner_desk(true),
        ItemKind::Table => {
            let under = b.table_top(0.035);
            b.corner_legs(0.07, under);
        }
        ItemKind::RoundTable => {
            let under = height - fixed(0.035, height, 0.3);
            b.round(
                Role::Surface,
                (0.0, 0.0),
                (width, depth),
                (under, height),
                (1.0, 1.0),
            );
            if let Some(top) = b.parts.last_mut() {
                top.supports = true;
            }
            let foot = fixed(0.03, under, 0.2);
            b.round(
                Role::Frame,
                (0.0, 0.0),
                (width * 0.5, depth * 0.5),
                (0.0, foot),
                (1.0, 0.8),
            );
            let column = fixed(0.09, width.min(depth), 0.2);
            b.round(
                Role::Frame,
                (0.0, 0.0),
                (column, column),
                (foot, under),
                (1.0, 1.0),
            );
        }
        ItemKind::CoffeeTable => {
            let under = b.table_top(0.03);
            b.corner_legs(0.045, under);
            let inset = fixed(0.045, width.min(depth), 0.2);
            let shelf = under * 0.3;
            b.slab(
                Role::Surface,
                (-width / 2.0 + inset, width / 2.0 - inset),
                (shelf, shelf + fixed(0.018, under, 0.2)),
                (-depth / 2.0 + inset, depth / 2.0 - inset),
            );
        }
        ItemKind::OfficeChair => b.office_chair(),
        ItemKind::DiningChair => b.dining_chair(),
        ItemKind::Stool => {
            let under = height - fixed(0.05, height, 0.3);
            b.round(
                Role::Soft,
                (0.0, 0.0),
                (width, depth),
                (under, height),
                (0.95, 1.0),
            );
            b.round(
                Role::Frame,
                (0.0, 0.0),
                (width * 0.85, depth * 0.85),
                (0.0, under * 0.06),
                (1.0, 1.0),
            );
            let column = fixed(0.06, width.min(depth), 0.25);
            b.round(
                Role::Frame,
                (0.0, 0.0),
                (column, column),
                (under * 0.06, under),
                (1.0, 1.0),
            );
        }
        ItemKind::Armchair | ItemKind::Sofa => b.seat_with_arms(),
        ItemKind::Bed => b.bed(),
        ItemKind::Wardrobe => b.cabinet((width / 0.5).round().clamp(1.0, 6.0) as usize, 1),
        ItemKind::Bookcase => b.bookcase(),
        ItemKind::WallShelf => {
            b.slab(Role::Surface, b.full_x(), (0.0, height), b.full_z())
                .supports = true;
        }
        ItemKind::Drawers => b.cabinet(1, (height / 0.2).round().clamp(1.0, 6.0) as usize),
        ItemKind::TvStand => b.cabinet((width / 0.55).round().clamp(1.0, 5.0) as usize, 1),
        ItemKind::Monitor => b.monitor(false),
        ItemKind::MonitorArm => b.monitor(true),
        ItemKind::PcTower => {
            let front = fixed(0.012, depth, 0.2);
            b.slab(
                Role::Frame,
                b.full_x(),
                (0.0, height),
                (b.back(), b.front() - front),
            );
            b.slab(
                Role::Screen,
                b.full_x(),
                (0.0, height),
                (b.front() - front, b.front()),
            );
        }
        ItemKind::Laptop => b.laptop(),
        ItemKind::Speaker => {
            let bulge = fixed(0.012, depth, 0.2);
            let z = b.front() - bulge;
            b.slab(Role::Frame, b.full_x(), (0.0, height), (b.back(), z));
            let cone = |share: f64| (-width * share / 2.0, width * share / 2.0);
            b.egg(
                Role::Screen,
                cone(0.75),
                (height * 0.1, height * 0.6),
                (z - bulge, z + bulge),
            );
            b.egg(
                Role::Screen,
                cone(0.35),
                (height * 0.68, height * 0.9),
                (z - bulge, z + bulge),
            );
        }
        ItemKind::Rug => {
            b.slab(Role::Soft, b.full_x(), (0.0, height), b.full_z());
        }
        ItemKind::FloorPlant => b.plant(true),
        ItemKind::SmallPlant => b.plant(false),
        ItemKind::FloorLamp => b.lamp(0.025),
        ItemKind::DeskLamp => b.lamp(0.015),
        ItemKind::LedStrip => {
            b.slab(Role::Glow, b.full_x(), (0.0, height), b.full_z());
        }
        ItemKind::Custom => {
            b.slab(Role::Surface, b.full_x(), (0.0, height), b.full_z())
                .supports = true;
        }
    }
    b.parts
}

/// Sorts parts for painting one over the other, seen from the front right and
/// above: far ones first.
pub fn drawing_order(parts: &[Part]) -> Vec<Part> {
    // One box hides another only if it is nearer along some axis on which they
    // do not overlap.
    let hides = |near: &Part, far: &Part| {
        let nearer = (0..3).any(|a| near.min[a] >= far.max[a] - 1e-9);
        let further = (0..3).any(|a| near.max[a] <= far.min[a] + 1e-9);
        nearer && !further
    };
    let centre = |p: &Part| (p.min + p.max).element_sum();
    let mut left = parts.to_vec();
    left.sort_by(|a, b| centre(a).total_cmp(&centre(b)));
    let mut order = Vec::with_capacity(left.len());
    while !left.is_empty() {
        // The first part that hides none of the others. In a circle of parts
        // there is none, and the furthest one goes first.
        let next = (0..left.len())
            .find(|&i| {
                left.iter()
                    .enumerate()
                    .all(|(j, other)| i == j || !hides(&left[i], other))
            })
            .unwrap_or(0);
        order.push(left.remove(next));
    }
    order
}
