import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../model/design.dart';
import '../model/room.dart';
import '../plan/plan_target.dart';
import '../units/display_measure.dart';

/// Points of 1/72 inch in a metre.
const pointsPerMetre = 72 / 0.0254;

/// How a plan goes on paper: 1 metre in the room is 1/[ratio] metre there.
@immutable
class PlanScale {
  const PlanScale(this.ratio, this.page);

  /// The largest usual scale at which a drawing of [metres] fits, with
  /// [padding] points around it. [taken] is the space other things need.
  factory PlanScale.fit(
    Size metres, {
    required LengthUnit unit,
    required double padding,
    required Size taken,
  }) {
    final (page, ratios) = switch (unit) {
      LengthUnit.centimetres => (_a4, _metric),
      LengthUnit.inches => (_letter, _imperial),
    };
    for (final ratio in ratios) {
      for (final paper in [page, page.flipped]) {
        final need =
            metres * (pointsPerMetre / ratio) +
            Offset(taken.width + 2 * padding, taken.height + 2 * padding);
        if (need.width <= paper.width && need.height <= paper.height) {
          return PlanScale(ratio, paper);
        }
      }
    }
    return PlanScale(ratios.last, page);
  }

  final int ratio;
  final Size page;

  double get pointsPerMetreOfRoom => pointsPerMetre / ratio;

  /// Never translated: scales are written the same way everywhere.
  String get name => '1:$ratio';

  static const _a4 = Size(210 / 25.4 * 72, 297 / 25.4 * 72);
  static const _letter = Size(612, 792);

  // Easy to work out in the head, or found on common scale rulers.
  static const _metric = [20, 25, 30, 40, 50, 75, 100, 200, 500];

  // 1/2, 3/8, 1/4, 3/16, 1/8, 1/16 and 1/32 inch to a foot.
  static const _imperial = [24, 32, 48, 64, 96, 192, 384];
}

/// Everything a plan of [design] draws, in metres: the room, doors that open
/// outwards, and furniture that sticks out.
Rect planBounds(Design design) {
  final room = design.room;
  final points = [for (final c in room.corners) Offset(c.x, c.z)];
  for (final door in room.openings) {
    if (door.swing != DoorSwing.outward) continue;
    final line = openingLine(room, door);
    final along = wallDirection(room, door.wallIndex);
    final out = Offset(along.dy, -along.dx) * door.width;
    points.addAll([line.start + out, line.end + out]);
  }
  for (final item in design.items) {
    final (s, c) = (math.sin(item.rotation), math.cos(item.rotation));
    for (final (x, z) in const [(-1, -1), (-1, 1), (1, -1), (1, 1)]) {
      final (dx, dz) = (x * item.size.width / 2, z * item.size.depth / 2);
      points.add(Offset(item.x + dx * c + dz * s, item.z - dx * s + dz * c));
    }
  }
  final xs = points.map((p) => p.dx);
  final zs = points.map((p) => p.dy);
  return Rect.fromLTRB(
    xs.reduce(math.min),
    zs.reduce(math.min),
    xs.reduce(math.max),
    zs.reduce(math.max),
  );
}
