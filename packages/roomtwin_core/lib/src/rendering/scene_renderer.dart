import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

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
  Future<void> lookAt({required Vector3 from, required Vector3 target});

  /// Frees the scene. The renderer cannot be used afterwards.
  Future<void> dispose();
}

typedef CreateSceneRenderer = Future<SceneRenderer> Function();
