import 'dart:math' as math;
import 'dart:typed_data';

import '../model/room.dart';
import 'generated/api/outline.dart' as rust;
import 'generated/api/room.dart' as rust;
import 'generated/frb_generated.dart';

export 'generated/api/failure.dart' show EngineFailure, EngineProblem;
export 'generated/api/outline.dart' show EngineMeasured, OutlineReport;
export 'generated/api/room.dart' show EngineMesh, EngineRoomMeshes;

/// How far a length read from a tape measure may be off, in metres.
const typedUncertainty = 0.005;

/// Corner error that gives each typed wall [typedUncertainty]. A wall has two
/// corners, and their errors add as the root of the sum of squares.
const _drawnCornerUncertainty = typedUncertainty / math.sqrt2;

/// Loads the Rust library. Call once before the first measurement.
Future<void> loadEngine() => EngineLibrary.init();

// Everything below throws EngineFailure when the room cannot exist.

/// Wall lengths and floor area.
rust.OutlineReport measureRoom(Room room) => rust.measureOutline(
  corners: _points(room.corners),
  cornerUncertaintyM: room.cornerUncertainty,
  scaleUncertainty: room.scaleUncertainty,
  typedWalls: Uint32List.fromList([...room.typedWalls]),
  guessedWalls: Uint32List.fromList([...room.guessedWalls]),
);

Room drawRectangle({
  required double width,
  required double depth,
  required double ceilingHeight,
}) => _drawn(
  rust.rectangleRoom(width: width, depth: depth, ceilingHeight: ceilingHeight),
);

/// A rectangle with a smaller one cut from the far right corner.
Room drawLShape({
  required double width,
  required double depth,
  required double cutWidth,
  required double cutDepth,
  required double ceilingHeight,
}) => _drawn(
  rust.lShapedRoom(
    width: width,
    depth: depth,
    cutWidth: cutWidth,
    cutDepth: cutDepth,
    ceilingHeight: ceilingHeight,
  ),
);

void checkRoom(Room room) => rust.checkRoom(room: toEngineRoom(room));

Room moveCorner(Room room, int corner, Corner to) => _edited(
  room,
  rust.moveCorner(room: toEngineRoom(room), corner: corner, to: _point(to)),
);

/// Sets the exact length of a wall, as read from a tape measure. The next wall
/// slides along, so right angles stay right angles.
Room setWallLength(Room room, int wall, double length) {
  final after = _edited(
    room,
    rust.setWallLength(room: toEngineRoom(room), wall: wall, length: length),
  );
  final count = after.corners.length;
  return after.copyWith(
    typedWalls: {...after.typedWalls, wall},
    // Its length says where the walls at both ends stand.
    guessedWalls: {...after.guessedWalls}
      ..remove((wall + 1) % count)
      ..remove((wall + count - 1) % count),
  );
}

/// Splits [wall] in two, [offset] metres from its first corner.
Room addCorner(Room room, int wall, double offset) =>
    _edited(
      room,
      rust.addCorner(room: toEngineRoom(room), wall: wall, offset: offset),
    ).copyWith(
      guessedWalls: {
        for (final guessed in room.guessedWalls) ...[
          if (guessed <= wall) guessed,
          if (guessed >= wall) guessed + 1,
        ],
      },
    );

Room removeCorner(Room room, int corner) {
  final last = room.corners.length - 2;
  return _edited(
    room,
    rust.removeCorner(room: toEngineRoom(room), corner: corner),
  ).copyWith(
    guessedWalls: {
      for (final guessed in room.guessedWalls)
        if (guessed < corner)
          guessed
        else if (guessed == 0)
          last
        else
          guessed - 1,
    },
  );
}

/// Lines a dragged corner up with its neighbours when it is within
/// [tolerance] metres. `aligned` is true when it did.
({Corner position, bool aligned}) snapCorner(
  Room room,
  int corner,
  Corner to, {
  required double tolerance,
}) {
  final snap = rust.snapCorner(
    room: toEngineRoom(room),
    corner: corner,
    to: _point(to),
    tolerance: tolerance,
  );
  return (
    position: Corner(snap.position.x, snap.position.z),
    aligned: snap.aligned,
  );
}

rust.EngineRoomMeshes buildRoomMeshes(Room room) => rust.buildRoomMeshes(
  room: toEngineRoom(room),
  // Only windows let the sun in.
  closed: Uint32List.fromList([
    for (final (index, opening) in room.openings.indexed)
      if (opening.kind != OpeningKind.window) index,
  ]),
);

rust.FloorPoint _point(Corner c) => rust.FloorPoint(x: c.x, z: c.z);

List<rust.FloorPoint> _points(List<Corner> corners) => [
  for (final corner in corners) _point(corner),
];

rust.EngineRoom toEngineRoom(Room room) => rust.EngineRoom(
  corners: _points(room.corners),
  ceilingHeight: room.ceilingHeight.value,
  openings: [
    for (final o in room.openings)
      rust.EngineOpening(
        wall: o.wallIndex,
        offset: o.offset,
        width: o.width,
        height: o.height,
        sill: o.sillHeight,
      ),
  ],
);

List<Corner> cornersOf(rust.EngineRoom room) => [
  for (final p in room.corners) Corner(p.x, p.z),
];

Room _drawn(rust.EngineRoom room) => Room(
  corners: cornersOf(room),
  cornerUncertainty: _drawnCornerUncertainty,
  scaleUncertainty: 0,
  ceilingHeight: Measurement(
    room.ceilingHeight,
    uncertainty: typedUncertainty,
    source: MeasurementSource.typed,
  ),
  openings: const [],
  scanTier: ScanTier.drawn,
);

/// Rust keeps the order of the openings, so each one gets its new place and
/// keeps its kind, hinge and swing.
Room _edited(Room before, rust.EngineRoom after) => before.copyWith(
  // Whoever changes the number of walls says which are guessed now.
  guessedWalls: before.corners.length == after.corners.length ? null : const {},
  corners: cornersOf(after),
  typedWalls: _stillTyped(before, cornersOf(after)),
  openings: [
    for (final (index, o) in before.openings.indexed)
      o.copyWith(
        wallIndex: after.openings[index].wall,
        offset: after.openings[index].offset,
      ),
  ],
);

/// The walls that kept their measured length through an edit.
Set<int> _stillTyped(Room before, List<Corner> after) {
  double length(List<Corner> corners, int wall) {
    final (a, b) = (corners[wall], corners[(wall + 1) % corners.length]);
    return math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.z - a.z, 2));
  }

  // Adding or removing a corner moves no other corner, but renumbers walls.
  final isRenumbered = before.corners.length != after.length;
  int? now(int wall) {
    if (!isRenumbered) return wall;
    final corners = before.corners;
    final start = after.indexOf(corners[wall]);
    final end = after.indexOf(corners[(wall + 1) % corners.length]);
    return start >= 0 && end == (start + 1) % after.length ? start : null;
  }

  return {
    for (final wall in before.typedWalls)
      if (now(wall) case final same?
          when (length(before.corners, wall) - length(after, same)).abs() <
              1e-6)
        same,
  };
}
