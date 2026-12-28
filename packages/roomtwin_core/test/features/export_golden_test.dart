@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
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

  for (final (language, theme) in [
    ('en', ThemeChoice.light),
    ('ar', ThemeChoice.dark),
  ]) {
    testWidgets('export screen, $language', (tester) async {
      final l10n = lookupAppLocalizations(Locale(language));
      final room = rectangularRoom();
      await pumpApp(
        tester,
        preferences: Preferences(languageCode: language, theme: theme),
        fill: (db) async {
          final repository = ProjectRepository(db);
          final id = await repository.create(name: 'Office', room: room);
          await repository.saveDesign(
            id,
            Design(room: room, items: messyItems),
          );
        },
      );
      await tester.tap(find.text('Office'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.more));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.export));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/export_$language.png'),
      );
    });
  }
}
