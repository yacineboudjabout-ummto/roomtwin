import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/features/scan/scan_panel.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/scanning/room_scanner.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_scanner.dart';
import '../support/simulated_phone.dart';

/// Scanning with double text size, in every language and theme.
void main() {
  setUpAll(initEngineForTest);

  const size = Size(320, 640);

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

      Future<void> open(WidgetTester tester, FakeScanner scanner) async {
        await pumpApp(
          tester,
          scanner: scanner,
          textScale: 2,
          size: size,
          preferences: Preferences(languageCode: language, theme: theme),
        );
        await tester.ensureVisible(find.text(l10n.scanRoom));
        await tester.tap(find.text(l10n.scanRoom));
        await tester.pumpAndSettle();
      }

      testWidgets('a scan can be read and used ($language, ${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final scanner = FakeScanner();
        await open(tester, scanner);
        await check(tester);
        await tester.tap(find.text(l10n.startScan));
        await tester.pumpAndSettle();
        await check(tester);

        const corners = SimulatedPhone.bedroom;
        final button = find.byType(FilledButton);
        for (final corner in [...corners, corners.first]) {
          await scanner.session!.play(tester, scanner.phone.atCorner(corner));
          await check(tester);
          await tester.tap(button);
          await tester.pump();
        }
        await scanner.session!.play(
          tester,
          scanner.phone.aboveCorner(corners[1], 2.5),
        );
        await check(tester);
        // The point the phone aims at is never covered.
        expect(
          tester.getRect(find.byType(ScanPanel)).top,
          greaterThanOrEqualTo(
            tester.getRect(find.byKey(const Key('camera'))).bottom,
          ),
        );
        handle.dispose();
      });

      testWidgets('an automatic scan can be used ($language, ${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final scanner = FakeScanner(hasDepth: true);
        await pumpApp(
          tester,
          scanner: scanner,
          findRoom: (_) async => foundBedroom(guessed: {1}),
          textScale: 2,
          size: size,
          preferences: Preferences(languageCode: language, theme: theme),
        );
        await tester.ensureVisible(find.text(l10n.scanRoom));
        await tester.tap(find.text(l10n.scanRoom));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.startScan));
        await tester.pumpAndSettle();
        await check(tester);
        await tester.tap(find.text(l10n.tryAutomatic));
        await tester.pumpAndSettle();
        await check(tester);
        await scanner.session!.play(
          tester,
          scanner.phone.atCorner(SimulatedPhone.bedroom.first),
        );
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        // The button takes a moment to change its colour.
        await tester.pump(const Duration(milliseconds: 400));
        await check(tester);
        await tester.tap(find.text(l10n.useThisRoom));
        await tester.pumpAndSettle();
        await check(tester);
        await tapWall(tester, 1);
        expect(find.text(l10n.guessedWall), findsOneWidget);
        await check(tester);
        handle.dispose();
      });

      testWidgets('problems can be read ($language, ${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await open(tester, FakeScanner(support: ScannerSupport.unsupported));
        await check(tester);
        handle.dispose();
      });
    }
  }
}
