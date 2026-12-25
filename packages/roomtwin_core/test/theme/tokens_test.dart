import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/theme/tokens.dart';

void main() {
  double contrast(Color a, Color b) {
    final l = [a.computeLuminance(), b.computeLuminance()]..sort();
    return (l[1] + 0.05) / (l[0] + 0.05);
  }

  for (final (name, t) in [
    ('light', RoomTwinTokens.light),
    ('dark', RoomTwinTokens.dark),
  ]) {
    test('$name: every text colour is readable on every surface', () {
      for (final text in [t.ink, t.pencil, t.action, t.redline]) {
        for (final surface in [t.background, t.sheet]) {
          expect(contrast(text, surface), greaterThanOrEqualTo(4.5));
        }
      }
      expect(contrast(t.onAction, t.action), greaterThanOrEqualTo(4.5));
      expect(contrast(t.onTape, t.tape), greaterThanOrEqualTo(4.5));
    });
  }
}
