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
    this.found,
    this.showAim = true,
  });

  final ScanFrame frame;
  final ScanView view;

  /// Walls found automatically.
  final FoundRoom? found;

  /// The user has to aim at something.
  final bool showAim;
  final RoomTwinTokens tokens;

  static const _light = Color(0xFFF7FAF9);
  static const _dark = Color(0xFF1D2B2A);

  @override
  void paint(Canvas canvas, Size size) {
    final camera = CameraView(frame, size);
    // Marks from an earlier world would float in the wrong place.
    final corners = [
      if (!view.isElsewhere)
        for (final c in view.corners) c.toVector(),
    ];
    final aim = showAim ? view.aim : null;
    final ceiling = view.ceiling;
    _foundWalls(canvas, camera);

    void line(Vector3 from, Vector3 to) {
      final seen = camera.lineToScreen(from, to);
      if (seen != null) _line(canvas, seen.$1, seen.$2);
    }

    for (var i = 0; i + 1 < corners.length; i++) {
      line(corners[i], corners[i + 1]);
    }
    if (view.closed && corners.isNotEmpty) {
      line(corners.last, corners.first);
    } else if (aim != null && corners.isNotEmpty) {
      line(corners.last, aim.point.toVector());
    }
    if (ceiling != null && corners.isNotEmpty) {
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
    if (showAim) _reticle(canvas, size.center(Offset.zero));
  }

  /// Along the floor, and up at every corner. Guesses are dashed.
  void _foundWalls(Canvas canvas, CameraView camera) {
    final walls = found?.walls ?? const <FoundWall>[];
    final up = Vector3(0, found?.ceiling ?? 2.3, 0);
    for (final (index, wall) in walls.indexed) {
      final from = wall.from.toVector();
      final to = walls[(index + 1) % walls.length].from.toVector();
      final edges = [(from, from + up)];
      if (wall.guessed) {
        final steps = (from.distanceTo(to) / 0.3).ceil();
        for (var i = 0; i < steps; i++) {
          final step = (to - from) / steps.toDouble();
          final start = from + step * i.toDouble();
          edges.add((start, start + step * 0.5));
        }
      } else {
        edges
          ..add((from, to))
          ..add((from + up, to + up));
      }
      for (final (a, b) in edges) {
        final seen = camera.lineToScreen(a, b);
        if (seen != null) _line(canvas, seen.$1, seen.$2);
      }
    }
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
      old.view != view ||
      old.frame != frame ||
      old.found != found ||
      old.showAim != showAim ||
      old.tokens != tokens;
}

/// The marked corners from above, so the user sees what is still missing.
class ScanMapPainter extends CustomPainter {
  const ScanMapPainter({required this.view, required this.tokens, this.found});

  final ScanView view;
  final FoundRoom? found;
  final RoomTwinTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final walls = found?.walls;
    final aim = walls == null ? view.aim?.point : null;
    final corners = [
      if (walls == null)
        for (final c in view.corners) Offset(c.x, c.z)
      else
        for (final wall in walls) Offset(wall.from.x, wall.from.z),
    ];
    final all = [...corners, if (aim != null) Offset(aim.x, aim.z)];
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      Paint()..color = tokens.actionSoft,
    );
    if (all.isEmpty) return;
    var bounds = Rect.fromPoints(all.first, all.first);
    for (final point in all) {
      bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
    }
    // Never closer than 2 m across, so the first corners do not jump about.
    final scale = (size.shortestSide - 20) / math.max(bounds.longestSide, 2.0);
    Offset place(Offset p) =>
        size.center(Offset.zero) + (p - bounds.center) * scale;

    final isClosed = view.closed || walls != null;
    for (var i = 0; i < corners.length - (isClosed ? 0 : 1); i++) {
      final (a, b) = (
        place(corners[i]),
        place(corners[(i + 1) % corners.length]),
      );
      final isGuess = walls?[i].guessed ?? false;
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = isGuess ? tokens.pencil : tokens.action
          ..strokeWidth = isGuess ? 1.5 : 4
          ..strokeCap = StrokeCap.round,
      );
    }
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
      canvas.drawCircle(place(corner), 4.5, Paint()..color = tokens.ink);
    }
  }

  @override
  bool shouldRepaint(ScanMapPainter old) =>
      old.view != view || old.found != found || old.tokens != tokens;
}
