import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/scanning/camera_view.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../support/simulated_phone.dart';

void main() {
  const size = Size(400, 800);
  // Looks along negative z from (0, 0, 2).
  final frame = SimulatedPhone().look(Vector3(0, 0, 2), Vector3.zero());
  final view = CameraView(frame, size);

  test('what the phone aims at is in the middle', () {
    expect(view.toScreen(Vector3.zero()), const Offset(200, 400));
  });

  test('right is right and up is up', () {
    // 2 m away.
    final (halfWidth, halfHeight) = (2 / frame.focalX, 2 / frame.focalY);
    final right = view.toScreen(Vector3(halfWidth, 0, 0))!;
    expect(right.dx, closeTo(400, 1e-3));
    expect(right.dy, closeTo(400, 1e-3));
    expect(view.toScreen(Vector3(0, halfHeight, 0))!.dy, closeTo(0, 1e-3));
  });

  test('a picture has the shape of its lens', () {
    // 480 by 640, as this phone gives it when held upright.
    expect(frame.shape, closeTo(0.75, 1e-3));
  });

  test('a place behind the camera is not on the screen', () {
    expect(view.toScreen(Vector3(0, 0, 3)), isNull);
  });

  test('a line that passes the camera is cut, not drawn backwards', () {
    final line = view.lineToScreen(Vector3(0.5, 0, 0), Vector3(0.5, 0, 5))!;
    expect(line.$1.dx, closeTo(200 + 0.25 * frame.focalX * 200, 1e-3));
    expect(line.$2.dx, greaterThan(400));
    expect(view.lineToScreen(Vector3(0, 0, 3), Vector3(1, 0, 4)), isNull);
  });
}
