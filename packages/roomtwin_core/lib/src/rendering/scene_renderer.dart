import 'dart:ui' show Image;

import 'package:flutter/widgets.dart' hide Image;
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

import 'linear_color.dart';
import 'scene_mesh.dart';

/// The sun as a directional light.
@immutable
class SunLight {
  const SunLight({
    required this.direction,
    required this.lux,
    required this.kelvin,
  });

  /// The way the light travels, so it points down in the daytime.
  final Vector3 direction;
  final double lux;
  final double kelvin;
}

/// Light that comes from everywhere, so shaded sides are not black.
@immutable
class AmbientLight {
  const AmbientLight({required this.lux, required this.gradient});

  final double lux;

  /// How much brighter surfaces are when they face this way. Without it every
  /// wall would have the same shade and corners would disappear. Its length is
  /// at most 1.
  final Vector3 gradient;
}

/// A small lamp that shines in all directions.
@immutable
class LampLight {
  const LampLight({
    required this.position,
    required this.lumens,
    required this.color,
  });

  final Vector3 position;
  final double lumens;
  final LinearRgb color;
}

/// How much the renderer may do. Weak phones get less.
enum SceneQuality { full, reduced }

/// Identifies one mesh placed in the scene.
extension type const SceneObjectId(int value) {}

/// Draws a lit 3D scene. The only door between RoomTwin and a 3D engine, so
/// the engine can be replaced. See docs/decisions/0001.
abstract interface class SceneRenderer {
  /// The widget that shows the scene. It fills the space it is given.
  Widget buildView();

  Future<SceneObjectId> add(SceneMesh mesh, {Matrix4? transform});
  Future<void> move(SceneObjectId id, Matrix4 transform);
  Future<void> remove(SceneObjectId id);

  /// Sets or replaces the sun. Null means night.
  Future<void> setSun(SunLight? sun);
  Future<void> setAmbient(AmbientLight light);

  /// Replaces all lamps.
  Future<void> setLamps(List<LampLight> lamps);

  /// Light of this many lux looks normally bright. More is brighter, less is
  /// darker.
  Future<void> setExposure(double lux);

  /// Lets a surface shine by itself, as bright as [strength] times a white
  /// wall in normal light. Black turns it off. It lights nothing else.
  Future<void> setGlow(SceneObjectId id, LinearRgb color, double strength);
  Future<void> setQuality(SceneQuality quality);

  /// What the view shows now. The caller disposes of it.
  Future<Image> capture();

  /// Average time the last frames took, or null when it is not known.
  Future<Duration?> frameTime();
  Future<void> setBackground(Color color);

  /// Draws continuously while true. Off when the view is hidden, to save
  /// battery and heat.
  Future<void> setActive(bool active);
  Future<void> lookAt({required Vector3 from, required Vector3 target});

  /// Frees the scene. The renderer cannot be used afterwards.
  Future<void> dispose();
}

typedef CreateSceneRenderer = Future<SceneRenderer> Function();
