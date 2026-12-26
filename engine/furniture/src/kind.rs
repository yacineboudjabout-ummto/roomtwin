/// What an item is. Decides its shape and where it can stand.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[allow(missing_docs)] // The names say it all.
pub enum ItemKind {
    Desk,
    StandingDesk,
    /// An L-shaped desk with its short side on the left.
    CornerDesk,
    /// An L-shaped desk with its short side on the right.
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
    /// A plain box of any size.
    Custom,
}

/// Every kind there is.
pub const ALL_KINDS: [ItemKind; 30] = [
    ItemKind::Desk,
    ItemKind::StandingDesk,
    ItemKind::CornerDesk,
    ItemKind::CornerDeskRight,
    ItemKind::Table,
    ItemKind::RoundTable,
    ItemKind::CoffeeTable,
    ItemKind::OfficeChair,
    ItemKind::DiningChair,
    ItemKind::Stool,
    ItemKind::Armchair,
    ItemKind::Sofa,
    ItemKind::Bed,
    ItemKind::Wardrobe,
    ItemKind::Bookcase,
    ItemKind::WallShelf,
    ItemKind::Drawers,
    ItemKind::TvStand,
    ItemKind::Monitor,
    ItemKind::MonitorArm,
    ItemKind::PcTower,
    ItemKind::Laptop,
    ItemKind::Speaker,
    ItemKind::Rug,
    ItemKind::FloorPlant,
    ItemKind::SmallPlant,
    ItemKind::FloorLamp,
    ItemKind::DeskLamp,
    ItemKind::LedStrip,
    ItemKind::Custom,
];

/// Where an item normally goes.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Mount {
    /// On the floor.
    Floor,
    /// On a desk, table or cabinet when there is one below it, else the floor.
    Surface,
    /// Against a wall, at a height the user chooses.
    Wall,
}

impl ItemKind {
    /// Where this kind normally goes.
    pub fn mount(self) -> Mount {
        match self {
            Self::Monitor
            | Self::MonitorArm
            | Self::Laptop
            | Self::Speaker
            | Self::SmallPlant
            | Self::DeskLamp
            | Self::LedStrip => Mount::Surface,
            Self::WallShelf => Mount::Wall,
            _ => Mount::Floor,
        }
    }

    /// True for things others may stand on without colliding.
    pub fn lies_flat(self) -> bool {
        self == Self::Rug
    }

    /// True for things stuck onto others. They need no space of their own.
    pub fn is_glued_on(self) -> bool {
        self == Self::LedStrip
    }

    /// False for things that roll or fold up, so a door cannot stop them.
    pub fn is_rigid(self) -> bool {
        !matches!(self, Self::Rug | Self::LedStrip)
    }
}
