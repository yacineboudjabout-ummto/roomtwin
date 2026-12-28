import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/furniture_engine.dart';
import '../model/item.dart';
import '../theme/tokens.dart';
import 'category_look.dart';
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

  // Seen from the front right and above, as the engine sorts the parts.
  static final _sin = math.sin(0.6);
  static final _cos = math.cos(0.6);
  static final _tiltSin = math.sin(0.45);
  static final _tiltCos = math.cos(0.45);

  /// Right, up and towards the viewer.
  static (double, double, double) _view(double x, double y, double z) {
    final near = x * _sin + z * _cos;
    return (
      x * _cos - z * _sin,
      y * _tiltCos - near * _tiltSin,
      near * _tiltCos + y * _tiltSin,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final category = categoryOf(item.catalogId);
    final points = <Offset>[];
    final colors = <Color>[];
    for (final EngineItemMesh(:role, :mesh) in ItemShapes.drawing(item)) {
      final color = roleColor(role, tokens, category);
      (double, double, double) at(Float32List values, int i) =>
          _view(values[i * 3], values[i * 3 + 1], values[i * 3 + 2]);
      // Every part is convex, so its visible triangles never overlap.
      for (var t = 0; t < mesh.indices.length; t += 3) {
        final corners = [
          for (var k = 0; k < 3; k++) at(mesh.positions, mesh.indices[t + k]),
        ];
        final [a, b, c] = corners;
        final faces =
            (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
        if (faces <= 0) continue;
        for (var k = 0; k < 3; k++) {
          points.add(Offset(corners[k].$1, -corners[k].$2));
          // Light from the upper left.
          final n = at(mesh.normals, mesh.indices[t + k]);
          final light =
              0.68 + 0.32 * (n.$2 * 0.8 - n.$1 * 0.5).clamp(-1.0, 1.0);
          colors.add(Color.lerp(Colors.black, color, light)!);
        }
      }
    }
    if (points.isEmpty) return;
    var box = points.first & Size.zero;
    for (final p in points) {
      box = box.expandToInclude(p & Size.zero);
    }
    final scale = math.min(
      size.width / math.max(box.width, 0.01),
      size.height / math.max(box.height, 0.01),
    );
    final shift = size.center(Offset.zero) - box.center * scale;
    canvas.drawVertices(
      ui.Vertices(ui.VertexMode.triangles, [
        for (final p in points) p * scale + shift,
      ], colors: colors),
      BlendMode.dst,
      Paint(),
    );
  }

  @override
  bool shouldRepaint(_ThumbnailPainter old) =>
      old.item != item || old.tokens != tokens;
}
