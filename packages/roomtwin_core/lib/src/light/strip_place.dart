import 'dart:math' as math;

import '../engine/furniture_engine.dart';
import '../furniture/catalog.dart';
import '../model/design.dart';
import '../model/item.dart';

/// Where an LED strip is stuck.
enum StripPlace { ceiling, desk, screen }

/// Moves a strip along the nearest wall under the ceiling, or behind the
/// nearest desk or screen. Null when there is no desk or screen.
Design? placeStrip(Design design, int index, StripPlace place) {
  final strip = design.items[index];
  final placed = switch (place) {
    StripPlace.ceiling => _alongCeiling(design, strip),
    StripPlace.desk => _behind(design, strip, const {
      EngineItemKind.desk,
      EngineItemKind.standingDesk,
      EngineItemKind.cornerDesk,
      EngineItemKind.cornerDeskRight,
      EngineItemKind.table,
      EngineItemKind.tvStand,
    }, height: 0.9),
    StripPlace.screen => _behind(design, strip, const {
      EngineItemKind.monitor,
      EngineItemKind.monitorArm,
    }, height: 0.6),
  };
  if (placed == null) return null;
  return design.copyWith(items: [...design.items]..[index] = placed);
}

Item _alongCeiling(Design design, Item strip) {
  final corners = design.room.corners;
  Item? best;
  var nearest = double.infinity;
  for (final (i, a) in corners.indexed) {
    final b = corners[(i + 1) % corners.length];
    final length = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.z - a.z, 2));
    final (alongX, alongZ) = ((b.x - a.x) / length, (b.z - a.z) / length);
    // Inwards, as corners run counter-clockwise in (x, z).
    final (inX, inZ) = (-alongZ, alongX);
    final away = ((strip.x - a.x) * inX + (strip.z - a.z) * inZ).abs();
    if (away >= nearest) continue;
    nearest = away;
    final gap = strip.size.depth / 2 + 0.01;
    best = strip.copyWith(
      size: ItemSize(
        width: math.max(length - 0.1, 0.1),
        depth: strip.size.depth,
        height: strip.size.height,
      ),
      x: (a.x + b.x) / 2 + inX * gap,
      y: design.room.ceilingHeight.value - strip.size.height - 0.05,
      z: (a.z + b.z) / 2 + inZ * gap,
      rotation: math.atan2(-alongZ, alongX),
    );
  }
  return best!;
}

/// On the back of the nearest of these [kinds], at a share of its [height].
Item? _behind(
  Design design,
  Item strip,
  Set<EngineItemKind> kinds, {
  required double height,
}) {
  double away(Item other) =>
      math.pow(other.x - strip.x, 2) + math.pow(other.z - strip.z, 2) + 0.0;
  final near = [
    for (final item in design.items)
      if (kinds.contains(kindOf(item.catalogId))) item,
  ]..sort((a, b) => away(a).compareTo(away(b)));
  if (near.isEmpty) return null;
  final target = near.first;
  // Its back, seen from its middle. Items face positive z before turning.
  final back = -(target.size.depth - strip.size.depth) / 2;
  return strip.copyWith(
    size: ItemSize(
      width: target.size.width * 0.9,
      depth: strip.size.depth,
      height: strip.size.height,
    ),
    x: target.x + math.sin(target.rotation) * back,
    y: target.y + target.size.height * height,
    z: target.z + math.cos(target.rotation) * back,
    rotation: target.rotation,
  );
}
