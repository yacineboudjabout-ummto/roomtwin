import 'dart:typed_data';

import '../furniture/catalog.dart' show kindOf;
import '../model/design.dart';
import '../model/item.dart';
import '../model/room.dart';
import 'generated/api/furniture.dart' as rust;
import 'generated/api/outline.dart' as rust;
import 'room_engine.dart';

export 'generated/api/furniture.dart'
    show
        EngineAxis,
        EngineDelivery,
        EngineFit,
        EngineGap,
        EngineItemKind,
        EngineItemMesh,
        EnginePlanShape,
        EngineRole,
        EngineVector,
        EngineVerdict,
        monitorPanel;

// Everything below throws EngineFailure when a size or room is impossible.

/// Checks one item against the room and everything in it.
rust.EngineFit checkFit(Design design, int index) => rust.checkFit(
  room: toEngineRoom(design.room),
  doors: toEngineDoors(design.room),
  items: toEngineItems(design.items),
  index: index,
  accuracy: _accuracy(design.room),
);

/// Is the item somewhere it cannot be, or in a space too small for it?
bool isInConflict(rust.EngineFit fit) =>
    fit.overlap != null || fit.verdict == rust.EngineVerdict.tooBig;

/// Can it be carried through a door? Null when there is no door yet, or when
/// the item rolls or folds up.
rust.EngineDelivery? checkDelivery(Design design, int index) =>
    rust.checkDelivery(
      room: toEngineRoom(design.room),
      item: _itemToRust(design.items[index]),
      accuracy: _accuracy(design.room),
    );

/// False for things that roll or fold up, which any door lets through.
bool needsDelivery(Item item) => switch (kindOf(item.catalogId)) {
  rust.EngineItemKind.rug || rust.EngineItemKind.ledStrip => false,
  _ => true,
};

/// Adds an item, last in the list, in the first good place. `found` is false
/// when there is none.
({Design design, bool found}) addItem(Design design, Item item) {
  final added = rust.addItem(
    room: toEngineRoom(design.room),
    doors: toEngineDoors(design.room),
    items: toEngineItems(design.items),
    item: _itemToRust(item),
  );
  return (
    design: design.copyWith(
      items: itemsFromRust([...design.items, item], added.items),
    ),
    found: added.found,
  );
}

/// Moves an item to a point on the floor. Within [tolerance] metres it clicks
/// onto walls and furniture.
({Design design, bool snapped}) placeItem(
  Design design,
  int index,
  double x,
  double z, {
  required double tolerance,
}) {
  final placed = rust.placeItem(
    room: toEngineRoom(design.room),
    items: toEngineItems(design.items),
    index: index,
    to: rust.FloorPoint(x: x, z: z),
    tolerance: tolerance,
  );
  return (
    design: design.copyWith(items: itemsFromRust(design.items, placed.items)),
    snapped: placed.snapped,
  );
}

/// Turns an item by quarter [turns], counter-clockwise seen from above.
Design turnItem(Design design, int index, int turns) => design.copyWith(
  items: itemsFromRust(
    design.items,
    rust.turnItem(
      room: toEngineRoom(design.room),
      items: toEngineItems(design.items),
      index: index,
      turns: turns,
    ),
  ),
);

/// Changes a size. Sides that touch something keep touching it.
Design resizeItem(Design design, int index, ItemSize size) => design.copyWith(
  items: itemsFromRust(
    design.items,
    rust.resizeItem(
      room: toEngineRoom(design.room),
      items: toEngineItems(design.items),
      index: index,
      width: size.width,
      depth: size.depth,
      height: size.height,
    ),
  ),
);

/// Removes an item. What stood on it goes to whatever is below.
Design removeItem(Design design, int index) => design.copyWith(
  items: itemsFromRust(
    [...design.items]..removeAt(index),
    rust.removeItem(items: toEngineItems(design.items), index: index),
  ),
);

/// The first item hit by a ray, for tapping in 3D.
int? pickItem(
  List<Item> items,
  rust.EngineVector eye,
  rust.EngineVector direction,
) => rust.pickItem(items: toEngineItems(items), eye: eye, direction: direction);

List<rust.EngineItemMesh> buildItemMeshes(
  rust.EngineItemKind kind,
  ItemSize size,
) => rust.buildItemMeshes(
  kind: kind,
  width: size.width,
  depth: size.depth,
  height: size.height,
);

/// The item for a flat drawing seen from the front right and above: one mesh
/// per part, to be painted in this order.
List<rust.EngineItemMesh> buildItemDrawing(
  rust.EngineItemKind kind,
  ItemSize size,
) => rust.buildItemDrawing(
  kind: kind,
  width: size.width,
  depth: size.depth,
  height: size.height,
);

/// The item seen from above, lowest parts first.
List<rust.EnginePlanShape> itemPlan(rust.EngineItemKind kind, ItemSize size) =>
    rust.itemPlan(
      kind: kind,
      width: size.width,
      depth: size.depth,
      height: size.height,
    );

rust.EngineAccuracy _accuracy(Room room) => rust.EngineAccuracy(
  cornerM: room.cornerUncertainty,
  scale: room.scaleUncertainty,
  ceilingM: room.ceilingHeight.uncertainty,
  itemM: typedUncertainty,
  typedWalls: Uint32List.fromList([...room.typedWalls]),
  guessedWalls: Uint32List.fromList([...room.guessedWalls]),
);

List<rust.EngineDoor> toEngineDoors(Room room) => [
  for (final (index, opening) in room.openings.indexed)
    if (opening.kind == OpeningKind.door)
      rust.EngineDoor(
        opening: index,
        // Seen from inside, the wall's first corner is on the left.
        hingeAtStart: opening.hinge == HingeSide.left,
        inward: opening.swing == DoorSwing.inward,
      ),
];

rust.EngineItem _itemToRust(Item item) => rust.EngineItem(
  kind: kindOf(item.catalogId),
  width: item.size.width,
  depth: item.size.depth,
  height: item.size.height,
  x: item.x,
  y: item.y,
  z: item.z,
  rotation: item.rotation,
  locked: item.locked,
);

List<rust.EngineItem> toEngineItems(List<Item> items) => [
  for (final item in items) _itemToRust(item),
];

/// Rust keeps the order, so each item gets its new place and size and keeps
/// its name and catalog id.
List<Item> itemsFromRust(List<Item> before, List<rust.EngineItem> after) => [
  for (final (index, item) in before.indexed)
    item.copyWith(
      size: ItemSize(
        width: after[index].width,
        depth: after[index].depth,
        height: after[index].height,
      ),
      x: after[index].x,
      y: after[index].y,
      z: after[index].z,
      rotation: after[index].rotation,
    ),
];
