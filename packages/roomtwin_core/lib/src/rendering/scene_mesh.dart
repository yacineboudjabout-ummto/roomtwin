import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// How a surface looks. Colours are linear, from 0 to 1.
@immutable
class SurfaceMaterial {
  const SurfaceMaterial({
    required this.red,
    required this.green,
    required this.blue,
    this.roughness = 0.8,
    this.metallic = 0,
  });

  final double red;
  final double green;
  final double blue;
  final double roughness;
  final double metallic;
}

/// Whether the camera sees a mesh. Light is blocked either way.
enum MeshVisibility {
  visible,

  /// Not drawn, but still casts shadow. For walls between the camera and the
  /// room, which must keep the sun out while they are hidden.
  shadowOnly,
}

/// Triangles in metres. Y is up and front faces run counter-clockwise.
@immutable
class SceneMesh {
  SceneMesh({
    required this.positions,
    required this.normals,
    required this.indices,
    required this.material,
    this.visibility = MeshVisibility.visible,
  }) {
    if (positions.isEmpty || positions.length % 3 != 0) {
      throw ArgumentError('positions must hold x, y and z for each vertex');
    }
    if (normals.length != positions.length) {
      throw ArgumentError('every vertex needs one normal');
    }
    final vertices = positions.length ~/ 3;
    if (indices.isEmpty ||
        indices.length % 3 != 0 ||
        indices.any((i) => i >= vertices)) {
      throw ArgumentError('indices must form triangles of existing vertices');
    }
  }

  /// A box that rests on the floor, centred on the origin.
  factory SceneMesh.box({
    required double width,
    required double height,
    required double depth,
    required SurfaceMaterial material,
    MeshVisibility visibility = MeshVisibility.visible,
  }) {
    final (x, y, z) = (width / 2, height, depth / 2);
    // Each face: its normal, then its corners counter-clockwise from outside.
    final faces = <(List<double>, List<List<double>>)>[
      (
        [1, 0, 0],
        [
          [x, 0, z],
          [x, 0, -z],
          [x, y, -z],
          [x, y, z],
        ],
      ),
      (
        [-1, 0, 0],
        [
          [-x, 0, -z],
          [-x, 0, z],
          [-x, y, z],
          [-x, y, -z],
        ],
      ),
      (
        [0, 1, 0],
        [
          [-x, y, z],
          [x, y, z],
          [x, y, -z],
          [-x, y, -z],
        ],
      ),
      (
        [0, -1, 0],
        [
          [-x, 0, -z],
          [x, 0, -z],
          [x, 0, z],
          [-x, 0, z],
        ],
      ),
      (
        [0, 0, 1],
        [
          [-x, 0, z],
          [x, 0, z],
          [x, y, z],
          [-x, y, z],
        ],
      ),
      (
        [0, 0, -1],
        [
          [x, 0, -z],
          [-x, 0, -z],
          [-x, y, -z],
          [x, y, -z],
        ],
      ),
    ];
    return SceneMesh(
      positions: Float32List.fromList([
        for (final (_, corners) in faces)
          for (final corner in corners) ...corner,
      ]),
      normals: Float32List.fromList([
        for (final (normal, _) in faces)
          for (var i = 0; i < 4; i++) ...normal,
      ]),
      indices: Uint32List.fromList([
        for (var f = 0; f < 6; f++)
          for (final corner in const [0, 1, 2, 0, 2, 3]) f * 4 + corner,
      ]),
      material: material,
      visibility: visibility,
    );
  }

  final Float32List positions;
  final Float32List normals;
  final Uint32List indices;
  final SurfaceMaterial material;
  final MeshVisibility visibility;
}
