import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../engine/furniture_engine.dart';
import '../furniture/catalog.dart';
import '../model/item.dart';
import '../rendering/linear_color.dart';
import '../rendering/scene_renderer.dart';

/// Limits of the controls.
const lumensRange = (least: 50.0, most: 4000.0);
const kelvinRange = (least: 2200.0, most: 6500.0);

/// The light of an item, or null when it is no lamp. Until the user changes it,
/// a lamp has a common brightness for its kind. Design assumption.
ItemLight? lightOf(Item item) {
  final common = switch (kindOf(item.catalogId)) {
    EngineItemKind.floorLamp => const ItemLight(lumens: 1000, kelvin: 2700),
    EngineItemKind.deskLamp => const ItemLight(lumens: 500, kelvin: 4000),
    // About 400 lumens for each metre.
    EngineItemKind.ledStrip => ItemLight(
      lumens: (400 * item.size.width).clamp(
        lumensRange.least,
        lumensRange.most,
      ),
      kelvin: 4000,
    ),
    _ => null,
  };
  return common == null ? null : item.light ?? common;
}

bool isStrip(Item item) => kindOf(item.catalogId) == EngineItemKind.ledStrip;

/// The colour of a glowing body of this temperature, at full strength. Fitted
/// by Tanner Helland to published black body data; good enough for a picture.
Color kelvinColor(double kelvin) {
  final t = kelvin.clamp(1000, 12000) / 100;
  double channel(double value) => value.clamp(0, 255) / 255;
  final red = t <= 66 ? 255.0 : 329.7 * math.pow(t - 60, -0.1332);
  final green = t <= 66
      ? 99.47 * math.log(t) - 161.1
      : 288.1 * math.pow(t - 60, -0.0755);
  final blue = t >= 66
      ? 255.0
      : t <= 19
      ? 0.0
      : 138.5 * math.log(t - 10) - 305.0;
  return Color.from(
    alpha: 1,
    red: channel(red),
    green: channel(green),
    blue: channel(blue),
  );
}

Color lightColor(ItemLight light) {
  final chosen = light.color;
  return chosen == null ? kelvinColor(light.kelvin) : Color(chosen);
}

/// Where the light of an item comes from. A strip becomes a row of small lamps,
/// because the 3D engine has no light with a length.
List<LampLight> lampsOf(Item item, {required int stripParts}) {
  final light = lightOf(item);
  if (light == null || !light.isOn) return const [];
  final color = lightColor(light).linear;
  final parts = isStrip(item) ? math.max(stripParts, 1) : 1;
  final (sin, cos) = (math.sin(item.rotation), math.cos(item.rotation));
  return [
    for (var i = 0; i < parts; i++)
      () {
        final along = item.size.width * ((i + 0.5) / parts - 0.5);
        return LampLight(
          position: Vector3(
            item.x + cos * along,
            // Inside the shade of a lamp, and just above a strip.
            isStrip(item)
                ? item.y + item.size.height + 0.03
                : item.y + item.size.height * 0.86,
            item.z - sin * along,
          ),
          lumens: light.lumens / parts,
          color: color,
        );
      }(),
  ];
}

/// All lamps of a room, at most [limit]. When there are too many, strips are
/// split less and the weakest lamps go first.
List<LampLight> lampsIn(List<Item> items, {required int limit}) {
  for (final parts in [4, 2, 1]) {
    final lamps = [
      for (final item in items) ...lampsOf(item, stripParts: parts),
    ];
    if (lamps.length <= limit) return lamps;
    if (parts == 1) {
      lamps.sort((a, b) => b.lumens.compareTo(a.lumens));
      return lamps.sublist(0, limit);
    }
  }
  return const [];
}
