import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../engine/furniture_engine.dart';
import '../model/item.dart';
import '../theme/tokens.dart';
import 'item_shapes.dart';

/// A small drawing of an item, from the same shapes as the 3D view.
class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail(this.item, {super.key});

  final Item item;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _ThumbnailPainter(item, RoomTwinTokens.of(context)),
  );
}

class _ThumbnailPainter extends CustomPainter {
  _ThumbnailPainter(this.item, this.tokens);

  final Item item;
  final RoomTwinTokens tokens;

  // Seen from the front right and above.
  static final _sin = math.sin(0.6);
  static final _cos = math.cos(0.6);
  static const _tilt = 0.45;

  /// Right, up and towards the viewer.
  static (double, double, double) _view(double x, double y, double z) {
    final right = x * _cos - z * _sin;
    final near = x * _sin + z * _cos;
    return (
      right,
      y * math.cos(_tilt) - near * math.sin(_tilt),
      near * math.cos(_tilt) + y * math.sin(_tilt),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final triangles = <({List<Offset> points, double depth, Color color})>[];
    var box = Rect.zero;
    var first = true;
    for (final EngineItemMesh(:role, :mesh) in ItemShapes.meshes(item)) {
      final color = roleColor(role, tokens);
      (double, double, double) at(Float32List values, int i) =>
          _view(values[i * 3], values[i * 3 + 1], values[i * 3 + 2]);
      for (var t = 0; t < mesh.indices.length; t += 3) {
        final corners = [
          for (var k = 0; k < 3; k++) at(mesh.positions, mesh.indices[t + k]),
        ];
        final n = at(mesh.normals, mesh.indices[t]);
        if (n.$3 <= 0) continue;
        final points = [for (final c in corners) Offset(c.$1, -c.$2)];
        for (final p in points) {
          final dot = Rect.fromCircle(center: p, radius: 0);
          box = first ? dot : box.expandToInclude(dot);
          first = false;
        }
        // Light from the upper left.
        final light = 0.68 + 0.32 * (n.$2 * 0.8 - n.$1 * 0.5).clamp(-1.0, 1.0);
        triangles.add((
          points: points,
          depth: corners.fold(0, (sum, c) => sum + c.$3),
          color: Color.lerp(Colors.black, color, light)!,
        ));
      }
    }
    if (triangles.isEmpty) return;
    triangles.sort((a, b) => a.depth.compareTo(b.depth));
    final scale = math.min(
      size.width / math.max(box.width, 0.01),
      size.height / math.max(box.height, 0.01),
    );
    final shift = size.center(Offset.zero) - box.center * scale;
    final paint = Paint()..isAntiAlias = true;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;
    for (final triangle in triangles) {
      final path = Path()
        ..addPolygon([
          for (final p in triangle.points) p * scale + shift,
        ], true);
      canvas
        ..drawPath(path, paint..color = triangle.color)
        // Covers the hairlines between neighbouring triangles.
        ..drawPath(path, edge..color = triangle.color);
    }
  }

  @override
  bool shouldRepaint(_ThumbnailPainter old) =>
      old.item != item || old.tokens != tokens;
}
