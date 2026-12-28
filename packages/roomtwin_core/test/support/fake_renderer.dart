import 'dart:ui' show Image, PictureRecorder;

import 'package:flutter/widgets.dart' hide Image;
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

/// Records what a real renderer would be told to draw.
class FakeRenderer implements SceneRenderer {
  final meshes = <SceneObjectId, SceneMesh>{};
  final eyes = <Vector3>[];
  final moves = <SceneObjectId>[];
  final glows = <SceneObjectId, double>{};
  List<LampLight> lamps = const [];
  SunLight? sun;
  double? exposure;
  SceneQuality? quality;

  /// What the phone manages.
  Duration? speed;
  bool active = false;
  bool disposed = false;
  AmbientLight? ambient;
  var _next = 0;

  @override
  Widget buildView() => const SizedBox.expand(key: Key('scene'));

  @override
  Future<SceneObjectId> add(SceneMesh mesh, {Matrix4? transform}) async {
    final id = SceneObjectId(_next++);
    meshes[id] = mesh;
    return id;
  }

  @override
  Future<void> move(SceneObjectId id, Matrix4 transform) async {
    if (!meshes.containsKey(id)) throw StateError('moved a missing mesh');
    moves.add(id);
  }

  @override
  Future<void> remove(SceneObjectId id) async {
    if (meshes.remove(id) == null) throw StateError('removed twice');
  }

  @override
  Future<void> setSun(SunLight? sun) async => this.sun = sun;

  @override
  Future<void> setLamps(List<LampLight> lamps) async => this.lamps = lamps;

  @override
  Future<void> setExposure(double lux) async => exposure = lux;

  @override
  Future<void> setGlow(
    SceneObjectId id,
    LinearRgb color,
    double strength,
  ) async {
    if (!meshes.containsKey(id)) throw StateError('a missing mesh glows');
    glows[id] = strength;
  }

  @override
  Future<void> setQuality(SceneQuality quality) async => this.quality = quality;

  /// Makes [capture] fail.
  bool isBroken = false;

  @override
  Future<Image> capture() async {
    if (isBroken) throw Exception('no picture');
    final recorder = PictureRecorder();
    Canvas(recorder).drawPaint(Paint()..color = const Color(0xFF336699));
    return recorder.endRecording().toImageSync(40, 30);
  }

  @override
  Future<Duration?> frameTime() async => speed;

  @override
  Future<void> setAmbient(AmbientLight light) async => ambient = light;

  @override
  Future<void> setBackground(Color color) async {}

  @override
  Future<void> setActive(bool active) async => this.active = active;

  @override
  Future<void> lookAt({required Vector3 from, required Vector3 target}) async =>
      eyes.add(from);

  @override
  Future<void> dispose() async => disposed = true;
}
