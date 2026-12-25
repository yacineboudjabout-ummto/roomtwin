import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/furniture/fit_text.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';
import 'package:roomtwin_core/src/widgets/measure_text.dart';

void main() {
  FitText text(
    double margin,
    double uncertainty, {
    EngineAxis axis = EngineAxis.width,
    LengthUnit unit = LengthUnit.centimetres,
    EngineVerdict? verdict,
  }) => describeFit(
    margin: margin,
    uncertainty: uncertainty,
    axis: axis,
    verdict:
        verdict ??
        (margin > uncertainty
            ? EngineVerdict.fits
            : margin < -uncertainty
            ? EngineVerdict.tooBig
            : EngineVerdict.tight),
    format: MeasureFormat(lookupAppLocalizations(const Locale('en')), unit),
  );

  test('the three answers, always with the number and its doubt', () {
    final fits = text(0.04, 0.02);
    expect(fits.verdict, EngineVerdict.fits);
    expect(fits.title, 'Fits with 4 cm to spare');
    expect(fits.margin, '±2 cm');

    expect(text(0.01, 0.02).title, 'Tight: 1 cm to spare');
    expect(text(-0.01, 0.02).title, 'Tight: 1 cm too wide');
    expect(text(-0.06, 0.02).title, "Doesn't fit: 6 cm too wide");
    expect(
      text(-0.06, 0.02, axis: EngineAxis.depth).title,
      "Doesn't fit: 6 cm too deep",
    );
    expect(
      text(-0.06, 0.02, axis: EngineAxis.height).title,
      "Doesn't fit: 6 cm too tall",
    );
  });

  test('nothing to spare is said plainly', () {
    expect(text(0.001, 0.02).title, 'Tight: nothing to spare');
  });

  test('the words never contradict the rounded numbers', () {
    // 1.4 cm with 1.2 cm of doubt fits, but reads "1 cm, plus or minus 2 cm".
    expect(text(0.014, 0.012).verdict, EngineVerdict.tight);
    expect(text(-0.014, 0.012).verdict, EngineVerdict.tight);
    for (final unit in LengthUnit.values) {
      for (var margin = -0.2; margin < 0.2; margin += 0.0013) {
        for (var doubt = 0.001; doubt < 0.1; doubt += 0.0017) {
          final t = text(margin, doubt, unit: unit);
          final shown = roundedLength(margin, doubt, unit: unit);
          if (t.verdict == EngineVerdict.fits) {
            expect(shown.value, greaterThan(shown.margin));
          }
          if (t.verdict == EngineVerdict.tooBig) {
            expect(shown.value, lessThan(-shown.margin));
          }
        }
      }
    }
  });

  test('rounding never makes the answer more confident', () {
    expect(
      text(0.5, 0.01, verdict: EngineVerdict.tight).verdict,
      EngineVerdict.tight,
    );
  });
}
