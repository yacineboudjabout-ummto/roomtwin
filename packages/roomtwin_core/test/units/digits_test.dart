import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/units/digits.dart';

void main() {
  test('dates use the same digits as sizes', () {
    expect(withSameDigits('٢٨ ديسمبر ٢٠٢٦'), '28 ديسمبر 2026');
    expect(withSameDigits('Dec 28, 2026'), 'Dec 28, 2026');
  });
}
