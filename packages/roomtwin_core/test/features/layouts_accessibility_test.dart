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

  /// Half a button under the title bar is not a small button, so sizes are only
  /// checked where nothing is cut off.
  Future<void> check(WidgetTester tester, {bool isScrolled = false}) async {
    expect(tester.takeException(), isNull);
    if (!isScrolled) {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final theme in [ThemeChoice.light, ThemeChoice.dark]) {
      final language = locale.languageCode;
      final l10n = lookupAppLocalizations(locale);

      Future<void> tapText(WidgetTester tester, String text) async {
        await tester.ensureVisible(find.text(text).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(text).last);
        await tester.pumpAndSettle();
      }

      testWidgets('layouts can be compared ($language, ${theme.name})', (
        tester,
      ) async {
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
        await tapText(tester, 'Room');
        await tester.ensureVisible(find.text(l10n.suggestLayouts));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.suggestLayouts));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await pumpUntil(tester, find.text(l10n.stopSearch));
        await check(tester);
        await pumpUntil(tester, find.text(l10n.tryOthers));
        await check(tester);
        for (final part in [
          l10n.useLayout,
          l10n.better,
          l10n.scoreErgonomics,
          l10n.scoreLegend,
        ]) {
          await tester.ensureVisible(find.text(part));
          await tester.pumpAndSettle();
          await check(tester, isScrolled: true);
        }
        for (final button in [l10n.useLayout, l10n.keepLayout]) {
          final box = find.ancestor(
            of: find.text(button),
            matching: find.bySubtype<ButtonStyleButton>(),
          );
          expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
        }
        // The numbers are read out with what they are compared to.
        expect(
          find.bySemanticsLabel(RegExp('${l10n.scoreMovement}.*100.*[0-9]')),
          findsOneWidget,
        );
        await tapText(tester, l10n.layoutNow);
        await tester.ensureVisible(find.text(l10n.problems));
        await tester.pumpAndSettle();
        await check(tester, isScrolled: true);
        await tapText(tester, l10n.keepLayout);
        await check(tester);
        await tapText(tester, l10n.save);
        await pumpUntil(tester, find.text(l10n.ownLayout));
        await tapText(tester, l10n.ownLayout);
        await check(tester, isScrolled: true);
        await tapText(tester, l10n.deleteLayout);
        await check(tester);
        handle.dispose();
      });
    }
  }
}
