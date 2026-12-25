import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../model/item.dart';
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

class ItemTarget extends PlanTarget {
  const ItemTarget(super.index);
}

/// Half a comfortable touch target, in logical pixels.
const _reach = 24.0;

/// What a finger at [point] means. Small things win over large ones.
PlanTarget? findTarget(
  Room room,
  PlanViewport view,
  Offset point, {
  List<Item> items = const [],
}) {
  T? nearest<T>(Iterable<(T, double)> candidates) {
    (T, double)? best;
    for (final candidate in candidates) {
      if (candidate.$2 <= _reach && candidate.$2 < (best?.$2 ?? _reach + 1)) {
        best = candidate;
      }
    }
    return best?.$1;
  }

  // Furniture first: someone moving a desk out of a corner must not drag the
  // corner of the room along.
  final onItem = _itemAt(items, view, point, slack: 0);
  if (onItem != null) return ItemTarget(onItem);

  return nearest([
        for (final (i, corner) in room.corners.indexed)
          (CornerTarget(i), (view.toScreen(corner) - point).distance),
      ]) ??
      switch (_itemAt(items, view, point, slack: _reach * 0.7)) {
        final index? => ItemTarget(index),
        null => null,
      } ??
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

/// The item under a finger. The highest one wins, so a monitor can be taken
/// off its desk. [slack] widens items smaller than a fingertip, in pixels.
int? _itemAt(
  List<Item> items,
  PlanViewport view,
  Offset point, {
  required double slack,
}) {
  final floor = view.toRoom(point);
  int? best;
  for (final (index, item) in items.indexed) {
    final (dx, dz) = (floor.x - item.x, floor.z - item.z);
    final (s, c) = (math.sin(item.rotation), math.cos(item.rotation));
    double reach(double size) => math.max(size / 2, slack / view.scale);
    final inside =
        (dx * c - dz * s).abs() <= reach(item.size.width) &&
        (dx * s + dz * c).abs() <= reach(item.size.depth);
    if (inside && (best == null || _isAbove(item, items[best]))) best = index;
  }
  return best;
}

bool _isAbove(Item a, Item b) {
  if (a.y != b.y) return a.y > b.y;
  // On the same level, the smaller one is easier to miss.
  return a.size.width * a.size.depth < b.size.width * b.size.depth;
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
