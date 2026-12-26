import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/rooms.dart';

/// The light controls with double text size, in every language and theme.
void main() {
  setUpAll(initEngineForTest);

  Future<void> check(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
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

      Future<void> close(WidgetTester tester, Finder inside) async {
        Navigator.of(tester.element(inside)).pop();
        await tester.pumpAndSettle();
      }

      testWidgets('light can be set and read ($language, ${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final room = rectangularRoom().copyWith(
          heading: math.pi,
          place: (latitude: 36.75, longitude: 3.06, cityId: 'algiers'),
        );
        const items = [
          Item(
            catalogId: 'led-strip',
            size: ItemSize(width: 1, depth: 0.01, height: 0.01),
            x: 2.1,
            z: 2.9,
          ),
          Item(
            catalogId: 'monitor-27',
            size: ItemSize(width: 0.6, depth: 0.2, height: 0.48),
            x: 2,
            y: 0.74,
            z: 1.2,
            rotation: math.pi,
          ),
        ];
        await pumpApp(
          tester,
          textScale: 2,
          size: const Size(320, 640),
          preferences: Preferences(languageCode: language, theme: theme),
          fill: (db) async {
            final repository = ProjectRepository(db);
            final id = await repository.create(name: 'Sunny', room: room);
            await repository.saveDesign(id, Design(room: room, items: items));
          },
        );
        await tapText(tester, 'Sunny');
        await tapText(tester, l10n.view3d);
        await check(tester);
        await tapText(tester, l10n.evening);
        await check(tester);

        await tapText(tester, l10n.planTopFaces(l10n.south));
        await check(tester);
        await close(tester, find.text(l10n.whichWay));
        final city = {'en': 'Algiers', 'fr': 'Alger', 'ar': 'الجزائر'};
        await tapText(tester, city[language]!);
        await check(tester);
        await tapText(tester, l10n.typeCoordinates);
        await check(tester);
        await close(tester, find.text(l10n.whereIsRoom));

        await tapText(tester, l10n.viewList);
        await tester.scrollUntilVisible(
          find.text(l10n.itemLedStrip),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tapText(tester, l10n.itemLedStrip);
        await tapText(tester, l10n.changeLight);
        await check(tester);
        handle.dispose();
      });
    }
  }
}
