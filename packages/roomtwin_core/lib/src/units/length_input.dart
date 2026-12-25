import 'display_measure.dart';

const _metresPerInch = 0.0254;
const _fractions = {'¼': 0.25, '½': 0.5, '¾': 0.75};

final _decimal = RegExp(r'^\d+(\.\d+)?$');
final _feet = RegExp(r"^(\d+)'\s*(.*)$");
final _wholeAndGlyph = RegExp(r'^(\d*)\s*([¼½¾])$');
final _wholeAndFraction = RegExp(r'^(?:(\d+)\s+)?(\d+)/([1-9]\d*)$');

/// Reads a length the user typed, in metres. Returns null when it is unclear,
/// so a misread number never becomes a wall.
///
/// Accepts decimal commas and Arabic digits. In inches it also accepts
/// `165½`, `165 1/2` and `13' 9"`.
double? parseLength(String text, LengthUnit unit) {
  final clean = _normalise(text);
  switch (unit) {
    case LengthUnit.centimetres:
      return _decimal.hasMatch(clean) ? double.parse(clean) / 100 : null;
    case LengthUnit.inches:
      final inches = _feetAndInches(clean);
      return inches == null ? null : inches * _metresPerInch;
  }
}

double? _feetAndInches(String text) {
  final feet = _feet.firstMatch(text);
  if (feet == null) return _inches(text);
  final rest = feet.group(2)!;
  final inches = rest.isEmpty ? 0.0 : _inches(rest);
  return inches == null ? null : int.parse(feet.group(1)!) * 12 + inches;
}

double? _inches(String text) {
  final clean = text.endsWith('"')
      ? text.substring(0, text.length - 1).trimRight()
      : text;
  if (_decimal.hasMatch(clean)) return double.parse(clean);
  if (_wholeAndGlyph.firstMatch(clean) case final match?) {
    final whole = match.group(1)!;
    return (whole.isEmpty ? 0 : int.parse(whole)) + _fractions[match.group(2)]!;
  }
  if (_wholeAndFraction.firstMatch(clean) case final match?) {
    return int.parse(match.group(1) ?? '0') +
        int.parse(match.group(2)!) / int.parse(match.group(3)!);
  }
  return null;
}

String _normalise(String text) {
  final buffer = StringBuffer();
  for (final rune in text.trim().runes) {
    buffer.write(switch (rune) {
      >= 0x0660 && <= 0x0669 => rune - 0x0660,
      >= 0x06F0 && <= 0x06F9 => rune - 0x06F0,
      0x066B || 0x2C => '.',
      0x2019 || 0x2032 => "'",
      0x201D || 0x2033 => '"',
      _ => String.fromCharCode(rune),
    });
  }
  return buffer.toString();
}
