import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/scene/orbit_camera.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../support/rooms.dart';

void main() {
  final camera = OrbitCamera.fit(rectangularRoom(), const Size(360, 500));

  test('it starts outside, above, looking at the middle of the room', () {
    expect(camera.target.x, closeTo(2.1, 1e-6));
    expect(camera.target.z, closeTo(1.55, 1e-6));
    expect(camera.eye.y, greaterThan(2.5));
    expect(
      camera.eye.distanceTo(camera.target),
      closeTo(camera.distance, 1e-6),
    );
  });

  test('the whole room is in view on a narrow phone', () {
    // Half the narrow field of view must cover the room's bounding sphere.
    final radius = math.sqrt(4.2 * 4.2 + 3.1 * 3.1 + 2.5 * 2.5) / 2;
    final halfHeight = math.atan(12 / 28);
    final halfWidth = math.atan(math.tan(halfHeight) * 360 / 500);
    expect(
      camera.distance * math.sin(halfWidth),
      greaterThanOrEqualTo(radius - 1e-6),
    );
  });

  test('a full sideways turn comes back to the start', () {
    var c = camera;
    for (var i = 0; i < 4; i++) {
      c = c.orbited(math.pi / 2, 0);
    }
    expect(c.eye.distanceTo(camera.eye), lessThan(1e-6));
  });

  test('it never goes under the floor or over the top', () {
    expect(camera.orbited(0, -10).eye.y, greaterThan(0));
    final top = camera.orbited(0, 10);
    expect(top.eye.y, lessThanOrEqualTo(top.target.y + top.distance));
    expect(top.pitch, lessThan(math.pi / 2));
  });

  test('pinching zooms within limits', () {
    expect(camera.zoomed(2).distance, closeTo(camera.distance / 2, 1e-9));
    expect(camera.zoomed(1e9).distance, greaterThanOrEqualTo(0.5));
    expect(camera.zoomed(1e-9).distance, lessThanOrEqualTo(80));
  });

  test('panning moves along the floor, in the direction of the fingers', () {
    final moved = camera.panned(const Size(360, 500), 40, 0);
    expect(moved.target.y, camera.target.y);
    // Dragging right shows what is further left.
    final right = camera.right;
    expect((moved.target - camera.target).dot(right), lessThan(0));
  });

  test('a big room still fits before the far limit', () {
    final hall = rectangularRoom(
      corners: const [
        Corner(0, 0),
        Corner(30, 0),
        Corner(30, 30),
        Corner(0, 30),
      ],
      openings: const [],
    );
    expect(OrbitCamera.fit(hall, const Size(360, 500)).distance, lessThan(95));
  });

  test('a point on screen and its ray belong together', () {
    const size = Size(360, 500);
    final turned = camera.orbited(0.7, -0.2).zoomed(1.3);
    for (final point in [Vector3(1, 0, 1), Vector3(3.5, 1.2, 0.4)]) {
      final screen = turned.project(point, size)!;
      final ray = turned.rayAt(screen, size);
      final along = (point - turned.eye).normalized();
      expect(ray.distanceTo(along), lessThan(1e-9));
    }
    // The target is in the middle of the view.
    final middle = turned.project(turned.target, size)!;
    expect(middle.dx, closeTo(180, 1e-6));
    expect(middle.dy, closeTo(250, 1e-6));
  });

  test('nothing behind the camera is on screen', () {
    final behind = camera.eye + (camera.eye - camera.target);
    expect(camera.project(behind, const Size(360, 500)), isNull);
  });
}
