import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_renderer.dart';

/// Everything a finger can drag must also work with single taps.
void main() {
  setUpAll(initEngineForTest);

  const box = Item(
    customName: 'Box',
    size: ItemSize(width: 1, depth: 0.6, height: 0.7),
    x: 2,
    z: 1.5,
  );

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> press(
    WidgetTester tester,
    String tooltip, [
    int times = 1,
  ]) async {
    for (var i = 0; i < times; i++) {
      await tester.ensureVisible(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
    }
  }

  Future<Item> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() async {
        final repository = ProjectRepository(db);
        final id = (await repository.watchProjects().first).first.id;
        return (await repository.loadDesign(id))!.items.single;
      }))!;

  Future<AppDatabase> openRoom(
    WidgetTester tester, {
    Item item = box,
    LengthUnit unit = LengthUnit.centimetres,
    String language = 'en',
    FakeRenderer? renderer,
  }) async {
    final db = await pumpApp(
      tester,
      preferences: Preferences(languageCode: language, unit: unit),
      createRenderer: renderer == null ? null : () async => renderer,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final room = drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5);
        final id = await repository.create(name: 'Office', room: room);
        await repository.saveDesign(id, Design(room: room, items: [item]));
      },
    );
    await tapText(tester, 'Office');
    return db;
  }

  Future<void> selectOnPlan(WidgetTester tester) async {
    final plan = find.byType(PlanView);
    await tester.tapAt(
      tester.getTopLeft(plan) +
          tester
              .state<PlanViewState>(plan)
              .viewport
              .toScreen(const Corner(2, 1.5)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('taps move furniture on the plan, step by step', (tester) async {
    final db = await openRoom(tester);
    await selectOnPlan(tester);
    await tapText(tester, 'Move');
    expect(find.textContaining('Each press moves it 5 cm'), findsOneWidget);
    await press(tester, 'Move right', 2);
    var item = await stored(tester, db);
    expect(item.x, closeTo(2.1, 1e-9));
    expect(item.z, closeTo(1.5, 1e-9));
    await press(tester, 'Move up on the plan');
    await press(tester, 'Move left');
    item = await stored(tester, db);
    expect(item.x, closeTo(2.05, 1e-9));
    expect(item.z, closeTo(1.45, 1e-9));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).x, closeTo(2.1, 1e-9));
  });

  testWidgets('it clicks onto a wall, and comes off again', (tester) async {
    final db = await openRoom(
      tester,
      // 7 cm from the left wall, so one step ends 2 cm short of it.
      item: box.copyWith(x: 0.57),
    );
    await tapText(tester, 'List');
    await tester.drag(find.text('Wall 2'), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tapText(tester, 'Box');
    await tapText(tester, 'Move');
    await press(tester, 'Move left');
    expect((await stored(tester, db)).x, closeTo(0.5, 1e-9));
    await press(tester, 'Move right');
    expect((await stored(tester, db)).x, closeTo(0.55, 1e-9));
  });

  testWidgets('inches move it by two inches', (tester) async {
    final db = await openRoom(tester, unit: LengthUnit.inches);
    await selectOnPlan(tester);
    await tapText(tester, 'Move');
    expect(find.textContaining('moves it 2 in'), findsOneWidget);
    await press(tester, 'Move right');
    expect((await stored(tester, db)).x, closeTo(2 + 0.0508, 0.005));
  });

  testWidgets('left stays left in Arabic', (tester) async {
    final db = await openRoom(tester, language: 'ar');
    await selectOnPlan(tester);
    await tapText(tester, 'تحريك');
    final left = find.byTooltip('حرك يسارًا');
    final right = find.byTooltip('حرك يمينًا');
    expect(tester.getCenter(left).dx, lessThan(tester.getCenter(right).dx));
    await press(tester, 'حرك يسارًا');
    expect((await stored(tester, db)).x, closeTo(1.95, 1e-9));
  });

  testWidgets('locked furniture offers no moving', (tester) async {
    await openRoom(tester, item: box.copyWith(locked: true));
    await selectOnPlan(tester);
    expect(find.text('Unlock'), findsOneWidget);
    expect(find.text('Move'), findsNothing);
  });

  testWidgets('in 3D it moves the way the viewer sees it', (tester) async {
    final renderer = FakeRenderer();
    final db = await openRoom(tester, renderer: renderer);
    await selectOnPlan(tester);
    await tapText(tester, '3D');
    await tapText(tester, 'Move');
    // Half a turn around the room: left and right trade places.
    await press(tester, 'Turn the view left', 6);
    await press(tester, 'Move right');
    expect((await stored(tester, db)).x, closeTo(1.95, 1e-9));
    await press(tester, 'Move away from you');
    expect((await stored(tester, db)).z, closeTo(1.55, 1e-9));
  });

  testWidgets('the 3D view turns and comes closer without dragging', (
    tester,
  ) async {
    final renderer = FakeRenderer();
    await openRoom(tester, renderer: renderer);
    await tapText(tester, '3D');
    double distance() => renderer.eyes.last.distanceTo(
      renderer.eyes.last.clone()..setValues(2, 1.25, 1.5),
    );
    final start = renderer.eyes.last.clone();
    final far = distance();
    await press(tester, 'Turn the view right');
    expect(renderer.eyes.last.distanceTo(start), greaterThan(0.5));
    expect(distance(), closeTo(far, 1e-6));
    await press(tester, 'Turn the view left');
    expect(renderer.eyes.last.distanceTo(start), lessThan(1e-6));
    await press(tester, 'Come closer');
    expect(distance(), lessThan(far * 0.9));
    await press(tester, 'Go further away');
    expect(distance(), closeTo(far, 1e-6));
  });
}
