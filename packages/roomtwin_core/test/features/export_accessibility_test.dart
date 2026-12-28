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

  for (final locale in AppLocalizations.supportedLocales) {
    for (final theme in [ThemeChoice.light, ThemeChoice.dark]) {
      final language = locale.languageCode;
      final l10n = lookupAppLocalizations(locale);

      testWidgets(
        'exporting is usable by everyone ($language, ${theme.name})',
        (tester) async {
          final handle = tester.ensureSemantics();
          final room = rectangularRoom();
          await pumpApp(
            tester,
            textScale: 2,
            size: const Size(320, 640),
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
          await tester.tap(find.byTooltip(l10n.more));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.export));
          await tester.pumpAndSettle();

          Future<void> check() async {
            expect(tester.takeException(), isNull);
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          }

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await check();
          for (final kind in [l10n.exportPicture, l10n.exportModel]) {
            await tester.ensureVisible(find.text(kind));
            await tester.pumpAndSettle();
            await tester.tap(find.text(kind));
            await tester.pumpAndSettle();
            await check();
          }
          for (final button in [l10n.saveToPhone, l10n.share]) {
            await tester.ensureVisible(find.text(button));
            await tester.pumpAndSettle();
            await check();
            final box = find.ancestor(
              of: find.text(button),
              matching: find.bySubtype<ButtonStyleButton>(),
            );
            expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
          }
          handle.dispose();
        },
      );
    }
  }
}
