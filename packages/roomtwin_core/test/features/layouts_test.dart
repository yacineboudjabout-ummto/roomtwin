import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/features/layouts/score_scale.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';

import '../support/app.dart';
import '../support/engine.dart';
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

  Future<AppDatabase> open(WidgetTester tester, List<Item> items) async {
    final room = rectangularRoom();
    final db = await pumpApp(
      tester,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final id = await repository.create(name: 'Messy', room: room);
        await repository.saveDesign(id, Design(room: room, items: items));
      },
    );
    await tapText(tester, 'Messy');
    return db;
  }

  Future<void> suggest(WidgetTester tester, Finder until) async {
    await tester.ensureVisible(find.text('Suggest layouts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suggest layouts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await pumpUntil(tester, until);
  }

  Future<Design> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() => ProjectRepository(db).loadDesign(1)))!;

  testWidgets('three layouts are suggested, explained, used and undone', (
    tester,
  ) async {
    final db = await open(tester, messyItems);
    await suggest(tester, find.text('Try others'));

    for (final name in ['Now', 'Balanced', 'For working', 'Room to move']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Better than now', skipOffstage: false), findsOneWidget);
    expect(find.textContaining('Solves', skipOffstage: false), findsOneWidget);
    expect(find.byType(ScoreScale, skipOffstage: false), findsWidgets);

    final solves = tester.widget<Text>(
      find.textContaining('Solves', skipOffstage: false),
    );
    final problems = int.parse(
      RegExp('[0-9]+').firstMatch(solves.data!)!.group(0)!,
    );
    expect(problems, greaterThan(4));

    // What is wrong now is said too, and there is nothing to use.
    await tapText(tester, 'Now');
    expect(find.text('Desk: blocks a door', skipOffstage: false), findsOne);
    // As many as the suggestion claims to solve.
    expect(find.byIcon(Icons.error_outline), findsNWidgets(problems));
    expect(find.text('Use this layout'), findsNothing);

    await tapText(tester, 'For working');
    await tapText(tester, 'Use this layout');
    // Nothing covers the way to the 3D view.
    expect(find.text('3D').hitTestable(), findsOneWidget);
    expect(
      tester.takeAnnouncements().single.message,
      'The furniture was moved.',
    );
    final used = await stored(tester, db);
    expect(used.items, isNot(messyItems));
    for (final (index, item) in used.items.indexed) {
      expect(item.catalogId, messyItems[index].catalogId);
      expect(isInConflict(checkFit(used, index)), isFalse);
      expect(checkFit(used, index).blocksDoor, isNull);
    }

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).items, messyItems);
  });

  testWidgets('a layout can be kept, renamed, used later and deleted', (
    tester,
  ) async {
    final db = await open(tester, messyItems);
    await suggest(tester, find.text('Try others'));
    await tapText(tester, 'Keep for later');
    await tester.enterText(find.byType(TextField), 'Winter');
    await tapText(tester, 'Save');
    await pumpUntil(tester, find.text('Winter'));
    // Keeping changes nothing in the room.
    expect((await stored(tester, db)).items, messyItems);

    await tapText(tester, 'Winter');
    await tapText(tester, 'Rename');
    await tester.enterText(find.byType(TextField), 'Summer');
    await tapText(tester, 'Save');
    await pumpUntil(tester, find.text('Summer'));
    expect(find.text('Winter'), findsNothing);

    await tapText(tester, 'Summer');
    await tapText(tester, 'Use this layout');
    expect((await stored(tester, db)).items, isNot(messyItems));

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Layouts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await pumpUntil(tester, find.text('Summer'));
    await pumpUntil(tester, find.text('Try others'));
    await tapText(tester, 'Summer');
    expect(
      find.text('Everything stands as it does now.', skipOffstage: false),
      findsOneWidget,
    );
    await tapText(tester, 'Delete layout');
    await tapText(tester, 'Delete layout');
    for (var i = 0; i < 5; i++) {
      await pumpUntil(tester, find.text('Now'));
    }
    expect(find.text('Summer'), findsNothing);
  });

  testWidgets('says which item is the cause when nothing works', (
    tester,
  ) async {
    const giant = Item(
      catalogId: 'wardrobe',
      size: ItemSize(width: 2, depth: 0.6, height: 2.6),
      x: 2,
      z: 1.5,
    );
    await open(tester, const [giant]);
    await suggest(tester, find.text('No layout was found'));
    expect(find.textContaining('taller than the room: '), findsWidgets);
    expect(find.text('Use this layout'), findsNothing);
  });

  testWidgets('locked furniture is not moved', (tester) async {
    await open(tester, [
      for (final item in messyItems.take(1)) item.copyWith(locked: true),
    ]);
    await suggest(tester, find.text('No layout was found'));
    expect(find.textContaining('nothing to move'), findsOneWidget);
  });

  testWidgets('a search can be stopped and started again', (tester) async {
    await open(tester, messyItems);
    await suggest(tester, find.text('Stop'));
    await tester.tap(find.text('Stop'));
    await pumpUntil(tester, find.text('The search was stopped.'));
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await pumpUntil(tester, find.text('Try others'));
    expect(find.text('Balanced'), findsOneWidget);
  });

  testWidgets('leaving stops the search', (tester) async {
    await open(tester, messyItems);
    await suggest(tester, find.text('Stop'));
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('Suggest layouts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
