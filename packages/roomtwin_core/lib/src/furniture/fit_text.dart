import 'package:flutter/foundation.dart';

import '../engine/furniture_engine.dart';
import '../units/display_measure.dart';
import '../widgets/measure_text.dart';

/// The answer to "will this fit?" in words.
@immutable
class FitText {
  const FitText({
    required this.verdict,
    required this.title,
    required this.margin,
  });

  /// What the words say. Never more certain than the engine.
  final EngineVerdict verdict;
  final String title;

  /// How far the number may be off, such as "±2 cm".
  final String margin;
}

/// Puts a fit into words. When rounding makes the number and its margin look
/// too close, the answer becomes "tight", so it never contradicts itself.
FitText describeFit({
  required double margin,
  required double uncertainty,
  required EngineAxis axis,
  required EngineVerdict verdict,
  required MeasureFormat format,
}) {
  final l10n = format.l10n;
  final shown = roundedLength(margin, uncertainty, unit: format.unit);
  final said = verdictShown(verdict, shown.value, shown.margin);
  final length = format.length(margin.abs(), uncertainty);
  final detail = shown.value == 0
      ? l10n.spareNothing
      : shown.value > 0
      ? l10n.spare(length.value)
      : switch (axis) {
          EngineAxis.width => l10n.tooWide(length.value),
          EngineAxis.depth => l10n.tooDeep(length.value),
          EngineAxis.height => l10n.tooTall(length.value),
        };
  return FitText(
    verdict: said,
    title: switch (said) {
      EngineVerdict.fits => l10n.fitYes(detail),
      EngineVerdict.tight => l10n.fitTight(detail),
      EngineVerdict.tooBig => l10n.fitNo(detail),
    },
    margin: length.margin,
  );
}

/// The engine's verdict, unless the rounded numbers would not support it.
EngineVerdict verdictShown(
  EngineVerdict verdict,
  double value,
  double margin,
) => switch (verdict) {
  EngineVerdict.fits when value <= margin => EngineVerdict.tight,
  EngineVerdict.tooBig when value >= -margin => EngineVerdict.tight,
  _ => verdict,
};
