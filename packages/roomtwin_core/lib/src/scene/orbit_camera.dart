import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Offset, Size, immutable;
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../model/room.dart';

/// A camera that circles a point, like walking around a model on a table.
@immutable
class OrbitCamera {
  const OrbitCamera({
    required this.target,
    required this.yaw,
    required this.pitch,
    required this.distance,
  });

  /// Far enough to show the whole [room] in a view of this [size].
  factory OrbitCamera.fit(Room room, Size size) {
    final xs = room.corners.map((c) => c.x);
    final zs = room.corners.map((c) => c.z);
    final low = Vector3(xs.reduce(math.min), 0, zs.reduce(math.min));
    final high = Vector3(
      xs.reduce(math.max),
      room.ceilingHeight.value,
      zs.reduce(math.max),
    );
    final aspect = size.isEmpty ? 1.0 : size.width / size.height;
    final narrow = math.atan(tanHalfHeight * math.min(aspect, 1));
    return OrbitCamera(
      target: (low + high) / 2,
      yaw: 0.6,
      pitch: 0.75,
      distance: _limit((high - low).length / 2 / math.sin(narrow)),
    );
  }

  /// Half the vertical field of view: a 28 mm lens on a 24 mm high sensor.
  static const tanHalfHeight = 12 / 28;
  static const _minPitch = 0.05;
  static const _maxPitch = math.pi / 2 - 0.02;

  final Vector3 target;

  /// Turn around the vertical axis, in radians.
  final double yaw;

  /// Height above the horizon, in radians.
  final double pitch;
  final double distance;

  // The renderer stops drawing at 100 m.
  static double _limit(double distance) => distance.clamp(0.5, 80);

  Vector3 get eye {
    final eye =
        target +
        Vector3(
              math.sin(yaw) * math.cos(pitch),
              math.sin(pitch),
              math.cos(yaw) * math.cos(pitch),
            ) *
            distance;
    // Never below the floor.
    return Vector3(eye.x, math.max(eye.y, 0.1), eye.z);
  }

  /// What is to the right on screen, along the floor.
  Vector3 get right => Vector3(math.cos(yaw), 0, -math.sin(yaw));

  /// How often the viewer has walked a quarter around the room, from 0 to 3.
  /// At 0 the plan and the view have the same left and right.
  int get quarterTurns => (yaw / (math.pi / 2)).round() % 4;

  Vector3 get _forward => (target - eye).normalized();

  /// Direction from the eye through a point of the view.
  Vector3 rayAt(Offset point, Size size) {
    final forward = _forward;
    final up = right.cross(forward);
    final across = (point.dx / size.width * 2 - 1) * size.aspectRatio;
    final down = point.dy / size.height * 2 - 1;
    return (forward +
            right * (across * tanHalfHeight) -
            up * (down * tanHalfHeight))
        .normalized();
  }

  /// Where a point of the room appears, or null when it is behind the eye.
  Offset? project(Vector3 point, Size size) {
    final forward = _forward;
    final up = right.cross(forward);
    final from = point - eye;
    final depth = from.dot(forward);
    if (depth < 0.01) return null;
    final reach = depth * tanHalfHeight;
    return Offset(
      (from.dot(right) / (reach * size.aspectRatio) + 1) / 2 * size.width,
      (1 - from.dot(up) / reach) / 2 * size.height,
    );
  }

  OrbitCamera orbited(double yawBy, double pitchBy) => _with(
    yaw: yaw + yawBy,
    pitch: (pitch + pitchBy).clamp(_minPitch, _maxPitch),
  );

  OrbitCamera zoomed(double factor) =>
      _with(distance: _limit(distance / factor));

  /// Moves the target along the floor so it follows a drag of [dx], [dy]
  /// pixels in a view of this [size].
  OrbitCamera panned(Size size, double dx, double dy) {
    final metresPerPixel = 2 * distance * tanHalfHeight / size.height;
    final forward = Vector3(-math.sin(yaw), 0, -math.cos(yaw));
    return _with(
      target:
          target -
          right * (dx * metresPerPixel) +
          forward * (dy * metresPerPixel),
    );
  }

  OrbitCamera _with({
    Vector3? target,
    double? yaw,
    double? pitch,
    double? distance,
  }) => OrbitCamera(
    target: target ?? this.target,
    yaw: yaw ?? this.yaw,
    pitch: pitch ?? this.pitch,
    distance: distance ?? this.distance,
  );
}
