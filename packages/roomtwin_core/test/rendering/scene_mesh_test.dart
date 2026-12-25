import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/roomtwin_core.dart';

void main() {
  const paint = SurfaceMaterial(red: 0.5, green: 0.5, blue: 0.5);
  SceneMesh mesh({
    required List<double> positions,
    List<double>? normals,
    List<int> indices = const [0, 1, 2],
  }) => SceneMesh(
    positions: Float32List.fromList(positions),
    normals: Float32List.fromList(normals ?? positions),
    indices: Uint32List.fromList(indices),
    material: paint,
  );
  const triangle = [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0];

  test('a good triangle is accepted', () {
    expect(mesh(positions: triangle).indices, hasLength(3));
  });

  // Bad indices would make the native renderer read outside its memory.
  test('meshes that would crash the renderer are refused', () {
    expect(
      () => mesh(positions: triangle, indices: [0, 1, 3]),
      throwsArgumentError,
    );
    expect(
      () => mesh(positions: triangle, indices: [0, 1]),
      throwsArgumentError,
    );
    expect(() => mesh(positions: [0, 0]), throwsArgumentError);
    expect(
      () => mesh(positions: triangle, normals: [0, 1, 0]),
      throwsArgumentError,
    );
  });

  test('a box has six flat faces that point outwards', () {
    final box = SceneMesh.box(
      width: 1.6,
      height: 0.74,
      depth: 0.8,
      material: paint,
    );
    expect(box.positions, hasLength(24 * 3));
    expect(box.indices, hasLength(36));
    // The box rests on the floor, centred on the origin.
    double extreme(int axis, bool max) {
      final v = [for (var i = axis; i < 72; i += 3) box.positions[i]]..sort();
      return max ? v.last : v.first;
    }

    expect(extreme(0, false), closeTo(-0.8, 1e-6));
    expect(extreme(1, false), 0);
    expect(extreme(1, true), closeTo(0.74, 1e-6));
    expect(extreme(2, true), closeTo(0.4, 1e-6));
    // Each triangle's own direction agrees with its stored normal.
    for (var t = 0; t < 36; t += 3) {
      List<double> p(int k) {
        final i = box.indices[t + k] * 3;
        return box.positions.sublist(i, i + 3);
      }

      final (a, b, c) = (p(0), p(1), p(2));
      final u = [for (var i = 0; i < 3; i++) b[i] - a[i]];
      final v = [for (var i = 0; i < 3; i++) c[i] - a[i]];
      final cross = [
        u[1] * v[2] - u[2] * v[1],
        u[2] * v[0] - u[0] * v[2],
        u[0] * v[1] - u[1] * v[0],
      ];
      final n = box.indices[t] * 3;
      final dot = [for (var i = 0; i < 3; i++) cross[i] * box.normals[n + i]]
          .reduce((x, y) => x + y);
      expect(dot, greaterThan(0), reason: 'triangle ${t ~/ 3}');
    }
  });
}
