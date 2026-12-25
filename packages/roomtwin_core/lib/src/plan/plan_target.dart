import 'package:flutter/widgets.dart';

import '../model/room.dart';
import 'plan_viewport.dart';

/// Something on the plan that can be selected.
@immutable
sealed class PlanTarget {
  const PlanTarget(this.index);

  final int index;

  @override
  bool operator ==(Object other) =>
      other is PlanTarget &&
      other.runtimeType == runtimeType &&
      other.index == index;

  @override
  int get hashCode => Object.hash(runtimeType, index);
}

class CornerTarget extends PlanTarget {
  const CornerTarget(super.index);
}

class WallTarget extends PlanTarget {
  const WallTarget(super.index);
}

class OpeningTarget extends PlanTarget {
  const OpeningTarget(super.index);
}

/// Half a comfortable touch target, in logical pixels.
const _reach = 24.0;

/// What a finger at [point] means. Small things win over large ones.
PlanTarget? findTarget(Room room, PlanViewport view, Offset point) {
  T? nearest<T>(Iterable<(T, double)> candidates) {
    (T, double)? best;
    for (final candidate in candidates) {
      if (candidate.$2 <= _reach && candidate.$2 < (best?.$2 ?? _reach + 1)) {
        best = candidate;
      }
    }
    return best?.$1;
  }

  return nearest([
        for (final (i, corner) in room.corners.indexed)
          (CornerTarget(i), (view.toScreen(corner) - point).distance),
      ]) ??
      nearest([
        for (final (i, opening) in room.openings.indexed)
          (
            OpeningTarget(i),
            _distance(point, openingLine(room, opening), view),
          ),
      ]) ??
      nearest([
        for (var i = 0; i < room.corners.length; i++)
          (WallTarget(i), _distance(point, wallLine(room, i), view)),
      ]);
}

/// A line on the floor, in metres.
typedef FloorLine = ({Offset start, Offset end});

FloorLine wallLine(Room room, int wall) {
  final a = room.corners[wall];
  final b = room.corners[(wall + 1) % room.corners.length];
  return (start: Offset(a.x, a.z), end: Offset(b.x, b.z));
}

/// Direction from the first corner of a wall to the second, length 1.
Offset wallDirection(Room room, int wall) {
  final line = wallLine(room, wall);
  final along = line.end - line.start;
  return along / along.distance;
}

FloorLine openingLine(Room room, Opening opening) {
  final start = wallLine(room, opening.wallIndex).start;
  final along = wallDirection(room, opening.wallIndex);
  return (
    start: start + along * opening.offset,
    end: start + along * (opening.offset + opening.width),
  );
}

double _distance(Offset point, FloorLine line, PlanViewport view) {
  Offset screen(Offset p) => view.toScreen(Corner(p.dx, p.dy));
  final (a, b) = (screen(line.start), screen(line.end));
  final along = b - a;
  final v = point - a;
  final t = ((v.dx * along.dx + v.dy * along.dy) / along.distanceSquared).clamp(
    0.0,
    1.0,
  );
  return (point - (a + along * t)).distance;
}
