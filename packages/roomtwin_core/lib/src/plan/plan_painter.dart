import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../engine/furniture_engine.dart';
import '../furniture/category_look.dart';
import '../furniture/item_shapes.dart';
import '../model/item.dart';
import '../model/room.dart';
import '../theme/tokens.dart';
import 'plan_target.dart';
import 'plan_viewport.dart';

/// An item with what the plan says about it.
@immutable
class PlanItem {
  const PlanItem(this.item, this.name, this.fit);

  final Item item;
  final String name;
  final EngineFit fit;
}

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
    this.showDimensions = true,
    this.showNames = true,
    this.hasGrid = true,
    this.items = const [],
    this.gapLabels = const [],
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
  final bool showDimensions;

  /// Of the furniture.
  final bool showNames;
  final bool hasGrid;
  final List<PlanItem> items;

  /// Distances around the selected item: left, right, back and front.
  final List<String> gapLabels;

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
    if (hasGrid) _grid(canvas, size);
    final outline = Path()
      ..addPolygon([for (final c in room.corners) view.toScreen(c)], true);
    // Rooms are measured inside, so the wall lies outside the outline. The
    // floor covers the inner half of the line.
    canvas.drawPath(
      outline,
      _line(tokens.ink, _thickness * 2)..strokeJoin = StrokeJoin.miter,
    );
    canvas.drawPath(outline, Paint()..color = tokens.sheet);
    for (final wall in room.guessedWalls) {
      _guessedWall(canvas, wall);
    }
    // Under the openings, so a selected wall still shows its windows.
    if (selected case WallTarget(:final index)) _selectedWall(canvas, index);
    for (final (index, opening) in room.openings.indexed) {
      _opening(canvas, opening, selected == OpeningTarget(index));
    }
    if (showDimensions) {
      for (var i = 0; i < room.corners.length; i++) {
        _dimension(canvas, i);
      }
    }
    _items(canvas);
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

  /// Broken up, because nobody saw it properly.
  void _guessedWall(Canvas canvas, int wall) {
    final line = wallLine(room, wall);
    final shift = _outwards(wall) * (_thickness / 2 + 1);
    final path = Path()
      ..addPolygon([
        _screen(line.start) + shift,
        _screen(line.end) + shift,
      ], false);
    final gap = _line(tokens.background, _thickness + 1);
    for (final metric in path.computeMetrics()) {
      for (var at = 8.0; at < metric.length; at += 14) {
        canvas.drawPath(metric.extractPath(at, at + 6), gap);
      }
    }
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

  void _items(Canvas canvas) {
    double top(PlanItem i) => i.item.y + i.item.size.height;
    final order = [for (var i = 0; i < items.length; i++) i]
      ..sort((a, b) => top(items[a]).compareTo(top(items[b])));
    final chosen = switch (selected) {
      ItemTarget(:final index) when index < items.length => index,
      _ => null,
    };
    if (chosen != null) _tolerance(canvas, items[chosen]);
    for (final index in order) {
      _item(canvas, items[index], isSelected: index == chosen);
    }
    if (!showNames) return;
    for (final index in order) {
      // The name of a desk would run through the monitor on it.
      if (index != chosen && _isCovered(index)) continue;
      _itemName(canvas, items[index], isSelected: index == chosen);
    }
    if (chosen != null) _gaps(canvas, items[chosen]);
  }

  bool _isCovered(int index) {
    final item = items[index].item;
    return items.any((other) {
      final o = other.item;
      final (dx, dz) = (item.x - o.x, item.z - o.z);
      final (s, c) = (math.sin(o.rotation), math.cos(o.rotation));
      return !identical(o, item) &&
          o.y + o.size.height > item.y + item.size.height &&
          (dx * c - dz * s).abs() < o.size.width / 2 &&
          (dx * s + dz * c).abs() < o.size.depth / 2;
    });
  }

  Color _itemColor(PlanItem planItem, {required bool isSelected}) =>
      isInConflict(planItem.fit)
      ? tokens.redline
      : isSelected
      ? tokens.action
      : tokens.ink;

  void _item(Canvas canvas, PlanItem planItem, {required bool isSelected}) {
    final item = planItem.item;
    final inConflict = isInConflict(planItem.fit);
    final color = _itemColor(planItem, isSelected: isSelected);
    final line = _line(color, isSelected || inConflict ? 2.2 : 1.1);
    final fill = Paint()
      ..color =
          categoryOf(item.catalogId)?.tint(tokens) ??
          Color.lerp(tokens.sheet, tokens.pencil, 0.14)!;
    canvas
      ..save()
      ..translate(
        view.toScreen(Corner(item.x, item.z)).dx,
        view.toScreen(Corner(item.x, item.z)).dy,
      )
      ..rotate(-item.rotation);
    for (final shape in ItemShapes.plan(item)) {
      final rect = _rect(shape);
      if (shape.round) {
        canvas
          ..drawOval(rect, fill)
          ..drawOval(rect, line);
      } else {
        canvas
          ..drawRect(rect, fill)
          ..drawRect(rect, line);
      }
    }
    if (inConflict) _hatch(canvas, item);
    canvas.restore();
  }

  Rect _rect(EnginePlanShape shape) => Rect.fromLTRB(
    shape.left * view.scale,
    shape.back * view.scale,
    shape.right * view.scale,
    shape.front * view.scale,
  );

  /// Stripes, so a conflict shows without colour.
  void _hatch(Canvas canvas, Item item) {
    final size = item.size;
    final half = Offset(size.width, size.depth) * view.scale / 2;
    var outline = Path();
    for (final shape in ItemShapes.plan(item)) {
      final rect = _rect(shape);
      outline = Path.combine(
        PathOperation.union,
        outline,
        shape.round ? (Path()..addOval(rect)) : (Path()..addRect(rect)),
      );
    }
    final paint = _line(tokens.redline.withValues(alpha: 0.55), 1);
    canvas
      ..save()
      ..clipPath(outline);
    final reach = half.dx + half.dy;
    for (var at = -reach; at < reach; at += 9) {
      canvas.drawLine(
        Offset(at - half.dy, half.dy),
        Offset(at + half.dy, -half.dy),
        paint,
      );
    }
    canvas.restore();
  }

  void _itemName(Canvas canvas, PlanItem planItem, {required bool isSelected}) {
    final item = planItem.item;
    final color = _itemColor(planItem, isSelected: isSelected);
    final middle = view.toScreen(Corner(item.x, item.z));
    final text = _text(
      item.locked ? '${planItem.name} \u{1F512}' : planItem.name,
      color,
    );
    final (w, d) = (item.size.width * view.scale, item.size.depth * view.scale);
    final along = w >= d;
    if (text.width + 8 <= math.max(w, d) && text.height <= math.min(w, d)) {
      canvas
        ..save()
        ..translate(middle.dx, middle.dy)
        ..rotate(-item.rotation);
      // Never upside down, whichever way the item is turned.
      var turn = along ? 0.0 : math.pi / 2;
      final shown = (turn - item.rotation) % (2 * math.pi);
      if (shown > math.pi / 2 + 1e-6 && shown <= 3 * math.pi / 2 + 1e-6) {
        turn += math.pi;
      }
      canvas.rotate(turn);
      final box = Rect.fromCenter(
        center: Offset.zero,
        width: text.width + 6,
        height: text.height,
      );
      canvas.drawRect(
        box,
        Paint()..color = tokens.sheet.withValues(alpha: 0.85),
      );
      text.paint(canvas, box.topLeft + const Offset(3, 0));
      canvas.restore();
    }
    text.dispose();
  }

  TextPainter _text(String text, Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: labelStyle.copyWith(color: color),
    ),
    textDirection: textDirection,
  )..layout();

  /// The signature of the app: how far the deciding walls may be off, at the
  /// same scale as the gap.
  void _tolerance(Canvas canvas, PlanItem planItem) {
    final fit = planItem.fit;
    // With lots of room to spare the band says nothing useful.
    if (fit.axis == EngineAxis.height || fit.margin > 0.5) return;
    final sides = fit.axis == EngineAxis.width ? const [0, 1] : const [2, 3];
    final half = math.max(fit.uncertainty * view.scale, 1.5);
    final item = planItem.item;
    final across = fit.axis == EngineAxis.width
        ? item.size.depth
        : item.size.width;
    final turn = -item.rotation + (sides.first == 0 ? 0 : math.pi / 2);
    for (final side in sides) {
      final gap = fit.gaps[side];
      if (gap.wall == null && gap.item == null) continue;
      final at = view.toScreen(Corner(gap.to.x, gap.to.z));
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(turn)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: half * 2,
            height: across * view.scale + 12,
          ),
          Paint()..color = tokens.tape,
        )
        ..restore();
    }
  }

  void _gaps(Canvas canvas, PlanItem planItem) {
    for (final (side, gap) in planItem.fit.gaps.indexed) {
      if (gap.wall == null && gap.item == null) continue;
      if (gap.distance.abs() < 0.005 || side >= gapLabels.length) continue;
      final a = view.toScreen(Corner(gap.from.x, gap.from.z));
      final b = view.toScreen(Corner(gap.to.x, gap.to.z));
      final color = gap.distance < 0 ? tokens.redline : tokens.ink;
      final length = (b - a).distance;
      if (length < 1) continue;
      final along = (b - a) / length;
      final tick = Offset(along.dx - along.dy, along.dy + along.dx) * 4;
      canvas.drawLine(a, b, _line(color, 1.2));
      for (final end in [a, b]) {
        canvas.drawLine(end - tick, end + tick, _line(color, 1.8));
      }
      final text = _text(gapLabels[side], color);
      // Beside the line when there is no room on it.
      final onLine = text.width + 16 < length || along.dx.abs() < 0.5;
      final centre =
          (a + b) / 2 +
          (onLine && length > text.height + 12
              ? Offset.zero
              : Offset(-along.dy, along.dx) * (text.height * 0.5 + 8));
      final box = Rect.fromCenter(
        center: centre,
        width: text.width + 6,
        height: text.height,
      );
      canvas.drawRect(
        box,
        Paint()..color = tokens.sheet.withValues(alpha: 0.9),
      );
      text
        ..paint(canvas, box.topLeft + const Offset(3, 0))
        ..dispose();
    }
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
      items.isNotEmpty ||
      old.items.isNotEmpty ||
      old.room != room ||
      old.view != view ||
      old.tokens != tokens ||
      old.selected != selected ||
      old.showDimensions != showDimensions ||
      old.labelStyle != labelStyle ||
      old.wallLabels.join('\n') != wallLabels.join('\n');
}
