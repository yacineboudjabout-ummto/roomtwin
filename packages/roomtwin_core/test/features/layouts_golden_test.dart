@Tags(['golden'])
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_ar.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_en.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_fr.dart';
import 'package:roomtwin_core/src/model/design.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fonts.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(() async {
    await initEngineForTest();
    await loadAppFont();
  });

  for (final (AppLocalizations l10n, theme, layout) in [
    (AppLocalizationsEn(), ThemeChoice.light, 1),
    (AppLocalizationsFr(), ThemeChoice.dark, 2),
    (AppLocalizationsAr(), ThemeChoice.light, 0),
  ]) {
    final language = l10n.localeName;
    testWidgets('suggestions ($language, ${theme.name})', (tester) async {
      final room = rectangularRoom().copyWith(
        heading: math.pi,
        place: (latitude: 36.75, longitude: 3.06, cityId: 'algiers'),
      );
      await pumpApp(
        tester,
        // Tall, to show the whole page.
        size: const Size(360, 1240),
        preferences: Preferences(languageCode: language, theme: theme),
        fill: (db) async {
          final repository = ProjectRepository(db);
          final id = await repository.create(name: 'Room', room: room);
          await repository.saveDesign(
            id,
            Design(room: room, items: messyItems),
          );
        },
      );
      await tester.tap(find.text('Room'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.suggestLayouts));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await pumpUntil(tester, find.text(l10n.tryOthers));
      final name = [l10n.layoutNow, l10n.focusBalanced, l10n.focusWork][layout];
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/layouts_$language.png'),
      );
    });
  }
}
