import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../engine/scan_engine.dart';
import 'room_scanner.dart';

extension ScanPointVector on ScanPoint {
  Vector3 toVector() => Vector3(x, y, z);
}

/// Finds where places in the room appear on the camera picture.
@immutable
class CameraView {
  const CameraView(this.frame, this.size);

  final ScanFrame frame;

  /// Of the camera picture, in logical pixels.
  final Size size;

  /// Nearer places are cut off, in metres.
  static const _near = 0.05;

  /// Null when [place] is behind the camera.
  Offset? toScreen(Vector3 place) {
    final seen = _fromCamera(place);
    return seen.z > -_near ? null : _project(seen);
  }

  /// The visible part of a straight line. Null when all of it is behind.
  (Offset, Offset)? lineToScreen(Vector3 from, Vector3 to) {
    final a = _fromCamera(from);
    final b = _fromCamera(to);
    if (a.z > -_near && b.z > -_near) return null;
    Vector3 cut(Vector3 hidden, Vector3 visible) {
      final t = (-_near - hidden.z) / (visible.z - hidden.z);
      return hidden + (visible - hidden) * t;
    }

    return (
      _project(a.z > -_near ? cut(a, b) : a),
      _project(b.z > -_near ? cut(b, a) : b),
    );
  }

  /// A circle that lies on the floor.
  Path? circleOnFloor(Vector3 centre, double radius) {
    const steps = 32;
    final path = Path();
    for (var i = 0; i < steps; i++) {
      final angle = i * 2 * math.pi / steps;
      final edge = Vector3(math.cos(angle), 0, math.sin(angle)) * radius;
      final at = toScreen(centre + edge);
      if (at == null) return null;
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    return path..close();
  }

  Offset _project(Vector3 seen) {
    final camera = frame.report.camera;
    final x = frame.focalX * (seen.x / -seen.z - camera.centreX);
    final y = frame.focalY * (seen.y / -seen.z - camera.centreY);
    return Offset((1 + x) * size.width / 2, (1 - y) * size.height / 2);
  }

  /// Undoes the position and rotation of the camera.
  Vector3 _fromCamera(Vector3 place) {
    final camera = frame.report.camera;
    final v = place - camera.position.toVector();
    final axis = Vector3(-camera.qx, -camera.qy, -camera.qz);
    final t = axis.cross(v) * 2;
    return v + t * camera.qw + axis.cross(t);
  }
}
