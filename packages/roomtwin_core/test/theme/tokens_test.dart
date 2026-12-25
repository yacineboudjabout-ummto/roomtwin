import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/scene/room_scene_view.dart';
import 'package:roomtwin_core/src/theme/tokens.dart';

void main() {
  double contrast(Color a, Color b) {
    final l = [a.computeLuminance(), b.computeLuminance()]..sort();
    return (l[1] + 0.05) / (l[0] + 0.05);
  }

  for (final (name, t) in [
    ('light', RoomTwinTokens.light),
    ('dark', RoomTwinTokens.dark),
  ]) {
    test('$name: every text colour is readable on every surface', () {
      for (final text in [t.ink, t.pencil, t.action, t.redline]) {
        for (final surface in [t.background, t.sheet]) {
          expect(contrast(text, surface), greaterThanOrEqualTo(4.5));
        }
      }
      expect(contrast(t.onAction, t.action), greaterThanOrEqualTo(4.5));
      expect(contrast(t.onTape, t.tape), greaterThanOrEqualTo(4.5));
    });

    test('$name: every wall stands out in 3D, whichever way it faces', () {
      // The renderer's own sum: colour x light x exposure.
      double shade(Color color, double x, double y, double z) {
        final g = roomAmbient.gradient;
        final light = 1 + g.x * x + g.y * y + g.z * z;
        return color.computeLuminance() * light * roomAmbient.lux / 38400;
      }

      double ratio(double a, double b) =>
          (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);

      final behind = t.sceneBackground.computeLuminance();
      final walls = [
        for (final (x, z) in const [
          (1.0, 0.0),
          (-1.0, 0.0),
          (0.0, 1.0),
          (0.0, -1.0),
        ])
          shade(t.sceneWall, x, 0, z),
      ];
      for (final wall in walls) {
        expect(ratio(wall, behind), greaterThan(1.12));
      }
      // Two walls that meet must not look the same.
      for (final x in walls.take(2)) {
        for (final z in walls.skip(2)) {
          expect(ratio(x, z), greaterThan(1.05));
        }
      }
      expect(ratio(shade(t.sceneFloor, 0, 1, 0), behind), greaterThan(1.12));
      expect(walls.every((w) => w <= 1), isTrue, reason: 'nothing burns out');
    });
  }
}
