import 'package:flutter/widgets.dart' hide View;
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:thermion_flutter/thermion_flutter.dart';

/// Draws the scene with Filament. Nothing outside this file knows Thermion.
class ThermionSceneRenderer implements SceneRenderer {
  ThermionSceneRenderer._(this._viewer);

  static Future<ThermionSceneRenderer> create() async {
    final viewer = await ThermionFlutterPlugin.createViewer();
    await viewer.setPostProcessing(true);
    await viewer.setShadowsEnabled(true);
    await viewer.setShadowType(ShadowType.PCF);
    await viewer.setAntiAliasing(false, true, false);
    await viewer.setRendering(true);
    return ThermionSceneRenderer._(viewer);
  }

  final ThermionViewer _viewer;
  final _objects = <SceneObjectId, _PlacedMesh>{};
  var _nextId = 0;
  ThermionEntity? _sun;

  @override
  Widget buildView() => ThermionWidget(viewer: _viewer);

  @override
  Future<SceneObjectId> add(SceneMesh mesh, {Matrix4? transform}) async {
    // Thermion uses one culling mode for the camera and for shadows, so a
    // hidden wall is a fully transparent mesh that still casts shadow.
    final hidden = mesh.visibility == MeshVisibility.shadowOnly;
    final look = mesh.material;
    final material = await FilamentApp.instance!.createUbershaderMaterial(
      alphaMode: hidden ? AlphaMode.BLEND : AlphaMode.OPAQUE,
    );
    await material.setBaseColorFactor(
      look.red,
      look.green,
      look.blue,
      hidden ? 0 : 1,
    );
    await material.setRoughnessFactor(look.roughness);
    await material.setMetallicFactor(look.metallic);
    final asset = await _viewer.createGeometry(
      Geometry(mesh.positions, mesh.indices, normals: mesh.normals),
      materialInstances: [material.materialInstance],
    );
    await asset.setCastShadows(true);
    await asset.setReceiveShadows(!hidden);
    if (transform != null) await asset.setTransform(transform);
    final id = SceneObjectId(_nextId++);
    _objects[id] = (asset: asset, material: material.materialInstance);
    return id;
  }

  @override
  Future<void> move(SceneObjectId id, Matrix4 transform) async {
    await _find(id).asset.setTransform(transform);
  }

  @override
  Future<void> remove(SceneObjectId id) async {
    final placed = _find(id);
    _objects.remove(id);
    await _viewer.destroyAsset(placed.asset);
    await placed.material.destroy();
  }

  @override
  Future<void> setSun(SunLight? sun) async {
    final current = _sun;
    if (sun == null) {
      _sun = null;
      if (current != null) await _viewer.removeLight(current);
    } else if (current == null) {
      _sun = await _viewer.addDirectLight(
        DirectLight.sun(
          direction: sun.direction,
          intensity: sun.lux,
          colorTemperature: sun.kelvin,
        ),
      );
    } else {
      // Changed in place, so the time slider stays smooth.
      final d = sun.direction;
      FilamentApp.instance!.lightManager
        ..setDirection(current, d.x, d.y, d.z)
        ..setIntensity(current, sun.lux)
        ..setColorTemperature(current, sun.kelvin);
    }
  }

  @override
  Future<void> lookAt({required Vector3 from, required Vector3 target}) async {
    final camera = await _viewer.getActiveCamera();
    await camera.lookAt(from, focus: target);
  }

  @override
  Future<void> dispose() async {
    await ThermionFlutterPlugin.instance.destroyTextureForView(_viewer.view);
    await _viewer.dispose();
    for (final placed in _objects.values) {
      await placed.material.destroy();
    }
    _objects.clear();
  }

  _PlacedMesh _find(SceneObjectId id) =>
      _objects[id] ??
      (throw ArgumentError.value(id.value, 'id', 'is not in the scene'));
}

typedef _PlacedMesh = ({
  ThermionAsset<Object?> asset,
  MaterialInstance<Object?> material,
});
