import 'package:flutter/widgets.dart' hide View;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:roomtwin/rendering/thermion_scene_renderer.dart';
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

/// One lamp above a grey floor in the dark, for pictures from outside.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a lamp lights what is near it', (tester) async {
    final SceneRenderer renderer = await ThermionSceneRenderer.create();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: renderer.buildView(),
      ),
    );
    await renderer.setActive(true);
    await renderer.setQuality(SceneQuality.reduced);
    await renderer.setBackground(const Color(0xFF000000));
    await renderer.setAmbient(AmbientLight(lux: 5, gradient: Vector3(0, 0, 0)));
    const grey = SurfaceMaterial(red: 0.5, green: 0.5, blue: 0.5);
    await renderer.add(
      SceneMesh.box(width: 6, height: 0.02, depth: 6, material: grey),
      transform: Matrix4.translationValues(0, -0.02, 0),
    );
    await renderer.lookAt(from: Vector3(0, 6, 5), target: Vector3.zero());
    await renderer.setExposure(100);
    LampLight lamp(double x, {double lumens = 1000}) => LampLight(
      position: Vector3(x, 1, 0),
      lumens: lumens,
      color: (red: 1, green: 0.7, blue: 0.4),
    );
    Future<void> look(String name) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      debugPrint('LOOK $name');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await look('lamp-none');
    await renderer.setLamps([lamp(0)]);
    await look('lamp-one');
    await renderer.setLamps([lamp(-1.5)]);
    await look('lamp-moved');
    await renderer.setLamps([lamp(-1.5), lamp(1.5, lumens: 3000)]);
    await look('lamp-two');
    await renderer.setLamps(const []);
    await look('lamp-gone');
    await tester.pumpWidget(const SizedBox());
    await renderer.dispose();
  });
}
