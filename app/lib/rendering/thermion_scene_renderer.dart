import 'package:flutter/widgets.dart' hide View;
import 'package:roomtwin_core/roomtwin_core.dart';
// Ambient light without an image file is not in Thermion's public API yet. The
// version is pinned, and only this file would need to change.
// ignore: implementation_imports
import 'package:thermion_dart/src/filament/src/implementation/ffi_filament_app.dart';
// ignore: implementation_imports
import 'package:thermion_dart/src/filament/src/implementation/ffi_indirect_light.dart';
import 'package:thermion_flutter/thermion_flutter.dart';

/// Draws the scene with Filament. Nothing outside this file knows Thermion.
class ThermionSceneRenderer implements SceneRenderer {
  ThermionSceneRenderer._(this._viewer, this._grading);

  static Future<ThermionSceneRenderer> create() async {
    final viewer = await ThermionFlutterPlugin.createViewer();
    await viewer.setPostProcessing(true);
    await viewer.setShadowsEnabled(true);
    await viewer.setShadowType(ShadowType.PCF);
    await viewer.setAntiAliasing(false, true, false);
    // Filament's default imitates film and tints whites. People judge colours
    // here, so this one keeps them as they are.
    final toneMapper = await ToneMapper.linear(FilamentApp.instance!);
    final builder = await viewer.view.createColorGradingBuilder();
    final grading = await builder.toneMapper(toneMapper).build();
    await builder.dispose();
    await toneMapper.dispose();
    await viewer.view.setColorGrading(grading);
    return ThermionSceneRenderer._(viewer, grading);
  }

  final ThermionViewer _viewer;
  final ColorGrading _grading;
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
  Future<void> setAmbient(AmbientLight light) async {
    // Filament takes ambient light as 9 colours of spherical harmonics. The
    // first is the average, the next three how it leans towards y, z and x.
    final g = light.gradient;
    final values = calloc<Float>(27);
    try {
      final harmonics = values.asTypedList(27);
      for (final (band, value) in [1.0, g.y, g.z, g.x].indexed) {
        harmonics.fillRange(band * 3, band * 3 + 3, value);
      }
      final ambient = await FFIIndirectLight.fromIrradianceHarmonics(
        FilamentApp.instance! as FFIFilamentApp,
        harmonics,
        intensity: light.lux,
      );
      await _viewer.removeIbl();
      final scene = await _viewer.view.getScene();
      await scene.setIndirectLight(ambient);
    } finally {
      calloc.free(values);
    }
  }

  @override
  Future<void> setBackground(Color color) async {
    final old = await _viewer.removeSkybox();
    await old?.destroy();
    final (:red, :green, :blue) = color.linear;
    await _viewer.setBackgroundColor(red, green, blue, 1);
  }

  @override
  Future<void> setActive(bool active) async {
    await _viewer.setRendering(active);
  }

  @override
  Future<void> lookAt({required Vector3 from, required Vector3 target}) async {
    final camera = await _viewer.getActiveCamera();
    await camera.lookAt(from, focus: target);
  }

  @override
  Future<void> dispose() async {
    await _viewer.setRendering(false);
    await ThermionFlutterPlugin.instance.destroyTextureForView(_viewer.view);
    await _viewer.view.setColorGrading(null);
    await _grading.dispose();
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
