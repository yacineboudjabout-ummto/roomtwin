//! Checking, editing and building rooms. All fast enough for the UI thread.

use geometry::{RoomError, RoomShape, WallOpening};
use glam::DVec2;

use super::{
    failure::EngineFailure,
    outline::{FloorPoint, indices},
};

/// A hole in a wall. Lengths are metres.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineOpening {
    pub wall: u32,
    pub offset: f64,
    pub width: f64,
    pub height: f64,
    pub sill: f64,
}

/// The measurable part of a room. Edits keep the order of the openings.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineRoom {
    pub corners: Vec<FloorPoint>,
    pub ceiling_height: f64,
    pub openings: Vec<EngineOpening>,
}

/// Where a dragged corner should land.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SnappedCorner {
    pub position: FloorPoint,
    pub aligned: bool,
}

/// Triangles in metres, with one normal per vertex.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineMesh {
    pub positions: Vec<f32>,
    pub normals: Vec<f32>,
    pub indices: Vec<u32>,
}

/// The parts of a room in 3D.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineRoomMeshes {
    pub floor: EngineMesh,
    pub walls: EngineMesh,
    pub base: EngineMesh,
    pub light_blockers: EngineMesh,
}

impl From<DVec2> for FloorPoint {
    fn from(p: DVec2) -> Self {
        Self { x: p.x, z: p.y }
    }
}

impl From<FloorPoint> for DVec2 {
    fn from(p: FloorPoint) -> Self {
        Self::new(p.x, p.z)
    }
}

impl From<EngineRoom> for RoomShape {
    fn from(room: EngineRoom) -> Self {
        Self {
            corners: room.corners.into_iter().map(Into::into).collect(),
            ceiling_height: room.ceiling_height,
            openings: room
                .openings
                .into_iter()
                .map(|o| WallOpening {
                    wall: o.wall as usize,
                    offset: o.offset,
                    width: o.width,
                    height: o.height,
                    sill: o.sill,
                })
                .collect(),
        }
    }
}

impl From<RoomShape> for EngineRoom {
    fn from(shape: RoomShape) -> Self {
        Self {
            corners: shape.corners.into_iter().map(Into::into).collect(),
            ceiling_height: shape.ceiling_height,
            openings: shape
                .openings
                .into_iter()
                .map(|o| EngineOpening {
                    wall: o.wall as u32,
                    offset: o.offset,
                    width: o.width,
                    height: o.height,
                    sill: o.sill,
                })
                .collect(),
        }
    }
}

impl From<geometry::Mesh> for EngineMesh {
    fn from(mesh: geometry::Mesh) -> Self {
        Self {
            positions: mesh.positions,
            normals: mesh.normals,
            indices: mesh.indices,
        }
    }
}

fn checked(shape: RoomShape) -> Result<EngineRoom, EngineFailure> {
    shape.check()?;
    Ok(shape.into())
}

fn edited(result: Result<RoomShape, RoomError>) -> Result<EngineRoom, EngineFailure> {
    Ok(result?.into())
}

/// A rectangular room with one corner at the origin.
#[flutter_rust_bridge::frb(sync)]
pub fn rectangle_room(
    width: f64,
    depth: f64,
    ceiling_height: f64,
) -> Result<EngineRoom, EngineFailure> {
    checked(RoomShape::rectangle(width, depth, ceiling_height))
}

/// A rectangle with a smaller rectangle cut from one corner.
#[flutter_rust_bridge::frb(sync)]
pub fn l_shaped_room(
    width: f64,
    depth: f64,
    cut_width: f64,
    cut_depth: f64,
    ceiling_height: f64,
) -> Result<EngineRoom, EngineFailure> {
    checked(RoomShape::l_shape(
        width,
        depth,
        cut_width,
        cut_depth,
        ceiling_height,
    ))
}

/// Throws when the room cannot exist.
#[flutter_rust_bridge::frb(sync)]
pub fn check_room(room: EngineRoom) -> Result<(), EngineFailure> {
    Ok(RoomShape::from(room).check()?)
}

/// Moves one corner.
#[flutter_rust_bridge::frb(sync)]
pub fn move_corner(
    room: EngineRoom,
    corner: u32,
    to: FloorPoint,
) -> Result<EngineRoom, EngineFailure> {
    edited(RoomShape::from(room).with_corner_moved(corner as usize, to.into()))
}

/// Gives a wall an exact length and keeps right angles.
#[flutter_rust_bridge::frb(sync)]
pub fn set_wall_length(
    room: EngineRoom,
    wall: u32,
    length: f64,
) -> Result<EngineRoom, EngineFailure> {
    edited(RoomShape::from(room).with_wall_length(wall as usize, length))
}

/// Splits a wall in two at `offset` from its first corner.
#[flutter_rust_bridge::frb(sync)]
pub fn add_corner(room: EngineRoom, wall: u32, offset: f64) -> Result<EngineRoom, EngineFailure> {
    edited(RoomShape::from(room).with_corner_added(wall as usize, offset))
}

/// Removes a corner and joins its walls.
#[flutter_rust_bridge::frb(sync)]
pub fn remove_corner(room: EngineRoom, corner: u32) -> Result<EngineRoom, EngineFailure> {
    edited(RoomShape::from(room).with_corner_removed(corner as usize))
}

/// Adjusts a dragged corner so walls end up square.
#[flutter_rust_bridge::frb(sync)]
pub fn snap_corner(
    room: EngineRoom,
    corner: u32,
    to: FloorPoint,
    tolerance: f64,
) -> Result<SnappedCorner, EngineFailure> {
    let snap = geometry::snap_corner(&room.into(), corner as usize, to.into(), tolerance)?;
    Ok(SnappedCorner {
        position: snap.position.into(),
        aligned: snap.aligned,
    })
}

/// Builds the room in 3D. `closed` are the openings that let no light in: all
/// but the windows.
#[flutter_rust_bridge::frb(sync)]
pub fn build_room_meshes(
    room: EngineRoom,
    closed: Vec<u32>,
) -> Result<EngineRoomMeshes, EngineFailure> {
    let shape = room.into();
    let mut meshes = geometry::room_meshes(&shape)?;
    meshes.close(&shape, &indices(&closed));
    Ok(EngineRoomMeshes {
        floor: meshes.floor.into(),
        walls: meshes.walls.into(),
        base: meshes.base.into(),
        light_blockers: meshes.light_blockers.into(),
    })
}
