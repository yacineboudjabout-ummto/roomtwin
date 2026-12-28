import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';

import '../support/app.dart';
import '../support/engine.dart';

void main() {
  setUpAll(initEngineForTest);

  const open = {
    'en': 'Open the sample room',
    'fr': 'Ouvrir la pièce exemple',
    'ar': 'افتح غرفة المثال',
  };
  const settings = {'en': 'Settings', 'fr': 'Réglages', 'ar': 'الإعدادات'};

  Future<void> check(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  const draw = {
    'en': 'Draw a room',
    'fr': 'Dessiner une pièce',
    'ar': 'ارسم غرفة',
  };
  const modes = {
    'en': ['3D', 'List', 'Plan'],
    'fr': ['3D', 'Liste', 'Plan'],
    'ar': ['ثلاثي الأبعاد', 'قائمة', 'مخطط'],
  };
  const wall = {'en': 'Wall 1', 'fr': 'Mur 1', 'ar': 'الجدار 1'};
  const typeLength = {
    'en': 'Type length',
    'fr': 'Saisir la longueur',
    'ar': 'اكتب الطول',
  };
  const addOpening = {
    'en': 'Add opening',
    'fr': 'Ajouter une ouverture',
    'ar': 'أضف فتحة',
  };

  const add = {
    'en': 'Add furniture',
    'fr': 'Ajouter un meuble',
    'ar': 'أضف أثاثًا',
  };
  const own = {
    'en': 'Your own size',
    'fr': 'Vos dimensions',
    'ar': 'مقاس خاص بك',
  };
  const desk = {'en': 'Desk', 'fr': 'Bureau', 'ar': 'مكتب'};
  const editSize = {'en': 'Edit size', 'fr': 'Modifier', 'ar': 'المقاس'};

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> closeSheet(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(TextField).first)).pop();
    await tester.pumpAndSettle();
  }

  for (final language in open.keys) {
    for (final theme in [ThemeChoice.light, ThemeChoice.dark]) {
      testWidgets('$language ${theme.name}: every screen is readable with '
          'text at twice the size', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpApp(
          tester,
          preferences: Preferences(languageCode: language, theme: theme),
          textScale: 2,
          size: const Size(320, 640),
        );
        await check(tester);

        await tester.tap(find.byTooltip(settings[language]!));
        await tester.pumpAndSettle();
        await check(tester);
        await goBack(tester);
        await tester.pumpAndSettle();

        await tapText(tester, draw[language]!);
        await check(tester);
        await goBack(tester);
        await tester.pumpAndSettle();

        await tapText(tester, open[language]!);
        await check(tester);
        for (final mode in modes[language]!) {
          await tapText(tester, mode);
          await check(tester);
        }

        final plan = tester.state<PlanViewState>(find.byType(PlanView));
        await tester.tapAt(
          tester.getTopLeft(find.byType(PlanView)) +
              plan.viewport.toScreen(const Corner(3.6, 0)),
        );
        await tester.pumpAndSettle();
        expect(find.text(wall[language]!), findsOneWidget);
        await check(tester);
        await tapText(tester, typeLength[language]!);
        await check(tester);
        await closeSheet(tester);
        await tapText(tester, addOpening[language]!);
        await check(tester);
        await closeSheet(tester);
        // Deselects the wall, so the dock offers furniture again.
        await tapText(tester, modes[language]![0]);
        await tapText(tester, modes[language]![2]);
        await tapText(tester, add[language]!);
        await check(tester);
        await tapText(tester, own[language]!);
        await check(tester);
        await closeSheet(tester);
        await tapText(tester, add[language]!);
        await tapText(tester, desk[language]!);
        await check(tester);
        final l10n = lookupAppLocalizations(Locale(language));
        await tapText(tester, l10n.move);
        await tester.ensureVisible(find.byTooltip(l10n.moveLeft));
        await tester.pumpAndSettle();
        await check(tester);
        await tapText(tester, l10n.moveDone);
        await tapText(tester, editSize[language]!);
        await check(tester);
        await closeSheet(tester);
        await tapText(tester, modes[language]![0]);
        await check(tester);
        await tapText(tester, modes[language]![1]);
        await check(tester);
        semantics.dispose();
      });
    }
  }
}
