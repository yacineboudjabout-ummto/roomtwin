import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// The unit system the user reads. Everything is stored in metres.
enum LengthUnit { centimetres, inches }

/// A rounded value and its margin, as text without unit names.
@immutable
class DisplayMeasure {
  const DisplayMeasure(this.value, this.margin);

  final String value;
  final String margin;

  @override
  bool operator ==(Object other) =>
      other is DisplayMeasure && other.value == value && other.margin == margin;

  @override
  int get hashCode => Object.hash(value, margin);

  @override
  String toString() => '$value ±$margin';
}

const _metresPerInch = 0.0254;
const _squareMetresPerSquareFoot = 0.3048 * 0.3048;

const _decimalSteps = [0.1, 0.5, 1.0, 5.0, 10.0, 50.0, 100.0];
const _inchSteps = [0.25, 0.5, 1.0, 5.0, 10.0, 50.0];

/// Rounds a length so that it never claims more than its [uncertainty] allows.
/// The margin is rounded up.
DisplayMeasure displayLength(
  double metres,
  double uncertainty, {
  required LengthUnit unit,
  required String locale,
}) {
  final shown = roundedLength(metres, uncertainty, unit: unit);
  switch (unit) {
    case LengthUnit.centimetres:
      final format = NumberFormat('0.#', locale);
      return DisplayMeasure(
        format.format(shown.value),
        format.format(shown.margin),
      );
    case LengthUnit.inches:
      return DisplayMeasure(
        _quarters(shown.value, locale),
        _quarters(shown.margin, locale),
      );
  }
}

/// The numbers behind [displayLength], in centimetres or inches. Decisions
/// that appear next to a number must use these, so they never contradict it.
({double value, double margin}) roundedLength(
  double metres,
  double uncertainty, {
  required LengthUnit unit,
}) {
  _check(metres, uncertainty);
  switch (unit) {
    case LengthUnit.centimetres:
      final margin = uncertainty * 100;
      return (
        value: _roundTo(metres * 100, _coarsestStep(_decimalSteps, margin)),
        margin: _marginUp(margin, margin < 1 ? 0.1 : 1),
      );
    case LengthUnit.inches:
      final margin = uncertainty / _metresPerInch;
      return (
        value: _roundTo(
          metres / _metresPerInch,
          _coarsestStep(_inchSteps, margin),
        ),
        margin: _marginUp(margin, margin < 1 ? 0.25 : 1),
      );
  }
}

/// Like [displayLength], in square metres or square feet.
DisplayMeasure displayArea(
  double squareMetres,
  double uncertainty, {
  required LengthUnit unit,
  required String locale,
}) {
  _check(squareMetres, uncertainty);
  final size = switch (unit) {
    LengthUnit.centimetres => 1.0,
    LengthUnit.inches => _squareMetresPerSquareFoot,
  };
  return _decimal(squareMetres / size, uncertainty / size, locale);
}

void _check(double value, double uncertainty) {
  if (!value.isFinite) {
    throw ArgumentError.value(value, 'value', 'must be finite');
  }
  if (!uncertainty.isFinite || uncertainty < 0) {
    throw ArgumentError.value(uncertainty, 'uncertainty', 'must be 0 or more');
  }
}

DisplayMeasure _decimal(double value, double margin, String locale) {
  final format = NumberFormat('0.#', locale);
  final step = _coarsestStep(_decimalSteps, margin);
  return DisplayMeasure(
    format.format(_roundTo(value, step)),
    format.format(_marginUp(margin, margin < 1 ? 0.1 : 1)),
  );
}

/// The largest step that is no larger than [margin].
double _coarsestStep(List<double> steps, double margin) =>
    steps.lastWhere((s) => s <= margin + 1e-9, orElse: () => steps.first);

double _roundTo(double value, double step) => (value / step).round() * step;

/// Rounds up to a whole [step], at least one, ignoring floating point dust.
double _marginUp(double margin, double step) {
  final steps = (margin / step - 1e-6).ceil();
  return (steps < 1 ? 1 : steps) * step;
}

String _quarters(double inches, String locale) {
  final quarters = (inches.abs() * 4).round();
  final whole = quarters ~/ 4;
  final fraction = const ['', '¼', '½', '¾'][quarters % 4];
  final sign = inches < 0 && quarters > 0 ? '-' : '';
  final digits = whole == 0 && fraction.isNotEmpty
      ? ''
      : NumberFormat('0', locale).format(whole);
  return '$sign$digits$fraction';
}
