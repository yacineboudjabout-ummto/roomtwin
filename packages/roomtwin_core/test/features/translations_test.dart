import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, Object?> load(String language) =>
      (jsonDecode(File('lib/src/l10n/app_$language.arb').readAsStringSync())
            as Map<String, Object?>)
        ..removeWhere((key, _) => key.startsWith('@'));

  for (final language in ['fr', 'ar']) {
    test('$language has every message, and none is left in English', () {
      final english = load('en');
      final translated = load(language);
      expect(translated.keys.toSet(), english.keys.toSet());
      final untouched = [
        for (final key in english.keys)
          if (translated[key] == english[key]) key,
      ];
      expect(
        untouched,
        everyElement(
          isIn(const [
            'appTitle',
            'lengthCm',
            'lengthIn',
            'marginCm',
            'marginIn',
            'areaM2',
            'marginM2',
            'unitCm',
            'view3d',
            'viewPlan',
            'passage',
            'sizeOf',
            'widthByHeight',
            'planDate',
            'categoryTables',
            'latitude',
            'longitude',
            'colorOrange',
            'colorTurquoise',
            'hoursOnly',
            'minutesOnly',
            'hoursAndMinutes',
          ]),
        ),
      );
    });
  }
}
