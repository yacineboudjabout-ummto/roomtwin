import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../model/room.dart';

/// Maps the floor to the screen: x goes right, z goes down.
@immutable
class PlanViewport {
  const PlanViewport({required this.scale, required this.origin});

  /// Shows all [corners], centred, with [padding] around them.
  factory PlanViewport.fit(
    List<Corner> corners,
    Size size, {
    required double padding,
  }) {
    final xs = corners.map((c) => c.x);
    final zs = corners.map((c) => c.z);
    final (left, right) = (xs.reduce(math.min), xs.reduce(math.max));
    final (top, bottom) = (zs.reduce(math.min), zs.reduce(math.max));
    double fit(double pixels, double metres) =>
        math.max(pixels - 2 * padding, 1) / math.max(metres, 0.01);
    final scale = math
        .min(fit(size.width, right - left), fit(size.height, bottom - top))
        .clamp(minScale, maxScale);
    return PlanViewport(
      scale: scale,
      origin:
          size.center(Offset.zero) -
          Offset(left + right, top + bottom) * scale / 2,
    );
  }

  static const minScale = 4.0;
  static const maxScale = 2000.0;

  /// Pixels per metre.
  final double scale;

  /// Where the point (0, 0) of the room is on screen.
  final Offset origin;

  Offset toScreen(Corner c) => origin + Offset(c.x, c.z) * scale;

  Corner toRoom(Offset point) {
    final p = (point - origin) / scale;
    return Corner(p.dx, p.dy);
  }

  /// Zooms while keeping what is under [focus] in place.
  PlanViewport zoomed(double factor, Offset focus) {
    final next = (scale * factor).clamp(minScale, maxScale);
    return PlanViewport(
      scale: next,
      origin: focus - (focus - origin) * (next / scale),
    );
  }

  PlanViewport moved(Offset by) =>
      PlanViewport(scale: scale, origin: origin + by);

  @override
  bool operator ==(Object other) =>
      other is PlanViewport && other.scale == scale && other.origin == origin;

  @override
  int get hashCode => Object.hash(scale, origin);
}
