import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  for (final language in ['en', 'ar']) {
    testWidgets('a phone on its side still shows a useful plan ($language)', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(Locale(language));
      final room = rectangularRoom();
      await pumpApp(
        tester,
        size: const Size(740, 360),
        preferences: Preferences(languageCode: language),
        fill: (db) async {
          final repository = ProjectRepository(db);
          final id = await repository.create(name: 'Office', room: room);
          await repository.saveDesign(
            id,
            Design(room: room, items: messyItems),
          );
        },
      );
      await tester.ensureVisible(find.text('Office'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Office'));
      await tester.pumpAndSettle();
      final view = tester.state<PlanViewState>(find.byType(PlanView)).viewport;
      // The room covers more than a third of the height of the phone.
      expect(view.scale * 3.1, greaterThan(120));

      // Every button of the 3D view can be reached.
      await tester.ensureVisible(find.text(l10n.view3d));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.view3d));
      await tester.pumpAndSettle();
      for (final label in [
        l10n.viewLeft,
        l10n.viewRight,
        l10n.viewCloser,
        l10n.viewFurther,
      ]) {
        expect(find.byTooltip(label).hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
