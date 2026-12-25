import 'package:flutter/widgets.dart';
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

/// Records what a real renderer would be told to draw.
class FakeRenderer implements SceneRenderer {
  final meshes = <SceneObjectId, SceneMesh>{};
  final eyes = <Vector3>[];
  final moves = <SceneObjectId>[];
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
  Future<void> setSun(SunLight? sun) async {}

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
