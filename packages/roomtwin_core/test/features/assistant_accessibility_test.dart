@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/assistant/assistant.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/model/design.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_assistant.dart';
import '../support/fonts.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

/// The assistant's screens with large text, in every language and theme, and
/// pictures of them in normal size.
void main() {
  setUpAll(() async {
    await initEngineForTest();
    await loadAppFont();
  });

  Future<void> check(WidgetTester tester, {bool isScrolled = false}) async {
    expect(tester.takeException(), isNull);
    if (!isScrolled) {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  final note = {
    'en': 'Painting is not possible here.',
    'fr': 'Peindre n’est pas possible ici.',
    'ar': 'الطلاء غير ممكن هنا.',
  };
  final words = {
    'en':
        'You can walk around more easily, and the desk gets light from the '
        'side.',
    'fr':
        'Vous circulez plus facilement, et le bureau reçoit la lumière de '
        'côté.',
    'ar': 'صار التنقل أسهل، ويصل الضوء إلى المكتب من الجانب.',
  };
  FakeAssistant assistant(String language) => FakeAssistant()
    ..words = words[language]!
    ..understood = UnderstoodWish(
      wishes: const EngineWishes(
        weights: EngineWeights(
          ergonomics: 1,
          movement: 4,
          light: 0.5,
          airflow: 1,
          appearance: 2,
        ),
        list: [
          EngineWish(kind: EngineWishKind.at, item: 1, spot: EngineSpot.corner),
          EngineWish(kind: EngineWishKind.near, item: 0, partner: 4),
          EngineWish(kind: EngineWishKind.at, item: 0, spot: EngineSpot.middle),
        ],
      ),
      notPossible: note[language],
    );

  Future<void> openLayouts(
    WidgetTester tester,
    AppLocalizations l10n,
    ThemeChoice theme, {
    required Size size,
    double textScale = 1,
  }) async {
    final room = rectangularRoom();
    await pumpApp(
      tester,
      size: size,
      textScale: textScale,
      assistant: assistant(l10n.localeName),
      preferences: agreed(language: l10n.localeName, theme: theme),
      fill: (db) async {
        final repository = ProjectRepository(db);
        final id = await repository.create(name: 'Room', room: room);
        await repository.saveDesign(id, Design(room: room, items: messyItems));
      },
    );
    await tapText(tester, 'Room');
    await tester.ensureVisible(find.text(l10n.suggestLayouts));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.suggestLayouts));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await pumpUntil(tester, find.text(l10n.tryOthers));
  }

  Future<void> ask(WidgetTester tester, AppLocalizations l10n) async {
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), l10n.wishExample);
    await tester.ensureVisible(find.text(l10n.wishAsk));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.wishAsk));
    await tester.pump();
    await pumpUntil(tester, find.text(l10n.tryOthers));
  }

  for (final locale in AppLocalizations.supportedLocales) {
    final language = locale.languageCode;
    final l10n = lookupAppLocalizations(locale);
    for (final theme in [ThemeChoice.light, ThemeChoice.dark]) {
      testWidgets('it can be read and turned on ($language, ${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpApp(
          tester,
          textScale: 2,
          size: const Size(320, 640),
          assistant: assistant(language)..problem = AssistantProblem.notSetUp,
          preferences: Preferences(languageCode: language, theme: theme),
        );
        await tester.tap(find.byTooltip(l10n.settings));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(l10n.assistantIsOff), 200);
        await tapText(tester, l10n.assistantIsOff);
        await check(tester);
        for (final part in [l10n.notSentTitle, l10n.whoGetsItTitle]) {
          await tester.ensureVisible(find.text(part));
          await tester.pumpAndSettle();
          await check(tester, isScrolled: true);
        }
        await tapText(tester, l10n.agreeAndTurnOn);
        await check(tester, isScrolled: true);
        await tester.enterText(
          find.byType(TextField).first,
          'https://room.example',
        );
        await tester.enterText(find.byType(TextField).last, 'code');
        await tapText(tester, l10n.agreeAndTurnOn);
        await tester.ensureVisible(find.text(l10n.assistantNotSetUp));
        await tester.pumpAndSettle();
        await check(tester, isScrolled: true);
        handle.dispose();
      });

      testWidgets('a wish can be made ($language, ${theme.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openLayouts(
          tester,
          l10n,
          theme,
          size: const Size(320, 640),
          textScale: 2,
        );
        await ask(tester, l10n);
        for (final part in [
          l10n.wishAsk,
          l10n.understood,
          note[language]!,
          l10n.wishForget,
        ]) {
          await tester.ensureVisible(find.text(part));
          await tester.pumpAndSettle();
          await check(tester, isScrolled: true);
        }
        await tapText(tester, l10n.sayItSimply);
        await tester.ensureVisible(find.text(l10n.writtenByAi));
        await tester.pumpAndSettle();
        await check(tester, isScrolled: true);
        await tapText(tester, l10n.seeWhatIsSent);
        await check(tester);
        handle.dispose();
      });
    }

    final theme = language == 'fr' ? ThemeChoice.dark : ThemeChoice.light;
    testWidgets('pictures ($language)', (tester) async {
      await openLayouts(tester, l10n, theme, size: const Size(360, 1500));
      await ask(tester, l10n);
      await tapText(tester, l10n.sayItSimply);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/wish_$language.png'),
      );
    });

    testWidgets('picture of the agreement ($language)', (tester) async {
      await pumpApp(
        tester,
        size: const Size(360, 1240),
        assistant: assistant(language),
        preferences: Preferences(languageCode: language, theme: theme),
      );
      await tester.tap(find.byTooltip(l10n.settings));
      await tester.pumpAndSettle();
      await tapText(tester, l10n.assistantIsOff);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/assistant_$language.png'),
      );
    });
  }
}
