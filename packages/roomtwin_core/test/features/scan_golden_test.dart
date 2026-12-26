@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_ar.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_en.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_scanner.dart';
import '../support/fonts.dart';
import '../support/simulated_phone.dart';

void main() {
  setUpAll(() async {
    await initEngineForTest();
    await loadAppFont();
  });

  Future<void> matches(WidgetTester tester, String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  Future<FakeScanner> open(
    WidgetTester tester,
    AppLocalizations l10n,
    ThemeChoice theme,
  ) async {
    final scanner = FakeScanner();
    await pumpApp(
      tester,
      scanner: scanner,
      preferences: Preferences(languageCode: l10n.localeName, theme: theme),
    );
    await tester.tap(find.text(l10n.scanRoom));
    await tester.pumpAndSettle();
    return scanner;
  }

  Future<void> mark(
    WidgetTester tester,
    FakeScanner scanner,
    AppLocalizations l10n,
    int count,
  ) async {
    await tester.tap(find.text(l10n.startScan));
    await tester.pumpAndSettle();
    const corners = SimulatedPhone.bedroom;
    for (var i = 0; i < count; i++) {
      final target = corners[i % corners.length];
      await scanner.session!.play(tester, scanner.phone.atCorner(target));
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
    }
  }

  testWidgets('marking a corner, light', (tester) async {
    final l10n = AppLocalizationsEn();
    final scanner = await open(tester, l10n, ThemeChoice.light);
    await matches(tester, 'scan_intro_light');
    await mark(tester, scanner, l10n, 2);
    await scanner.session!.play(
      tester,
      scanner.phone.atCorner(SimulatedPhone.bedroom[2]),
    );
    await matches(tester, 'scan_corner_light');
  });

  testWidgets('marking the ceiling, dark and in Arabic', (tester) async {
    final l10n = AppLocalizationsAr();
    final scanner = await open(tester, l10n, ThemeChoice.dark);
    await matches(tester, 'scan_intro_dark_ar');
    await mark(tester, scanner, l10n, 5);
    await scanner.session!.play(
      tester,
      scanner.phone.aboveCorner(SimulatedPhone.bedroom[1], 2.5),
    );
    await matches(tester, 'scan_ceiling_dark_ar');
  });
}
