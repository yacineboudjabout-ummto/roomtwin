import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../engine/light_engine.dart';
import '../model/design.dart';
import '../model/room.dart';
import '../rendering/scene_renderer.dart';
import 'lamps.dart';

/// All light in a room at one moment, for the picture. It shows how light falls
/// and changes. It is not a measurement of brightness.
@immutable
class RoomLight {
  const RoomLight({
    required this.sun,
    required this.ambient,
    required this.lamps,
    required this.exposure,
    required this.outside,
  });

  /// Lamps beyond [lampLimit] are left out, the weakest first.
  factory RoomLight.of(Design design, EngineSky sky, {required int lampLimit}) {
    final room = design.room;
    final size = _RoomSize(room);
    final towards = Vector3(sky.towards.x, sky.towards.y, sky.towards.z);
    final lamps = areLampsLit(sky)
        ? lampsIn(design.items, limit: lampLimit)
        : const <LampLight>[];
    final lumens = lamps.fold(0.0, (sum, lamp) => sum + lamp.lumens);

    // Sky light after bouncing around: the average daylight factor of the
    // Building Research Establishment, for plain glass and an open view.
    final fromSky = sky.skyLux * 0.507 * size.windows / size.surfaces;
    // What falls through the windows and lamps, spread by the walls.
    var throughWindows = 0.0;
    for (final (area, outwards) in size.panes) {
      throughWindows +=
          area * math.max(0, outwards.dot(towards)) * sky.sunLux * _glass;
    }
    final spread = _reflected / (size.surfaces * (1 - _reflected));
    final fromSun = throughWindows * spread;
    final fromLamps = lumens * spread;
    final ambient = fromSky + fromSun + fromLamps + _never0;

    // Eyes get used to the dark, but not completely: evenings stay darker than
    // days.
    final seen = ambient + lumens / size.surfaces;
    final dimmed = math
        .pow(seen / _brightRoom, 0.2)
        .clamp(0.25, 1.0)
        .toDouble();
    return RoomLight(
      sun: sky.sunLux <= 0
          ? null
          : SunLight(
              direction: -towards,
              lux: sky.sunLux * _glass,
              kelvin: sky.sunKelvin,
            ),
      ambient: AmbientLight(lux: ambient, gradient: Vector3(0.12, 0.18, 0.07)),
      lamps: lamps,
      exposure: seen / dimmed,
      outside: math.pow(sky.skyLux / 800, 0.2).clamp(0.12, 1.0).toDouble(),
    );
  }

  /// Light that passes a clean double window.
  static const _glass = 0.7;

  /// Share of light that ordinary walls and floors throw back.
  static const _reflected = 0.5;

  /// A little light, so nothing is ever completely black.
  static const _never0 = 0.3;

  /// Average light, in lux, at which a room looks as bright as day.
  static const _brightRoom = 400.0;

  final SunLight? sun;
  final AmbientLight ambient;
  final List<LampLight> lamps;

  /// The light, in lux, that the picture shows at normal brightness.
  final double exposure;

  /// How bright the surroundings are, from 0 to 1. Full from sunrise on.
  final double outside;

  /// Lamps come on at dusk, when the sun is lower than 4 degrees.
  static bool areLampsLit(EngineSky sky) => sky.elevation < 0.07;
}

class _RoomSize {
  _RoomSize(Room room) {
    final corners = room.corners;
    var doubled = 0.0;
    var around = 0.0;
    for (final (i, a) in corners.indexed) {
      final b = corners[(i + 1) % corners.length];
      doubled += a.x * b.z - b.x * a.z;
      around += math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.z - a.z, 2));
    }
    surfaces = doubled.abs() + around * room.ceilingHeight.value;
    for (final opening in room.openings) {
      if (opening.kind != OpeningKind.window) continue;
      final a = corners[opening.wallIndex];
      final b = corners[(opening.wallIndex + 1) % corners.length];
      final along = Vector3(b.x - a.x, 0, b.z - a.z)..normalize();
      final area = opening.width * opening.height;
      windows += area;
      // Corners run counter-clockwise in (x, z), so outside is on this side.
      panes.add((area, Vector3(along.z, 0, -along.x)));
    }
  }

  late final double surfaces;
  double windows = 0;
  final panes = <(double, Vector3)>[];
}
