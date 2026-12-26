import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';

/// A score on a ruler from 0 to 100, with an open mark where the room is now.
class ScoreScale extends StatelessWidget {
  const ScoreScale({
    required this.name,
    required this.value,
    required this.now,
    super.key,
  });

  final String name;
  final double value;

  /// Null when this is the room as it is now, or when there is no such score.
  final double? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final tokens = RoomTwinTokens.of(context);
    final (shown, before) = (value.round(), now?.round());
    return Semantics(
      label: before == null
          ? l10n.scoreAlone(name, shown)
          : l10n.scoreAgainst(name, shown, before),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: Gap.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: Text(name, style: text.bodyMedium)),
                const SizedBox(width: Gap.s),
                Text('$shown', style: text.titleMedium),
              ],
            ),
            const SizedBox(height: Gap.xs),
            CustomPaint(
              size: const Size.fromHeight(18),
              painter: _ScalePainter(
                value: value / 100,
                now: now == null ? null : now! / 100,
                tokens: tokens,
                isMirrored: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  const _ScalePainter({
    required this.value,
    required this.now,
    required this.tokens,
    required this.isMirrored,
  });

  final double value;
  final double? now;
  final RoomTwinTokens tokens;
  final bool isMirrored;

  /// Half the width of a mark, so that marks at 0 and 100 are whole.
  static const _reach = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (isMirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    double at(double share) => _reach + share * (size.width - 2 * _reach);
    final base = size.height - 1;
    final pencil = Paint()
      ..color = tokens.pencil
      ..strokeWidth = 1;
    canvas.drawLine(Offset(at(0), base), Offset(at(1), base), pencil);
    for (var i = 0; i <= 20; i++) {
      final height = i % 10 == 0
          ? 8.0
          : i.isEven
          ? 5.0
          : 3.0;
      final x = at(i / 20);
      canvas.drawLine(Offset(x, base), Offset(x, base - height), pencil);
    }
    canvas.drawLine(
      Offset(at(0), base),
      Offset(at(value), base),
      Paint()
        ..color = tokens.action
        ..strokeWidth = 3,
    );
    final now = this.now;
    if (now != null) {
      canvas
        ..drawPath(_mark(at(now), base), Paint()..color = tokens.sheet)
        ..drawPath(
          _mark(at(now), base),
          Paint()
            ..color = tokens.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
    }
    canvas.drawPath(_mark(at(value), base), Paint()..color = tokens.action);
  }

  /// A small triangle that points at the scale.
  static Path _mark(double x, double base) => Path()
    ..moveTo(x, base - 4)
    ..relativeLineTo(-_reach + 1, -math.sqrt(3) * (_reach - 1))
    ..relativeLineTo(2 * (_reach - 1), 0)
    ..close();

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.value != value ||
      old.now != now ||
      old.tokens != tokens ||
      old.isMirrored != isMirrored;
}
