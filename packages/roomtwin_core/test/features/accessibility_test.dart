import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';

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

        await tester.ensureVisible(find.text(open[language]!));
        await tester.tap(find.text(open[language]!));
        await tester.pumpAndSettle();
        await check(tester);
        semantics.dispose();
      });
    }
  }
}
