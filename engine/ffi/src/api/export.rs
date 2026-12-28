//! Files for other programs.

use ::export::{Material, Palette};

use super::{
    failure::EngineFailure,
    furniture::{EngineItem, to_items},
    room::EngineRoom,
};

/// An item, and what it is called in the file.
#[derive(Debug, Clone, PartialEq)]
pub struct EngineNamedItem {
    pub item: EngineItem,
    pub name: String,
}

/// How a surface looks. Linear colours from 0 to 1.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EngineMaterial {
    pub red: f32,
    pub green: f32,
    pub blue: f32,
    /// 0 is a mirror, 1 is chalk.
    pub roughness: f32,
}

/// The look of the room, and of every part furniture is made of.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EnginePalette {
    pub floor: EngineMaterial,
    pub walls: EngineMaterial,
    pub base: EngineMaterial,
    pub frame: EngineMaterial,
    pub surface: EngineMaterial,
    pub soft: EngineMaterial,
    pub screen: EngineMaterial,
    pub leaf: EngineMaterial,
    pub glow: EngineMaterial,
}

/// The room and its furniture as a binary glTF file.
pub fn room_glb(
    room: EngineRoom,
    items: Vec<EngineNamedItem>,
    palette: EnginePalette,
) -> Result<Vec<u8>, EngineFailure> {
    let (items, names): (Vec<_>, Vec<_>) = items.into_iter().map(|i| (i.item, i.name)).unzip();
    let items: Vec<_> = to_items(items)?.into_iter().zip(names).collect();
    Ok(::export::room_glb(&room.into(), &items, &palette.into())?)
}

impl From<EngineMaterial> for Material {
    fn from(m: EngineMaterial) -> Self {
        Self {
            color: [m.red, m.green, m.blue],
            roughness: m.roughness,
        }
    }
}

impl From<EnginePalette> for Palette {
    fn from(p: EnginePalette) -> Self {
        Self {
            floor: p.floor.into(),
            walls: p.walls.into(),
            base: p.base.into(),
            roles: [p.frame, p.surface, p.soft, p.screen, p.leaf, p.glow].map(Into::into),
        }
    }
}
