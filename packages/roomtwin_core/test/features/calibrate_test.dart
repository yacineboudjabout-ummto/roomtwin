import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/rooms.dart';

/// Correcting a scanned room with a tape measure.
void main() {
  setUpAll(initEngineForTest);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<Room> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() => ProjectRepository(db).loadDesign(1)))!.room;

  Future<AppDatabase> open(
    WidgetTester tester, {
    Room? room,
    List<Item> items = const [],
  }) async {
    final scanned = room ?? rectangularRoom(openings: const []);
    final db = await pumpApp(
      tester,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final id = await repository.create(name: 'Scan', room: scanned);
        await repository.saveDesign(id, Design(room: scanned, items: items));
      },
    );
    await tapText(tester, 'Scan');
    return db;
  }

  testWidgets('one measured wall corrects the whole room', (tester) async {
    final db = await open(tester);
    expect(find.textContaining('Measure one wall with a tape'), findsOneWidget);
    await tapText(tester, 'Measure one wall');
    // The longest wall says the most about the scale.
    expect(find.text('Length of wall 1'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '410');
    await tapText(tester, 'Save');

    final room = await stored(tester, db);
    expect(room.typedWalls, {0});
    expect(measureRoom(room).walls[0].value, closeTo(4.1, 1e-9));
    expect(measureRoom(room).walls[1].value, closeTo(3.1 * 4.1 / 4.2, 1e-9));
    expect(room.ceilingHeight.source, MeasurementSource.calibrated);
    // Done, so it is not asked for again.
    expect(find.text('Measure one wall'), findsNothing);
  });

  testWidgets('one wall can be corrected on its own', (tester) async {
    final db = await open(tester);
    await tapText(tester, 'Measure one wall');
    await tapText(tester, 'Only this wall');
    await tester.enterText(find.byType(TextField), '410');
    await tapText(tester, 'Save');
    final room = await stored(tester, db);
    expect(measureRoom(room).walls[0].value, closeTo(4.1, 1e-9));
    expect(measureRoom(room).walls[1].value, closeTo(3.1, 1e-9));
    expect(room.scaleUncertainty, 0.03);
  });

  testWidgets('a length far from the scan has to be confirmed', (tester) async {
    final db = await open(tester);
    await tapText(tester, 'Measure one wall');
    await tester.enterText(find.byType(TextField), '360');
    await tapText(tester, 'Save');
    expect(find.textContaining('14% away from the scan'), findsOneWidget);
    expect((await stored(tester, db)).typedWalls, isEmpty);

    await tapText(tester, 'Save');
    expect(find.byType(TextField), findsNothing);
    expect(
      measureRoom(await stored(tester, db)).walls[0].value,
      closeTo(3.6, 1e-9),
    );
  });

  testWidgets('another far length asks again', (tester) async {
    final db = await open(tester);
    await tapText(tester, 'Measure one wall');
    await tester.enterText(find.byType(TextField), '360');
    await tapText(tester, 'Save');
    await tester.enterText(find.byType(TextField), '300');
    await tapText(tester, 'Save');
    expect(find.textContaining('29% away from the scan'), findsOneWidget);
    expect((await stored(tester, db)).typedWalls, isEmpty);
  });

  testWidgets('a drawn room is only changed wall by wall', (tester) async {
    await open(
      tester,
      room: drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5),
    );
    expect(find.text('Measure one wall'), findsNothing);
    await tapText(tester, 'List');
    await tapText(tester, '400 cm');
    expect(find.text('Whole room'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a tight fit names the wall to measure, and that settles it', (
    tester,
  ) async {
    const shelf = Item(
      customName: 'Shelf',
      size: ItemSize(width: 4.15, depth: 0.4, height: 1),
      x: 2.1,
      y: 0,
      z: 0.3,
      rotation: 0,
    );
    await open(tester, items: [shelf]);
    await tapText(tester, 'List');
    await tester.scrollUntilVisible(
      find.text('Shelf'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapText(tester, 'Shelf');
    expect(find.textContaining('Tight'), findsWidgets);
    expect(find.text('Measure wall 1 with a tape to be sure.'), findsOneWidget);
    await tapText(tester, 'Measure wall 1');
    await tapText(tester, 'Only this wall');
    await tester.enterText(find.byType(TextField), '420');
    await tapText(tester, 'Save');
    expect(find.textContaining('Fits with'), findsWidgets);
    expect(find.text('Measure wall 1'), findsNothing);
  });
}
