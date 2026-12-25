import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/engine.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  Matcher problem(EngineProblem p) =>
      throwsA(isA<EngineFailure>().having((f) => f.problem, 'problem', p));

  test('a drawn room is as exact as a tape measure, and says so', () {
    final room = drawRectangle(width: 4.2, depth: 3.1, ceilingHeight: 2.5);
    expect(room.scanTier, ScanTier.drawn);
    expect(room.ceilingHeight.source, MeasurementSource.typed);
    final report = measureRoom(room);
    expect(report.walls.first.value, closeTo(4.2, 1e-9));
    expect(report.walls.first.uncertainty, closeTo(0.005, 1e-9));
  });

  test('an L-shaped room has six walls', () {
    final room = drawLShape(
      width: 4,
      depth: 4,
      cutWidth: 2,
      cutDepth: 1.5,
      ceilingHeight: 2.5,
    );
    expect(room.corners, hasLength(6));
    expect(measureRoom(room).area.value, closeTo(13, 1e-9));
  });

  test('editing a wall keeps everything Rust does not know about', () {
    final before = rectangularRoom();
    final after = setWallLength(before, 0, 5);
    expect(after.corners[1], const Corner(5, 0));
    expect(after.heading, before.heading);
    expect(after.scanTier, before.scanTier);
    expect(after.openings[1].hinge, HingeSide.left);
    expect(after.openings[1].swing, DoorSwing.inward);
    // The door stays where it was, now further from the moved corner.
    expect(after.openings[1].offset, closeTo(1.1, 1e-9));
  });

  test('corners can be moved, added and removed', () {
    final room = rectangularRoom(openings: const []);
    final moved = moveCorner(room, 2, const Corner(4.5, 3.4));
    expect(moved.corners[2], const Corner(4.5, 3.4));
    final split = addCorner(room, 0, 2);
    expect(split.corners, hasLength(5));
    expect(removeCorner(split, 1).corners, room.corners);
  });

  test('a refused edit names the problem', () {
    final room = rectangularRoom();
    expect(
      () => setWallLength(room, 0, 0.05),
      problem(EngineProblem.wallTooShort),
    );
    expect(
      () => moveCorner(room, 2, const Corner(1, -1)),
      problem(EngineProblem.wallsCross),
    );
    expect(
      () => removeCorner(room, 0),
      problem(EngineProblem.cornerHoldsOpening),
    );
    expect(
      () => checkRoom(room.copyWith(openings: [window(), window()])),
      problem(EngineProblem.openingsOverlap),
    );
  });

  test('Rust builds 3D meshes the renderer accepts', () {
    final meshes = buildRoomMeshes(rectangularRoom());
    for (final m in [
      meshes.floor,
      meshes.walls,
      meshes.base,
      meshes.lightBlockers,
    ]) {
      expect(m.indices, isNotEmpty);
      expect(m.normals, hasLength(m.positions.length));
      expect(m.indices.every((i) => i < m.positions.length ~/ 3), isTrue);
    }
  });
}
