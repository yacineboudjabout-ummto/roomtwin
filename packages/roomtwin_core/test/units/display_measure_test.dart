import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

void main() {
  DisplayMeasure cm(
    double metres,
    double uncertainty, [
    String locale = 'en',
  ]) => displayLength(
    metres,
    uncertainty,
    unit: LengthUnit.centimetres,
    locale: locale,
  );
  DisplayMeasure inches(double metres, double uncertainty) =>
      displayLength(metres, uncertainty, unit: LengthUnit.inches, locale: 'en');

  group('centimetres', () {
    test('a value is never shown finer than its uncertainty', () {
      expect(cm(4.1849, 0.02), const DisplayMeasure('418', '2'));
    });

    test('a careful tape measurement keeps its half centimetre', () {
      expect(cm(4.1849, 0.005), const DisplayMeasure('418.5', '0.5'));
    });

    test('a rough scan is rounded to ten centimetres', () {
      expect(cm(4.1849, 0.126), const DisplayMeasure('420', '13'));
    });

    test('the margin is rounded up, so doubt is never understated', () {
      expect(cm(1, 0.0201).margin, '3');
      expect(cm(1, 0.0061).margin, '0.7');
    });

    test('floating point dust does not push the margin up a step', () {
      expect(cm(1, 0.1 + 0.2 - 0.28).margin, '2');
    });

    test('a value without stated doubt still admits one millimetre', () {
      expect(cm(1.2, 0), const DisplayMeasure('120', '0.1'));
    });

    test('French uses a decimal comma', () {
      expect(cm(4.1849, 0.005, 'fr'), const DisplayMeasure('418,5', '0,5'));
    });

    test('Arabic uses the same digits as the tape measure', () {
      expect(cm(4.1849, 0.005, 'ar').value, matches(RegExp(r'^418\D5$')));
    });
  });

  group('inches', () {
    test('two centimetres of doubt gives halves of an inch', () {
      expect(inches(4.1849, 0.02), const DisplayMeasure('165', '1'));
      expect(inches(4.178, 0.02), const DisplayMeasure('164½', '1'));
    });

    test('a tape measurement shows quarters, the finest our font can draw', () {
      expect(inches(0.0254 * 10.3, 0.0033), const DisplayMeasure('10¼', '¼'));
    });

    test('less than one inch has no leading zero', () {
      expect(inches(0.0254 * 0.5, 0.0064).value, '½');
    });

    test('negative values keep their sign, so an overlap is not hidden', () {
      expect(inches(-0.0254 * 2.5, 0.0128).value, '-2½');
    });
  });

  test('area follows the same rule in both unit systems', () {
    expect(
      displayArea(13.02, 0.78, unit: LengthUnit.centimetres, locale: 'en'),
      const DisplayMeasure('13', '0.8'),
    );
    expect(
      displayArea(13.02, 0.78, unit: LengthUnit.inches, locale: 'en'),
      const DisplayMeasure('140', '9'),
    );
  });

  test('a broken number is refused instead of shown', () {
    expect(() => cm(double.nan, 0.01), throwsArgumentError);
    expect(() => cm(1, -0.01), throwsArgumentError);
  });
}
