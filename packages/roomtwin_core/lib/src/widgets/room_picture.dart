import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A small furnished room, drawn as on an architect's desk. Decoration only.
class RoomPicture extends StatelessWidget {
  const RoomPicture({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CustomPaint(painter: _RoomPicturePainter(), size: Size.infinite),
  );
}

class _RoomPicturePainter extends CustomPainter {
  const _RoomPicturePainter();

  static final _cos = math.cos(math.pi / 6);
  static const _sin = 0.5;

  /// The room is 4 wide, 4 deep and 2.6 high. The far corner is at the top.
  Offset _at(double x, double y, double z) =>
      Offset((x - z) * _cos, (x + z) * _sin - y);

  Path _shape(List<(double, double, double)> points) =>
      Path()..addPolygon([for (final (x, y, z) in points) _at(x, y, z)], true);

  @override
  void paint(Canvas canvas, Size size) {
    // From the top of the walls to the tape on the floor.
    const top = -2.6;
    const bottom = 4.4;
    final scale = math.min(size.width / 7.8, size.height / (bottom - top));
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2 - (top + bottom) / 2 * scale)
      ..scale(scale);
    void fill(List<(double, double, double)> points, int color) =>
        canvas.drawPath(_shape(points), Paint()..color = Color(color));

    // Lit from the front, so the three sides of a thing differ.
    void box(
      (double, double, double) from,
      (double, double, double) size,
      (int, int, int) colors,
    ) {
      final (x, y, z) = from;
      final (w, h, d) = size;
      fill([
        (x, y + h, z),
        (x + w, y + h, z),
        (x + w, y + h, z + d),
        (x, y + h, z + d),
      ], colors.$1);
      fill([
        (x, y, z + d),
        (x + w, y, z + d),
        (x + w, y + h, z + d),
        (x, y + h, z + d),
      ], colors.$2);
      fill([
        (x + w, y, z),
        (x + w, y, z + d),
        (x + w, y + h, z + d),
        (x + w, y + h, z),
      ], colors.$3);
    }

    fill([(0, 0, 0), (4, 0, 0), (4, 0, 4), (0, 0, 4)], 0xFFD9A873);
    for (var i = 1; i < 8; i++) {
      canvas.drawLine(
        _at(i / 2, 0, 0),
        _at(i / 2, 0, 4),
        Paint()
          ..color = const Color(0x33805020)
          ..strokeWidth = 0.025,
      );
    }
    fill([(0, 0, 0), (4, 0, 0), (4, 2.6, 0), (0, 2.6, 0)], 0xFFF3F6FF);
    fill([(0, 0, 0), (0, 0, 4), (0, 2.6, 4), (0, 2.6, 0)], 0xFFD5DEFF);
    // The window, and its light on the floor.
    fill([
      (1.7, 0.9, 0),
      (3.3, 0.9, 0),
      (3.3, 2.1, 0),
      (1.7, 2.1, 0),
    ], 0xFF7FB2FF);
    fill([
      (1.7, 0.9, 0),
      (3.3, 0.9, 0),
      (3.3, 1.35, 0),
      (1.7, 1.2, 0),
    ], 0xFFA9CCFF);
    fill([
      (2.0, 0, 1.0),
      (3.6, 0, 1.0),
      (3.9, 0, 2.6),
      (2.3, 0, 2.6),
    ], 0x55FFF3C4);
    canvas.drawLine(
      _at(2.5, 0.9, 0),
      _at(2.5, 2.1, 0),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 0.07,
    );
    // A picture on the other wall.
    fill([
      (0, 1.3, 2.3),
      (0, 1.3, 3.1),
      (0, 2.0, 3.1),
      (0, 2.0, 2.3),
    ], 0xFFF4785E);
    fill([
      (0, 1.4, 2.4),
      (0, 1.4, 3.0),
      (0, 1.7, 2.8),
      (0, 1.55, 2.6),
    ], 0xFFFFCB3D);
    // Rug, bed, bedside table with lamp, desk and plant.
    fill([
      (1.5, 0.01, 1.9),
      (3.5, 0.01, 1.9),
      (3.5, 0.01, 3.5),
      (1.5, 0.01, 3.5),
    ], 0xFF2FB3A6);
    fill([
      (1.65, 0.01, 2.05),
      (3.35, 0.01, 2.05),
      (3.35, 0.01, 3.35),
      (1.65, 0.01, 3.35),
    ], 0xFF56C7BB);
    box((0.05, 0, 0.7), (2.1, 0.35, 1.5), (0xFFA184F0, 0xFF8468D8, 0xFF7459C6));
    box((0.05, 0, 0.7), (0.1, 0.95, 1.5), (0xFFE0B27C, 0xFFC08F58, 0xFFB5834C));
    box((0.2, 0.35, 0.8), (0.45, 0.14, 0.6), (
      0xFFFFFFFF,
      0xFFE3E7F7,
      0xFFD4DAF0,
    ));
    box((0.2, 0.35, 1.5), (0.45, 0.14, 0.6), (
      0xFFFFFFFF,
      0xFFE3E7F7,
      0xFFD4DAF0,
    ));
    box((0.1, 0, 0.12), (0.5, 0.45, 0.5), (0xFFE0B27C, 0xFFC08F58, 0xFFB5834C));
    canvas
      ..drawLine(
        _at(0.35, 0.45, 0.35),
        _at(0.35, 0.8, 0.35),
        Paint()
          ..color = const Color(0xFF16213F)
          ..strokeWidth = 0.05,
      )
      ..drawPath(
        Path()..addPolygon([
          _at(0.35, 1.1, 0.35) + const Offset(-0.13, 0),
          _at(0.35, 1.1, 0.35) + const Offset(0.13, 0),
          _at(0.35, 0.78, 0.35) + const Offset(0.24, 0),
          _at(0.35, 0.78, 0.35) + const Offset(-0.24, 0),
        ], true),
        Paint()..color = const Color(0xFFFFE08A),
      );
    // A plant in the corner by the window.
    box((3.45, 0, 0.15), (0.36, 0.36, 0.36), (
      0xFFF9A08C,
      0xFFF4785E,
      0xFFDD6148,
    ));
    for (final (dx, dy, r) in const [
      (0.0, 0.95, 0.27),
      (-0.22, 0.68, 0.23),
      (0.22, 0.72, 0.22),
      (0.03, 0.62, 0.22),
    ]) {
      canvas.drawCircle(
        _at(3.63, 0.36, 0.33) - Offset(-dx, dy * 0.62),
        r,
        Paint()
          ..color = dy > 0.7
              ? const Color(0xFF5CB85F)
              : const Color(0xFF3F9A4B),
      );
    }
    // The tape that measures it all.
    final tape = Paint()
      ..color = const Color(0xFFFFCB3D)
      ..strokeWidth = 0.13;
    canvas.drawLine(_at(0, 0, 4.35), _at(4, 0, 4.35), tape);
    canvas.drawLine(_at(4.35, 0, 0), _at(4.35, 0, 4), tape);
    final tick = Paint()
      ..color = const Color(0xFF16213F)
      ..strokeWidth = 0.035;
    for (var i = 0; i <= 8; i++) {
      final long = i.isEven ? 0.12 : 0.05;
      canvas
        ..drawLine(_at(i / 2, 0, 4.3), _at(i / 2, 0, 4.3 + long), tick)
        ..drawLine(_at(4.3, 0, i / 2), _at(4.3 + long, 0, i / 2), tick);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoomPicturePainter old) => false;
}
