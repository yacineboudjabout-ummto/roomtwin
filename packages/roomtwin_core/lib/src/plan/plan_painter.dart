import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../model/room.dart';
import '../theme/tokens.dart';
import 'plan_target.dart';
import 'plan_viewport.dart';

/// Draws the room from above, the way an architect would.
class PlanPainter extends CustomPainter {
  PlanPainter({
    required this.room,
    required this.view,
    required this.tokens,
    required this.wallLabels,
    required this.labelStyle,
    required this.textDirection,
    this.selected,
    this.showHandles = true,
  });

  final Room room;
  final PlanViewport view;
  final RoomTwinTokens tokens;

  /// One text per wall.
  final List<String> wallLabels;
  final TextStyle labelStyle;
  final TextDirection textDirection;
  final PlanTarget? selected;
  final bool showHandles;

  static const _wallThickness = 0.12;
  static const _gridStep = 0.5;

  Offset _screen(Offset p) => view.toScreen(Corner(p.dx, p.dy));

  double get _thickness => math.max(_wallThickness * view.scale, 5);

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _grid(canvas, size);
    final outline = Path()
      ..addPolygon([for (final c in room.corners) view.toScreen(c)], true);
    // Rooms are measured inside, so the wall lies outside the outline. The
    // floor covers the inner half of the line.
    canvas.drawPath(
      outline,
      _line(tokens.ink, _thickness * 2)..strokeJoin = StrokeJoin.miter,
    );
    canvas.drawPath(outline, Paint()..color = tokens.sheet);
    // Under the openings, so a selected wall still shows its windows.
    if (selected case WallTarget(:final index)) _selectedWall(canvas, index);
    for (final (index, opening) in room.openings.indexed) {
      _opening(canvas, opening, selected == OpeningTarget(index));
    }
    for (var i = 0; i < room.corners.length; i++) {
      _dimension(canvas, i);
    }
    if (showHandles) _handles(canvas);
  }

  void _grid(Canvas canvas, Size size) {
    final step = _gridStep * view.scale;
    if (step < 8) return;
    final paint = _line(tokens.pencil.withValues(alpha: 0.18), 1);
    for (var x = view.origin.dx % step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = view.origin.dy % step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  /// Direction out of the room, on screen.
  Offset _outwards(int wall) {
    final d = wallDirection(room, wall);
    return Offset(d.dy, -d.dx);
  }

  /// True for the inner corner of an L-shape.
  bool _pointsInwards(int corner) {
    final before = wallDirection(
      room,
      (corner + room.corners.length - 1) % room.corners.length,
    );
    final after = wallDirection(room, corner);
    return before.dx * after.dy - before.dy * after.dx < -1e-6;
  }

  void _selectedWall(Canvas canvas, int wall) {
    if (wall >= room.corners.length) return;
    final line = wallLine(room, wall);
    final shift = _outwards(wall) * _thickness / 2;
    canvas.drawLine(
      _screen(line.start) + shift,
      _screen(line.end) + shift,
      _line(tokens.action, _thickness + 2),
    );
  }

  void _opening(Canvas canvas, Opening opening, bool isSelected) {
    final line = openingLine(room, opening);
    final (a, b) = (_screen(line.start), _screen(line.end));
    final out = _outwards(opening.wallIndex);
    final color = isSelected ? tokens.action : tokens.ink;
    final middle = out * _thickness / 2;
    canvas.drawLine(
      a + middle,
      b + middle,
      _line(tokens.background, _thickness + 1.5),
    );
    final thin = _line(color, isSelected ? 3 : 1.5);
    // The cut ends of the wall.
    canvas
      ..drawLine(a, a + out * _thickness, thin)
      ..drawLine(b, b + out * _thickness, thin);
    switch (opening.kind) {
      case OpeningKind.window:
        for (final depth in const [0.0, 0.5, 1.0]) {
          final shift = out * _thickness * depth;
          canvas.drawLine(a + shift, b + shift, thin);
        }
      case OpeningKind.passage:
        _dashed(canvas, Path()..addPolygon([a, b], false), thin);
      case OpeningKind.door:
        _doorLeaf(canvas, opening, a, b, out, color, isSelected);
    }
  }

  void _doorLeaf(
    Canvas canvas,
    Opening door,
    Offset a,
    Offset b,
    Offset out,
    Color color,
    bool isSelected,
  ) {
    // Seen from inside and facing the wall, its first corner is on the left.
    final (hinge, latch) = door.hinge == HingeSide.left ? (a, b) : (b, a);
    final inward = door.swing == DoorSwing.inward;
    final swing = inward ? -out : out;
    final foot = inward ? Offset.zero : out * _thickness;
    final width = (b - a).distance;
    final tip = hinge + foot + swing * width;
    canvas.drawLine(hinge + foot, tip, _line(color, isSelected ? 4 : 2.5));
    final closed = (latch - hinge) / width;
    final clockwise = swing.dx * closed.dy - swing.dy * closed.dx > 0;
    final arc = Path()
      ..moveTo(tip.dx, tip.dy)
      ..arcToPoint(
        latch + foot,
        radius: Radius.circular(width),
        clockwise: clockwise,
      );
    _dashed(canvas, arc, _line(tokens.pencil, 1.2));
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 8) {
        canvas.drawPath(metric.extractPath(at, at + 4), paint);
      }
    }
  }

  void _dimension(Canvas canvas, int wall) {
    final line = wallLine(room, wall);
    final (a, b) = (_screen(line.start), _screen(line.end));
    final isSelected = selected == WallTarget(wall);
    final text = TextPainter(
      text: TextSpan(
        text: wallLabels[wall],
        style: labelStyle.copyWith(
          color: isSelected ? tokens.action : tokens.ink,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    final length = (b - a).distance;
    // A label wider than its wall would collide with its neighbours. The wall
    // still shows its length when selected, and in the list.
    if (text.width + 8 > length && !isSelected) {
      text.dispose();
      return;
    }
    // Outside, except at a corner that points into the room: there, the lines
    // of its two walls would cross.
    final next = (wall + 1) % room.corners.length;
    final inside = _pointsInwards(wall) || _pointsInwards(next);
    final out = inside ? -_outwards(wall) : _outwards(wall);
    final gap = inside ? 0.0 : _thickness;
    final offset = out * (gap + 16);
    final pencil = _line(tokens.pencil, 1);
    canvas.drawLine(a + offset, b + offset, pencil);
    final along = (b - a) / length;
    final tick = (along - out) * 5;
    for (final end in [a, b]) {
      canvas
        ..drawLine(end + out * (gap + 6), end + out * (gap + 20), pencil)
        ..drawLine(
          end + offset - tick,
          end + offset + tick,
          _line(tokens.ink, 1.8),
        );
    }
    // Text runs along the wall and is never upside down.
    var angle = along.direction;
    if (angle > math.pi / 2 - 1e-6 || angle < -math.pi / 2 - 1e-6) {
      angle += math.pi;
    }
    canvas
      ..save()
      ..translate((a.dx + b.dx) / 2 + offset.dx, (a.dy + b.dy) / 2 + offset.dy)
      ..rotate(angle);
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: text.width + 8,
      height: text.height,
    );
    canvas.drawRect(
      box,
      Paint()..color = inside ? tokens.sheet : tokens.background,
    );
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
    text.dispose();
  }

  void _handles(Canvas canvas) {
    for (final (index, corner) in room.corners.indexed) {
      final isSelected = selected == CornerTarget(index);
      final center = view.toScreen(corner);
      final radius = isSelected ? 10.0 : 7.0;
      canvas
        ..drawCircle(
          center,
          radius,
          Paint()..color = isSelected ? tokens.action : tokens.sheet,
        )
        ..drawCircle(
          center,
          radius,
          _line(isSelected ? tokens.onAction : tokens.action, 2.5),
        );
    }
  }

  @override
  bool shouldRepaint(PlanPainter old) =>
      old.room != room ||
      old.view != view ||
      old.tokens != tokens ||
      old.selected != selected ||
      old.labelStyle != labelStyle ||
      old.wallLabels.join('\n') != wallLabels.join('\n');
}
