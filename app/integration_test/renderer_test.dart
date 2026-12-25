import 'package:flutter/widgets.dart' hide View;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:roomtwin/rendering/thermion_scene_renderer.dart';
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:thermion_flutter/thermion_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the renderer adds, moves and removes lit meshes', (
    tester,
  ) async {
    final SceneRenderer renderer = await ThermionSceneRenderer.create();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: renderer.buildView(),
      ),
    );
    await renderer.setActive(true);
    await renderer.setBackground(const Color(0xFFE6ECEB));
    await renderer.setAmbient(
      AmbientLight(lux: 20000, gradient: Vector3(0.2, 0.35, 0.1)),
    );
    const grey = SurfaceMaterial(red: 0.6, green: 0.6, blue: 0.55);
    const green = SurfaceMaterial(red: 0.05, green: 0.3, blue: 0.22);
    await renderer.add(
      SceneMesh.box(width: 4.2, height: 0.02, depth: 3.1, material: grey),
      transform: Matrix4.translationValues(0, -0.02, 0),
    );
    final desk = await renderer.add(
      SceneMesh.box(width: 1.6, height: 0.74, depth: 0.8, material: green),
    );
    final hidden = await renderer.add(
      SceneMesh.box(
        width: 0.1,
        height: 2.5,
        depth: 1,
        material: grey,
        visibility: MeshVisibility.shadowOnly,
      ),
      transform: Matrix4.translationValues(1.8, 0, 0.6),
    );
    await renderer.lookAt(
      from: Vector3(2.6, 2.8, 4.2),
      target: Vector3(0, 0.2, 0),
    );
    for (final x in [-0.4, -0.5, -0.6]) {
      await renderer.setSun(
        SunLight(direction: Vector3(x, -1, -0.4), lux: 100000, kelvin: 5500),
      );
    }
    await renderer.move(desk, Matrix4.rotationY(0.3));

    // Thermion reports a frame only after the GPU has finished it.
    var frames = <FrameTimingInfo>[];
    for (var i = 0; i < 100 && frames.length < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      frames = await FilamentApp.instance!.getFrameInfoHistory(count: 10);
    }
    expect(frames.length, greaterThanOrEqualTo(5));
    // Leaves the picture up long enough to be looked at from outside.
    await Future<void>.delayed(
      const Duration(seconds: int.fromEnvironment('HOLD_SECONDS')),
    );

    await renderer.remove(hidden);
    await expectLater(renderer.remove(hidden), throwsArgumentError);
    await tester.pumpWidget(const SizedBox());
    await renderer.dispose();
  });
}
