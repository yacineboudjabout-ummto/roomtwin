//! Furniture: shapes, fit and placement. All fast enough for the UI thread.

use furniture::{Accuracy, DoorSwing, Item, ItemKind, Obstacle, Shape, Size};
use geometry::RoomShape;
use glam::{DVec2, DVec3};

use super::{
    failure::{EngineFailure, EngineProblem},
    outline::{FloorPoint, indices},
    room::{EngineMesh, EngineRoom},
};

/// What an item is. Decides its shape and where it can stand.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineItemKind {
    Desk,
    StandingDesk,
    CornerDesk,
    CornerDeskRight,
    Table,
    RoundTable,
    CoffeeTable,
    OfficeChair,
    DiningChair,
    Stool,
    Armchair,
    Sofa,
    Bed,
    Wardrobe,
    Bookcase,
    WallShelf,
    Drawers,
    TvStand,
    Monitor,
    MonitorArm,
    PcTower,
    Laptop,
    Speaker,
    Rug,
    FloorPlant,
    SmallPlant,
    FloorLamp,
    DeskLamp,
    LedStrip,
    Custom,
}

/// What a part is made of. The app picks the colours.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineRole {
    Frame,
    Surface,
    Soft,
    Screen,
    Leaf,
    Glow,
}

/// A piece of furniture. Metres and radians.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineItem {
    pub kind: EngineItemKind,
    pub width: f64,
    pub depth: f64,
    pub height: f64,
    pub x: f64,
    pub y: f64,
    pub z: f64,
    pub rotation: f64,
    pub locked: bool,
}

/// How a door opens.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct EngineDoor {
    pub opening: u32,
    pub hinge_at_start: bool,
    pub inward: bool,
}

/// How far the numbers may be off.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineAccuracy {
    pub corner_m: f64,
    pub scale: f64,
    pub ceiling_m: f64,
    pub item_m: f64,
    /// Walls whose length was read from a tape measure.
    pub typed_walls: Vec<u32>,
    /// Walls that were not seen, only guessed.
    pub guessed_walls: Vec<u32>,
}

/// The size of an item that decides.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineAxis {
    Width,
    Depth,
    Height,
}

/// The answer to "will this fit?".
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EngineVerdict {
    Fits,
    Tight,
    TooBig,
}

/// Free space on one side of an item, up to a wall or another item.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineGap {
    pub distance: f64,
    pub from: FloorPoint,
    pub to: FloorPoint,
    pub wall: Option<u32>,
    pub item: Option<u32>,
}

/// The item is in the same place as a wall or another item.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineOverlap {
    pub by: f64,
    pub wall: Option<u32>,
    pub item: Option<u32>,
}

/// A window behind an item, and how much of its height is covered.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineCover {
    pub opening: u32,
    pub by: f64,
}

/// Everything there is to say about an item where it stands.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineFit {
    pub axis: EngineAxis,
    pub margin: f64,
    pub uncertainty: f64,
    pub verdict: EngineVerdict,
    /// Left, right, back and front, as seen by the item.
    pub gaps: Vec<EngineGap>,
    pub overlap: Option<EngineOverlap>,
    pub blocks_door: Option<u32>,
    pub covers_window: Option<EngineCover>,
    pub sticks_out: Option<f64>,
    /// The wall to measure when the answer is tight.
    pub settled_by: Option<u32>,
}

/// Can it be carried through a door? Ignores corridors and stairs.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineDelivery {
    pub opening: u32,
    pub margin: f64,
    pub uncertainty: f64,
    pub verdict: EngineVerdict,
    pub tilted: bool,
}

/// Items after a drag.
#[derive(Debug, Clone, PartialEq)]
pub struct EnginePlaced {
    pub items: Vec<EngineItem>,
    pub snapped: bool,
}

/// Items after adding one, which is last.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineAdded {
    pub items: Vec<EngineItem>,
    pub found: bool,
}

/// One material of an item in 3D.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineItemMesh {
    pub role: EngineRole,
    pub mesh: EngineMesh,
}

/// A part of an item seen from above, in the item's own axes.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EnginePlanShape {
    pub left: f64,
    pub back: f64,
    pub right: f64,
    pub front: f64,
    pub round: bool,
}

/// A direction or a point in 3D.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineVector {
    pub x: f64,
    pub y: f64,
    pub z: f64,
}

impl From<EngineItemKind> for ItemKind {
    fn from(kind: EngineItemKind) -> Self {
        match kind {
            EngineItemKind::Desk => Self::Desk,
            EngineItemKind::StandingDesk => Self::StandingDesk,
            EngineItemKind::CornerDesk => Self::CornerDesk,
            EngineItemKind::CornerDeskRight => Self::CornerDeskRight,
            EngineItemKind::Table => Self::Table,
            EngineItemKind::RoundTable => Self::RoundTable,
            EngineItemKind::CoffeeTable => Self::CoffeeTable,
            EngineItemKind::OfficeChair => Self::OfficeChair,
            EngineItemKind::DiningChair => Self::DiningChair,
            EngineItemKind::Stool => Self::Stool,
            EngineItemKind::Armchair => Self::Armchair,
            EngineItemKind::Sofa => Self::Sofa,
            EngineItemKind::Bed => Self::Bed,
            EngineItemKind::Wardrobe => Self::Wardrobe,
            EngineItemKind::Bookcase => Self::Bookcase,
            EngineItemKind::WallShelf => Self::WallShelf,
            EngineItemKind::Drawers => Self::Drawers,
            EngineItemKind::TvStand => Self::TvStand,
            EngineItemKind::Monitor => Self::Monitor,
            EngineItemKind::MonitorArm => Self::MonitorArm,
            EngineItemKind::PcTower => Self::PcTower,
            EngineItemKind::Laptop => Self::Laptop,
            EngineItemKind::Speaker => Self::Speaker,
            EngineItemKind::Rug => Self::Rug,
            EngineItemKind::FloorPlant => Self::FloorPlant,
            EngineItemKind::SmallPlant => Self::SmallPlant,
            EngineItemKind::FloorLamp => Self::FloorLamp,
            EngineItemKind::DeskLamp => Self::DeskLamp,
            EngineItemKind::LedStrip => Self::LedStrip,
            EngineItemKind::Custom => Self::Custom,
        }
    }
}

impl From<ItemKind> for EngineItemKind {
    fn from(kind: ItemKind) -> Self {
        match kind {
            ItemKind::Desk => Self::Desk,
            ItemKind::StandingDesk => Self::StandingDesk,
            ItemKind::CornerDesk => Self::CornerDesk,
            ItemKind::CornerDeskRight => Self::CornerDeskRight,
            ItemKind::Table => Self::Table,
            ItemKind::RoundTable => Self::RoundTable,
            ItemKind::CoffeeTable => Self::CoffeeTable,
            ItemKind::OfficeChair => Self::OfficeChair,
            ItemKind::DiningChair => Self::DiningChair,
            ItemKind::Stool => Self::Stool,
            ItemKind::Armchair => Self::Armchair,
            ItemKind::Sofa => Self::Sofa,
            ItemKind::Bed => Self::Bed,
            ItemKind::Wardrobe => Self::Wardrobe,
            ItemKind::Bookcase => Self::Bookcase,
            ItemKind::WallShelf => Self::WallShelf,
            ItemKind::Drawers => Self::Drawers,
            ItemKind::TvStand => Self::TvStand,
            ItemKind::Monitor => Self::Monitor,
            ItemKind::MonitorArm => Self::MonitorArm,
            ItemKind::PcTower => Self::PcTower,
            ItemKind::Laptop => Self::Laptop,
            ItemKind::Speaker => Self::Speaker,
            ItemKind::Rug => Self::Rug,
            ItemKind::FloorPlant => Self::FloorPlant,
            ItemKind::SmallPlant => Self::SmallPlant,
            ItemKind::FloorLamp => Self::FloorLamp,
            ItemKind::DeskLamp => Self::DeskLamp,
            ItemKind::LedStrip => Self::LedStrip,
            ItemKind::Custom => Self::Custom,
        }
    }
}

impl From<furniture::Role> for EngineRole {
    fn from(role: furniture::Role) -> Self {
        match role {
            furniture::Role::Frame => Self::Frame,
            furniture::Role::Surface => Self::Surface,
            furniture::Role::Soft => Self::Soft,
            furniture::Role::Screen => Self::Screen,
            furniture::Role::Leaf => Self::Leaf,
            furniture::Role::Glow => Self::Glow,
        }
    }
}

impl From<furniture::Verdict> for EngineVerdict {
    fn from(verdict: furniture::Verdict) -> Self {
        match verdict {
            furniture::Verdict::Fits => Self::Fits,
            furniture::Verdict::Tight => Self::Tight,
            furniture::Verdict::TooBig => Self::TooBig,
        }
    }
}

impl From<furniture::Axis> for EngineAxis {
    fn from(axis: furniture::Axis) -> Self {
        match axis {
            furniture::Axis::Width => Self::Width,
            furniture::Axis::Depth => Self::Depth,
            furniture::Axis::Height => Self::Height,
        }
    }
}

impl From<EngineItem> for Item {
    fn from(item: EngineItem) -> Self {
        Self {
            kind: item.kind.into(),
            size: size(&item),
            position: DVec3::new(item.x, item.y, item.z),
            rotation: item.rotation,
            locked: item.locked,
        }
    }
}

impl From<Item> for EngineItem {
    fn from(item: Item) -> Self {
        Self {
            kind: item.kind.into(),
            width: item.size.width,
            depth: item.size.depth,
            height: item.size.height,
            x: item.position.x,
            y: item.position.y,
            z: item.position.z,
            rotation: item.rotation,
            locked: item.locked,
        }
    }
}

impl EngineAccuracy {
    fn with<T>(&self, use_it: impl FnOnce(Accuracy<'_>) -> T) -> T {
        use_it(Accuracy {
            corner_m: self.corner_m,
            scale: self.scale,
            ceiling_m: self.ceiling_m,
            item_m: self.item_m,
            typed_walls: &indices(&self.typed_walls),
            guessed_walls: &indices(&self.guessed_walls),
        })
    }
}

fn size(item: &EngineItem) -> Size {
    Size {
        width: item.width,
        depth: item.depth,
        height: item.height,
    }
}

/// Splits an obstacle into (wall, item).
fn split(obstacle: Obstacle) -> (Option<u32>, Option<u32>) {
    match obstacle {
        Obstacle::Wall(i) => (Some(i as u32), None),
        Obstacle::Item(i) => (None, Some(i as u32)),
        Obstacle::Nothing => (None, None),
    }
}

pub(super) fn to_swings(doors: &[EngineDoor]) -> Vec<DoorSwing> {
    doors
        .iter()
        .map(|d| DoorSwing {
            opening: d.opening as usize,
            hinge_at_start: d.hinge_at_start,
            inward: d.inward,
        })
        .collect()
}

pub(super) fn to_items(items: Vec<EngineItem>) -> Result<Vec<Item>, EngineFailure> {
    items
        .into_iter()
        .map(|item| {
            possible(size(&item))?;
            Ok(item.into())
        })
        .collect()
}

pub(super) fn from_items(items: Vec<Item>) -> Vec<EngineItem> {
    items.into_iter().map(Into::into).collect()
}

fn possible(size: Size) -> Result<(), EngineFailure> {
    if size.is_possible() {
        return Ok(());
    }
    Err(EngineFailure {
        problem: EngineProblem::ItemSizeOutOfRange,
        detail: format!("impossible size {size:?}"),
    })
}

/// A room that is sound, and an index that exists.
fn checked(
    room: EngineRoom,
    items: Vec<EngineItem>,
    index: u32,
) -> Result<(RoomShape, Vec<Item>, usize), EngineFailure> {
    let room = RoomShape::from(room);
    room.check()?;
    let (items, index) = existing(items, index)?;
    Ok((room, items, index))
}

fn existing(items: Vec<EngineItem>, index: u32) -> Result<(Vec<Item>, usize), EngineFailure> {
    let index = index as usize;
    if index >= items.len() {
        return Err(geometry::RoomError::NoSuchPart.into());
    }
    Ok((to_items(items)?, index))
}

/// Checks one item against the room and everything in it.
#[flutter_rust_bridge::frb(sync)]
pub fn check_fit(
    room: EngineRoom,
    doors: Vec<EngineDoor>,
    items: Vec<EngineItem>,
    index: u32,
    accuracy: EngineAccuracy,
) -> Result<EngineFit, EngineFailure> {
    let (room, items, index) = checked(room, items, index)?;
    let doors = to_swings(&doors);
    let fit = accuracy.with(|a| furniture::check_fit(&room, &doors, &items, index, a));
    Ok(EngineFit {
        axis: fit.axis.into(),
        margin: fit.margin,
        uncertainty: fit.uncertainty,
        verdict: fit.verdict.into(),
        gaps: fit
            .gaps
            .iter()
            .map(|gap| {
                let (wall, item) = split(gap.obstacle);
                EngineGap {
                    distance: gap.distance,
                    from: gap.from.into(),
                    to: gap.to.into(),
                    wall,
                    item,
                }
            })
            .collect(),
        overlap: fit.overlap.map(|overlap| {
            let (wall, item) = split(overlap.with);
            EngineOverlap {
                by: overlap.by,
                wall,
                item,
            }
        }),
        blocks_door: fit.blocks_door.map(|i| i as u32),
        covers_window: fit.covers_window.map(|(opening, by)| EngineCover {
            opening: opening as u32,
            by,
        }),
        sticks_out: fit.sticks_out,
        settled_by: fit.settled_by.map(|w| w as u32),
    })
}

/// None when the room has no door yet, or when the item rolls or folds up.
#[flutter_rust_bridge::frb(sync)]
pub fn check_delivery(
    room: EngineRoom,
    item: EngineItem,
    accuracy: EngineAccuracy,
) -> Result<Option<EngineDelivery>, EngineFailure> {
    possible(size(&item))?;
    if !ItemKind::from(item.kind).is_rigid() {
        return Ok(None);
    }
    let room = room.into();
    let report = accuracy.with(|a| furniture::check_delivery(&room, size(&item), a));
    Ok(report.map(|r| EngineDelivery {
        opening: r.opening as u32,
        margin: r.margin,
        uncertainty: r.uncertainty,
        verdict: r.verdict.into(),
        tilted: r.tilted,
    }))
}

/// Moves an item to a point on the floor and clicks it onto what is near.
#[flutter_rust_bridge::frb(sync)]
pub fn place_item(
    room: EngineRoom,
    items: Vec<EngineItem>,
    index: u32,
    to: FloorPoint,
    tolerance: f64,
) -> Result<EnginePlaced, EngineFailure> {
    let (room, items, index) = checked(room, items, index)?;
    let placed = furniture::place_item(&room, &items, index, DVec2::from(to), tolerance);
    Ok(EnginePlaced {
        items: from_items(placed.items),
        snapped: placed.snapped,
    })
}

/// Turns an item by quarter turns, counter-clockwise seen from above.
#[flutter_rust_bridge::frb(sync)]
pub fn turn_item(
    room: EngineRoom,
    items: Vec<EngineItem>,
    index: u32,
    turns: i32,
) -> Result<Vec<EngineItem>, EngineFailure> {
    let (room, items, index) = checked(room, items, index)?;
    Ok(from_items(furniture::turn_item(
        &room, &items, index, turns,
    )))
}

/// Changes the size of an item. Sides that touch something keep touching it.
#[flutter_rust_bridge::frb(sync)]
pub fn resize_item(
    room: EngineRoom,
    items: Vec<EngineItem>,
    index: u32,
    width: f64,
    depth: f64,
    height: f64,
) -> Result<Vec<EngineItem>, EngineFailure> {
    let (room, items, index) = checked(room, items, index)?;
    let size = Size {
        width,
        depth,
        height,
    };
    possible(size)?;
    Ok(from_items(furniture::resize_item(
        &room, &items, index, size,
    )))
}

/// Adds an item in the first good place.
#[flutter_rust_bridge::frb(sync)]
pub fn add_item(
    room: EngineRoom,
    doors: Vec<EngineDoor>,
    items: Vec<EngineItem>,
    item: EngineItem,
) -> Result<EngineAdded, EngineFailure> {
    possible(size(&item))?;
    let room = RoomShape::from(room);
    room.check()?;
    let added = furniture::add_item(&room, &to_swings(&doors), &to_items(items)?, item.into());
    Ok(EngineAdded {
        items: from_items(added.items),
        found: added.found,
    })
}

/// Removes an item. What stood on it goes to whatever is below.
#[flutter_rust_bridge::frb(sync)]
pub fn remove_item(items: Vec<EngineItem>, index: u32) -> Result<Vec<EngineItem>, EngineFailure> {
    let (items, index) = existing(items, index)?;
    Ok(from_items(furniture::remove_item(&items, index)))
}

/// The first item hit by a ray.
#[flutter_rust_bridge::frb(sync)]
pub fn pick_item(
    items: Vec<EngineItem>,
    eye: EngineVector,
    direction: EngineVector,
) -> Result<Option<u32>, EngineFailure> {
    let vector = |v: EngineVector| DVec3::new(v.x, v.y, v.z);
    let items = to_items(items)?;
    Ok(furniture::pick_item(&items, vector(eye), vector(direction)).map(|i| i as u32))
}

/// The item as triangles in its own axes, one mesh per material.
#[flutter_rust_bridge::frb(sync)]
pub fn build_item_meshes(
    kind: EngineItemKind,
    width: f64,
    depth: f64,
    height: f64,
) -> Result<Vec<EngineItemMesh>, EngineFailure> {
    let size = Size {
        width,
        depth,
        height,
    };
    possible(size)?;
    Ok(to_meshes(furniture::item_meshes(kind.into(), size)))
}

/// The item for a flat drawing seen from the front right and above: one mesh
/// per part, to be painted in this order.
#[flutter_rust_bridge::frb(sync)]
pub fn build_item_drawing(
    kind: EngineItemKind,
    width: f64,
    depth: f64,
    height: f64,
) -> Result<Vec<EngineItemMesh>, EngineFailure> {
    let size = Size {
        width,
        depth,
        height,
    };
    possible(size)?;
    Ok(to_meshes(furniture::item_drawing(kind.into(), size)))
}

fn to_meshes(meshes: Vec<(furniture::Role, geometry::Mesh)>) -> Vec<EngineItemMesh> {
    meshes
        .into_iter()
        .map(|(role, mesh)| EngineItemMesh {
            role: role.into(),
            mesh: mesh.into(),
        })
        .collect()
}

/// The item seen from above, lowest parts first.
#[flutter_rust_bridge::frb(sync)]
pub fn item_plan(
    kind: EngineItemKind,
    width: f64,
    depth: f64,
    height: f64,
) -> Result<Vec<EnginePlanShape>, EngineFailure> {
    let size = Size {
        width,
        depth,
        height,
    };
    possible(size)?;
    let mut parts = furniture::parts(kind.into(), size);
    parts.sort_by(|a, b| a.max.y.total_cmp(&b.max.y));
    Ok(parts
        .into_iter()
        .map(|p| EnginePlanShape {
            left: p.min.x,
            back: p.min.z,
            right: p.max.x,
            front: p.max.z,
            round: !matches!(p.shape, Shape::Box { .. }),
        })
        .collect())
}

/// Width and height of a screen from its diagonal and proportions.
#[flutter_rust_bridge::frb(sync)]
pub fn monitor_panel(diagonal: f64, across: f64, up: f64) -> (f64, f64) {
    furniture::monitor_panel(diagonal, across, up)
}
