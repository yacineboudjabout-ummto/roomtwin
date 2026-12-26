import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../../engine/scan_engine.dart';
import '../../scanning/camera_view.dart';
import '../../scanning/room_scanner.dart';
import '../../theme/tokens.dart';

/// Draws the marked walls on the camera picture, and how exact a mark would be
/// right now: the yellow disc lies on the floor and is as large as the error.
class ScanOverlayPainter extends CustomPainter {
  const ScanOverlayPainter({
    required this.frame,
    required this.view,
    required this.tokens,
  });

  final ScanFrame frame;
  final ScanView view;
  final RoomTwinTokens tokens;

  static const _light = Color(0xFFF7FAF9);
  static const _dark = Color(0xFF1D2B2A);

  @override
  void paint(Canvas canvas, Size size) {
    final camera = CameraView(frame, size);
    final corners = [for (final c in view.corners) c.toVector()];
    final aim = view.aim;
    final ceiling = view.ceiling;

    void line(Vector3 from, Vector3 to) {
      final seen = camera.lineToScreen(from, to);
      if (seen != null) _line(canvas, seen.$1, seen.$2);
    }

    for (var i = 0; i + 1 < corners.length; i++) {
      line(corners[i], corners[i + 1]);
    }
    if (view.closed) {
      line(corners.last, corners.first);
    } else if (aim != null && corners.isNotEmpty) {
      line(corners.last, aim.point.toVector());
    }
    if (ceiling != null) {
      final foot = corners[ceiling.corner];
      line(foot, foot + Vector3(0, ceiling.height, 0));
    }
    for (final corner in corners) {
      final at = camera.toScreen(corner);
      if (at == null) continue;
      canvas
        ..drawCircle(at, 7, Paint()..color = _dark)
        ..drawCircle(at, 5, Paint()..color = _light);
    }

    final disc = aim == null
        ? null
        : camera.circleOnFloor(aim.point.toVector(), aim.uncertainty);
    if (disc != null) {
      canvas
        ..drawPath(disc, Paint()..color = tokens.tape.withValues(alpha: 0.55))
        ..drawPath(
          disc,
          Paint()
            ..color = tokens.tape
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    }
    _reticle(canvas, size.center(Offset.zero));
  }

  /// A dark edge keeps lines visible on light floors.
  void _line(Canvas canvas, Offset from, Offset to) {
    for (final (color, width) in const [(_dark, 6.0), (_light, 3.0)]) {
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Four ticks around the exact point, which stays free.
  void _reticle(Canvas canvas, Offset centre) {
    for (var i = 0; i < 4; i++) {
      final way = Offset.fromDirection(i * math.pi / 2);
      _line(canvas, centre + way * 12, centre + way * 24);
    }
    canvas
      ..drawCircle(centre, 3, Paint()..color = _dark)
      ..drawCircle(centre, 1.8, Paint()..color = _light);
  }

  @override
  bool shouldRepaint(ScanOverlayPainter old) =>
      old.view != view || old.frame != frame || old.tokens != tokens;
}

/// The marked corners from above, so the user sees what is still missing.
class ScanMapPainter extends CustomPainter {
  const ScanMapPainter({required this.view, required this.tokens});

  final ScanView view;
  final RoomTwinTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final aim = view.aim?.point;
    final corners = [for (final c in view.corners) Offset(c.x, c.z)];
    final all = [...corners, if (aim != null) Offset(aim.x, aim.z)];
    if (all.isEmpty) return;
    var bounds = Rect.fromPoints(all.first, all.first);
    for (final point in all) {
      bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
    }
    // Never closer than 2 m across, so the first corners do not jump about.
    final scale = (size.shortestSide - 20) / math.max(bounds.longestSide, 2.0);
    Offset place(Offset p) =>
        size.center(Offset.zero) + (p - bounds.center) * scale;

    final path = Path();
    for (final (index, corner) in corners.indexed) {
      final at = place(corner);
      index == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    if (view.closed) path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = tokens.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    if (aim != null) {
      final to = place(Offset(aim.x, aim.z));
      if (corners.isNotEmpty) {
        canvas.drawLine(
          place(corners.last),
          to,
          Paint()
            ..color = tokens.pencil
            ..strokeWidth = 1.5,
        );
      }
      canvas.drawCircle(to, 3, Paint()..color = tokens.pencil);
    }
    for (final corner in corners) {
      canvas.drawCircle(place(corner), 3.5, Paint()..color = tokens.ink);
    }
  }

  @override
  bool shouldRepaint(ScanMapPainter old) =>
      old.view != view || old.tokens != tokens;
}
