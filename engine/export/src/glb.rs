use furniture::{Item, Role, item_meshes};
use geometry::{Mesh, RoomError, RoomShape, room_meshes};
use serde_json::{Value, json};

// From the glTF 2.0 specification.
const MAGIC: &[u8; 4] = b"glTF";
const VERSION: u32 = 2;
const JSON_CHUNK: &[u8; 4] = b"JSON";
const BINARY_CHUNK: &[u8; 4] = b"BIN\0";
const FLOAT: u32 = 5126;
const UNSIGNED_INT: u32 = 5125;
const VERTICES: u32 = 34962;
const TRIANGLES: u32 = 34963;

/// How a surface looks.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Material {
    /// Linear red, green and blue from 0 to 1.
    pub color: [f32; 3],
    /// 0 is a mirror, 1 is chalk.
    pub roughness: f32,
}

impl Material {
    /// Without any shine.
    pub const fn matt(color: [f32; 3]) -> Self {
        Self {
            color,
            roughness: 0.9,
        }
    }
}

/// The look of everything in a room.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Palette {
    /// The floor.
    pub floor: Material,
    /// The inside of the walls.
    pub walls: Material,
    /// The thickness of the walls, seen from above.
    pub base: Material,
    /// In the order of [`Role`].
    pub roles: [Material; 6],
}

/// The room and its furniture as one binary glTF file, in metres. Each item is a
/// node with its own name, so it can be moved in other programs.
pub fn room_glb(
    room: &RoomShape,
    items: &[(Item, String)],
    palette: &Palette,
) -> Result<Vec<u8>, RoomError> {
    let meshes = room_meshes(room)?;
    let mut file = File::default();
    let looks = [palette.floor, palette.walls, palette.base];
    for look in looks.iter().chain(&palette.roles) {
        file.material(*look);
    }
    for (material, (name, mesh)) in [
        ("Floor", &meshes.floor),
        ("Walls", &meshes.walls),
        ("Wall base", &meshes.base),
    ]
    .into_iter()
    .enumerate()
    {
        file.node(name, json!({}), &[(material, mesh)]);
    }
    for (item, name) in items {
        let parts = item_meshes(item.kind, item.size);
        let parts: Vec<_> = parts
            .iter()
            .map(|(role, mesh)| (looks.len() + role_index(*role), mesh))
            .collect();
        let half = item.rotation / 2.0;
        let place = json!({
            "translation": item.position.to_array(),
            "rotation": [0.0, half.sin(), 0.0, half.cos()],
        });
        file.node(name, place, &parts);
    }
    Ok(file.finish())
}

fn role_index(role: Role) -> usize {
    match role {
        Role::Frame => 0,
        Role::Surface => 1,
        Role::Soft => 2,
        Role::Screen => 3,
        Role::Leaf => 4,
        Role::Glow => 5,
    }
}

/// A glTF file under construction.
#[derive(Debug, Default)]
struct File {
    binary: Vec<u8>,
    views: Vec<Value>,
    accessors: Vec<Value>,
    materials: Vec<Value>,
    meshes: Vec<Value>,
    nodes: Vec<Value>,
}

impl File {
    fn material(&mut self, look: Material) {
        let [r, g, b] = look.color;
        self.materials.push(json!({
            "pbrMetallicRoughness": {
                "baseColorFactor": [r, g, b, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": look.roughness,
            },
        }));
    }

    /// Adds a named node. `place` holds its translation and rotation.
    fn node(&mut self, name: &str, mut place: Value, parts: &[(usize, &Mesh)]) {
        let primitives: Vec<_> = parts
            .iter()
            .filter(|(_, mesh)| !mesh.indices.is_empty())
            .map(|(material, mesh)| {
                json!({
                    "attributes": {
                        "POSITION": self.vectors(&mesh.positions, true),
                        "NORMAL": self.vectors(&mesh.normals, false),
                    },
                    "indices": self.indices(&mesh.indices),
                    "material": material,
                })
            })
            .collect();
        if primitives.is_empty() {
            return;
        }
        place["name"] = json!(name);
        place["mesh"] = json!(self.meshes.len());
        self.meshes.push(json!({ "primitives": primitives }));
        self.nodes.push(place);
    }

    fn vectors(&mut self, values: &[f32], has_limits: bool) -> usize {
        let bytes = values.iter().flat_map(|v| v.to_le_bytes());
        let view = self.view(bytes, VERTICES);
        let mut accessor = json!({
            "bufferView": view,
            "componentType": FLOAT,
            "count": values.len() / 3,
            "type": "VEC3",
        });
        if has_limits {
            let limit = |start: f32, pick: fn(f32, f32) -> f32| {
                values
                    .as_chunks::<3>()
                    .0
                    .iter()
                    .fold([start; 3], |known, p| {
                        [0, 1, 2].map(|axis| pick(known[axis], p[axis]))
                    })
            };
            accessor["min"] = json!(limit(f32::INFINITY, f32::min));
            accessor["max"] = json!(limit(f32::NEG_INFINITY, f32::max));
        }
        self.accessors.push(accessor);
        self.accessors.len() - 1
    }

    fn indices(&mut self, values: &[u32]) -> usize {
        let bytes = values.iter().flat_map(|v| v.to_le_bytes());
        let view = self.view(bytes, TRIANGLES);
        self.accessors.push(json!({
            "bufferView": view,
            "componentType": UNSIGNED_INT,
            "count": values.len(),
            "type": "SCALAR",
        }));
        self.accessors.len() - 1
    }

    /// All values have four bytes, so every view starts where it may.
    fn view(&mut self, bytes: impl Iterator<Item = u8>, target: u32) -> usize {
        let start = self.binary.len();
        self.binary.extend(bytes);
        self.views.push(json!({
            "buffer": 0,
            "byteOffset": start,
            "byteLength": self.binary.len() - start,
            "target": target,
        }));
        self.views.len() - 1
    }

    fn finish(mut self) -> Vec<u8> {
        let children: Vec<_> = (0..self.nodes.len()).collect();
        self.nodes
            .push(json!({ "name": "Room", "children": children }));
        let document = json!({
            "asset": { "version": "2.0", "generator": "RoomTwin" },
            "scene": 0,
            "scenes": [{ "nodes": [self.nodes.len() - 1] }],
            "nodes": self.nodes,
            "meshes": self.meshes,
            "materials": self.materials,
            "accessors": self.accessors,
            "bufferViews": self.views,
            "buffers": [{ "byteLength": self.binary.len() }],
        });
        let mut text = document.to_string().into_bytes();
        text.resize(text.len().next_multiple_of(4), b' ');
        self.binary.resize(self.binary.len().next_multiple_of(4), 0);
        let length = 12 + 8 + text.len() + 8 + self.binary.len();
        let mut file = Vec::with_capacity(length);
        file.extend(MAGIC);
        file.extend(VERSION.to_le_bytes());
        file.extend((length as u32).to_le_bytes());
        for (kind, data) in [(JSON_CHUNK, &text), (BINARY_CHUNK, &self.binary)] {
            file.extend((data.len() as u32).to_le_bytes());
            file.extend(kind);
            file.extend(data);
        }
        file
    }
}
