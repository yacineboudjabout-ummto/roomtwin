import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';
import 'package:roomtwin_core/src/units/length_input.dart';

void main() {
  double? cm(String text) => parseLength(text, LengthUnit.centimetres);
  double? inches(String text) => parseLength(text, LengthUnit.inches);
  Matcher metres(double value) => closeTo(value, 1e-9);

  test('centimetres, with a point or a comma', () {
    expect(cm('420'), metres(4.2));
    expect(cm(' 418.5 '), metres(4.185));
    expect(cm('418,5'), metres(4.185));
  });

  test('digits from an Arabic keyboard', () {
    expect(cm('٤٢٠'), metres(4.2));
    expect(cm('٤١٨٫٥'), metres(4.185));
  });

  test('inches the way a tape measure is read', () {
    expect(inches('165.5'), metres(165.5 * 0.0254));
    expect(inches('165½'), metres(165.5 * 0.0254));
    expect(inches('165 1/2'), metres(165.5 * 0.0254));
    expect(inches('¾'), metres(0.75 * 0.0254));
    expect(inches('3/8'), metres(0.375 * 0.0254));
  });

  test('feet and inches', () {
    expect(inches("13'"), metres(156 * 0.0254));
    expect(inches("13' 9\""), metres(165 * 0.0254));
    expect(inches("13'9 1/2"), metres(165.5 * 0.0254));
    expect(inches('13’9”'), metres(165 * 0.0254));
  });

  test('anything unclear is not a length', () {
    for (final text in ['', ' ', 'abc', '-5', '4.2.1', '1/0', '4 2', '½½']) {
      expect(cm(text), isNull, reason: 'cm "$text"');
      expect(inches(text), isNull, reason: 'in "$text"');
    }
    // Fractions and feet belong to inches.
    expect(cm('165½'), isNull);
    expect(cm("13'"), isNull);
  });

  test('a shown length can be typed back in', () {
    for (final unit in LengthUnit.values) {
      final shown = displayLength(4.1783, 0.005, unit: unit, locale: 'fr');
      expect(parseLength(shown.value, unit), closeTo(4.1783, 0.0033));
    }
  });
}
