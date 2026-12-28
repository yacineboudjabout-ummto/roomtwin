import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/assistant/assistant.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_assistant.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<Preferences> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() => PreferencesRepository(db).watch().first))!;

  Future<AppDatabase> openLayouts(
    WidgetTester tester, {
    FakeAssistant? assistant,
    Preferences preferences = const Preferences(languageCode: 'en'),
  }) async {
    final room = rectangularRoom();
    final items = [
      messyItems.first.copyWith(customName: 'Bed of Lina'),
      messyItems[1].copyWith(customName: 'Desk of Lina'),
      ...messyItems.skip(2),
    ];
    final db = await pumpApp(
      tester,
      assistant: assistant,
      preferences: preferences,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final id = await repository.create(name: 'Messy', room: room);
        await repository.saveDesign(id, Design(room: room, items: items));
      },
    );
    await tapText(tester, 'Messy');
    await tester.ensureVisible(find.text('Suggest layouts'));
    await tester.tap(find.text('Suggest layouts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await pumpUntil(tester, find.text('Try others'));
    return db;
  }

  testWidgets('without agreement there is no trace of it in the layouts', (
    tester,
  ) async {
    // Any use of the assistant would throw.
    await openLayouts(tester);
    expect(find.text('Balanced'), findsOneWidget);
    expect(find.text('Better than now', skipOffstage: false), findsOneWidget);
    for (final text in ['Ask the AI', 'Say it in simple words']) {
      expect(find.text(text, skipOffstage: false), findsNothing);
    }
  });

  testWidgets('an address alone is not agreement', (tester) async {
    await openLayouts(
      tester,
      preferences: agreed().copyWith(agreedToAssistant: false),
    );
    expect(find.text('Ask the AI', skipOffstage: false), findsNothing);
  });

  testWidgets('it is turned on after reading, and off again', (tester) async {
    final assistant = FakeAssistant();
    final db = await pumpApp(tester, assistant: assistant);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Off. Everything in the app works without it.');
    expect(find.text('What leaves this phone'), findsOneWidget);
    expect(find.textContaining('30 days', skipOffstage: false), findsOne);

    // Nothing typed yet.
    await tapText(tester, 'Agree and turn on');
    expect(
      find.text('Enter an address that starts with https://'),
      findsOneWidget,
    );
    expect(find.text('Enter the access code'), findsOneWidget);
    final [address, code] = [
      for (final label in ['Server address', 'Access code'])
        find.widgetWithText(TextField, label),
    ];
    await tester.enterText(address, 'http://room.example');
    await tester.enterText(code, ' a-code-for-tests ');
    await tapText(tester, 'Agree and turn on');
    expect(assistant.checks, 0);

    await tester.enterText(address, 'https://room.example/');
    assistant.problem = AssistantProblem.wrongCode;
    await tapText(tester, 'Agree and turn on');
    expect(
      find.text('The server does not accept this access code.'),
      findsOneWidget,
    );
    expect((await stored(tester, db)).agreedToAssistant, isFalse);

    assistant.problem = null;
    await tapText(tester, 'Agree and turn on');
    expect(find.text('Turn off'), findsOneWidget);
    expect(assistant.access, access);
    expect(await stored(tester, db), agreed());
    // Agreeing sends nothing about any room.
    expect(assistant.sent, isEmpty);

    await tapText(tester, 'Turn off');
    expect((await stored(tester, db)).agreedToAssistant, isFalse);
    // What was typed is still there.
    expect(find.text('https://room.example'), findsOneWidget);
  });

  testWidgets('other settings do not touch the agreement', (tester) async {
    final db = await pumpApp(
      tester,
      assistant: FakeAssistant(),
      preferences: agreed(),
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Inches');
    final now = await stored(tester, db);
    expect(now.agreedToAssistant, isTrue);
    expect(now.assistantAccess, access);
  });

  testWidgets('leaving while the code is checked is not agreement', (
    tester,
  ) async {
    final assistant = FakeAssistant()..wait = Completer();
    final db = await pumpApp(
      tester,
      assistant: assistant,
      preferences: agreed().copyWith(agreedToAssistant: false),
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Off. Everything in the app works without it.');
    await tester.ensureVisible(find.text('Agree and turn on'));
    await tester.tap(find.text('Agree and turn on'));
    await tester.pump();
    await tester.ensureVisible(find.byType(BackButton));
    await goBack(tester);
    await tester.pumpAndSettle();
    assistant.wait!.complete();
    await tester.pumpAndSettle();
    expect(assistant.checks, 1);
    expect((await stored(tester, db)).agreedToAssistant, isFalse);
  });

  testWidgets('a wish changes the layouts, and says what came of it', (
    tester,
  ) async {
    final assistant = FakeAssistant()
      ..understood = const UnderstoodWish(
        wishes: EngineWishes(
          weights: EngineWeights(
            ergonomics: 1,
            movement: 4,
            light: 0.5,
            airflow: 1,
            appearance: 2,
          ),
          list: [
            EngineWish(kind: EngineWishKind.stay, item: 4),
            // Both cannot be true.
            EngineWish(kind: EngineWishKind.at, item: 1, spot: EngineSpot.wall),
            EngineWish(
              kind: EngineWishKind.at,
              item: 1,
              spot: EngineSpot.middle,
            ),
          ],
        ),
        notPossible: 'Painting is not possible here.',
      );
    await openLayouts(tester, assistant: assistant, preferences: agreed());

    // Nothing is sent by itself, and nothing for an empty wish.
    await tapText(tester, 'Ask the AI');
    expect(assistant.sent, isEmpty);

    await tester.enterText(find.byType(TextField), 'More space, paint it blue');
    // What is shown is what is sent.
    await tapText(tester, 'See what is sent');
    final shown = tester
        .widget<Text>(find.textContaining('"language": "en"'))
        .data!;
    Navigator.pop(tester.element(find.textContaining('"language": "en"')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Ask the AI'));
    await tester.tap(find.text('Ask the AI'));
    await tester.pump();
    await pumpUntil(tester, find.text('Try others'));
    expect(jsonEncode(assistant.sent.single), jsonEncode(jsonDecode(shown)));
    expect(shown, contains('paint it blue'));
    expect(shown, isNot(contains('Lina')));

    expect(find.text('Counts more: Movement, Appearance'), findsOneWidget);
    expect(find.text('Counts less: Light'), findsOneWidget);
    expect(find.text('Painting is not possible here.'), findsOneWidget);
    expect(find.text('Wardrobe stays where it is'), findsOneWidget);
    expect(
      find.textContaining('This layout does not manage it.'),
      findsOneWidget,
    );

    await tapText(tester, 'Forget this wish');
    await pumpUntil(tester, find.text('Try others'));
    expect(find.text('What the AI understood'), findsNothing);
    expect(find.text('Balanced'), findsOneWidget);
    expect(assistant.sent, hasLength(1));
  });

  testWidgets('when the AI cannot be reached, the layouts stay', (
    tester,
  ) async {
    final assistant = FakeAssistant()..problem = AssistantProblem.offline;
    await openLayouts(tester, assistant: assistant, preferences: agreed());
    await tester.enterText(find.byType(TextField), 'Cozy');
    await tapText(tester, 'Ask the AI');
    expect(find.textContaining('The server cannot be reached'), findsOne);
    expect(find.text('Balanced'), findsOneWidget);
    expect(find.text('Use this layout'), findsOneWidget);
    // Another try works.
    assistant.problem = null;
    await tapText(tester, 'Ask the AI');
    expect(find.textContaining('The server cannot be reached'), findsNothing);
    expect(find.text('Nothing here changes the layouts.'), findsOneWidget);
    expect(find.text('Balanced'), findsOneWidget);
  });

  testWidgets('friendly words come above the exact ones, never instead', (
    tester,
  ) async {
    final assistant = FakeAssistant();
    await openLayouts(tester, assistant: assistant, preferences: agreed());
    await tapText(tester, 'For working');
    await tapText(tester, 'Say it in simple words');
    expect(find.text('Your desk gets better light.'), findsOneWidget);
    expect(find.textContaining('Written by AI'), findsOneWidget);
    expect(find.text('Better than now', skipOffstage: false), findsOneWidget);
    final sent = assistant.sent.single;
    expect(sent.keys, ['language', 'better', 'worse']);
    expect(sent['better'], isNotEmpty);
    expect(jsonEncode(sent), isNot(contains('Lina')));

    // They were about that layout only.
    await tapText(tester, 'Room to move');
    expect(find.text('Your desk gets better light.'), findsNothing);
    expect(
      find.text('Say it in simple words', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('late words about another layout are not shown', (tester) async {
    final assistant = FakeAssistant()..wait = Completer();
    await openLayouts(tester, assistant: assistant, preferences: agreed());
    await tester.ensureVisible(find.text('Say it in simple words'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Say it in simple words'));
    await tester.pump();
    await tester.ensureVisible(find.text('Room to move'));
    await tester.tap(find.text('Room to move'));
    await tester.pump();
    assistant.wait!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Your desk gets better light.'), findsNothing);
  });
}
