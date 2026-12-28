import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/engine/scan_engine.dart';
import 'package:roomtwin_core/src/features/scan/scan_controller.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_scanner.dart';
import '../support/simulated_phone.dart';

/// Scanning with depth: the user only walks around.
void main() {
  setUpAll(initEngineForTest);

  const nothing = EngineFailure(
    problem: EngineProblem.notEnoughSeen,
    detail: 'said by the test',
  );

  Future<(AppDatabase, FakeScanner)> open(
    WidgetTester tester,
    FindRoom findRoom, {
    Directory? recordings,
  }) async {
    final scanner = FakeScanner(hasDepth: true, recordings: recordings);
    final db = await pumpApp(tester, scanner: scanner, findRoom: findRoom);
    await tester.tap(find.text('Scan a room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    // Marking corners comes first, because it works better.
    expect(find.text('Mark corner'), findsOneWidget);
    expect(scanner.session!.depthGoesTo, isNull);
    await tester.tap(find.text('Try automatic scan'));
    await tester.pumpAndSettle();
    return (db, scanner);
  }

  /// Looks at a corner, then gives the search time to run.
  Future<void> walk(WidgetTester tester, FakeScanner scanner) async {
    await scanner.session!.play(
      tester,
      scanner.phone.atCorner(SimulatedPhone.bedroom.first),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  Future<Room> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() => ProjectRepository(db).loadDesign(1)))!.room;

  testWidgets('walking around finds the room and saves it', (tester) async {
    final (db, scanner) = await open(tester, (_) async => foundBedroom());
    expect(scanner.session!.depthGoesTo, isNotNull);
    expect(find.text('Mark corner'), findsNothing);
    await walk(tester, scanner);
    expect(
      find.text('The whole room is found. You can finish.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Use this room'));
    await tester.pumpAndSettle();
    expect(find.text('Floor area'), findsOneWidget);
    final room = await stored(tester, db);
    expect(room.scanTier, ScanTier.depth);
    expect(room.guessedWalls, isEmpty);
    expect(measureRoom(room).walls[0].value, closeTo(4.2, 1e-9));
    expect(scanner.session!.stopped, isTrue);
  });

  testWidgets('nothing can be used before a room is found', (tester) async {
    final (_, scanner) = await open(tester, (_) async => throw nothing);
    await walk(tester, scanner);
    expect(
      find.text(
        'Walk slowly and show the phone every wall, up to the ceiling.',
      ),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('trouble with the camera comes before advice', (tester) async {
    final (_, scanner) = await open(tester, (_) async => foundBedroom());
    scanner.phone.tracking = ScanTracking.tooDark;
    await walk(tester, scanner);
    expect(find.text('Too dark. Turn on a light.'), findsOneWidget);
  });

  testWidgets('only one search runs at a time', (tester) async {
    var running = 0;
    var most = 0;
    final gate = Completer<void>();
    final (_, scanner) = await open(tester, (_) async {
      most = ++running > most ? running : most;
      await gate.future;
      running--;
      return foundBedroom();
    });
    for (var i = 0; i < 4; i++) {
      await walk(tester, scanner);
    }
    expect(most, 1);
    gate.complete();
    await walk(tester, scanner);
  });

  testWidgets('a result that comes after leaving is dropped', (tester) async {
    final gate = Completer<FoundRoom>();
    final (_, scanner) = await open(tester, (_) => gate.future);
    await walk(tester, scanner);
    await goBack(tester);
    await tester.pumpAndSettle();
    gate.complete(foundBedroom());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Rooms'), findsOneWidget);
  });

  testWidgets('a ceiling that was not seen is asked for', (tester) async {
    final (db, scanner) = await open(
      tester,
      (_) async => foundBedroom(ceiling: null),
    );
    await walk(tester, scanner);
    await tester.tap(find.text('Use this room'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '261');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).ceilingHeight.value, 2.61);
  });

  testWidgets('marking corners is always possible', (tester) async {
    final (db, scanner) = await open(tester, (_) async => throw nothing);
    await walk(tester, scanner);
    await tester.tap(find.text('Mark corners instead'));
    await tester.pumpAndSettle();
    expect(scanner.session!.depthGoesTo, isNull);
    const corners = SimulatedPhone.bedroom;
    for (final corner in [...corners, corners.first]) {
      await scanner.session!.play(tester, scanner.phone.atCorner(corner));
      await tester.tap(find.byType(FilledButton));
      await scanner.session!.play(tester, scanner.phone.atCorner(corner));
    }
    await tester.tap(find.text('Type the height'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '250');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).scanTier, ScanTier.cornerTapping);
  });

  testWidgets('after the first mark there is no way to automatic', (
    tester,
  ) async {
    final (_, scanner) = await open(tester, (_) async => throw nothing);
    await tester.tap(find.text('Mark corners instead'));
    await tester.pumpAndSettle();
    expect(find.text('Try automatic scan'), findsOneWidget);
    final corner = scanner.phone.atCorner(SimulatedPhone.bedroom.first);
    await scanner.session!.play(tester, corner);
    await tester.tap(find.text('Mark corner'));
    await scanner.session!.play(tester, corner);
    expect(find.text('Try automatic scan'), findsNothing);
  });

  testWidgets('guessed walls are shown, and can be confirmed', (tester) async {
    final (db, scanner) = await open(
      tester,
      (_) async => foundBedroom(guessed: {1}),
    );
    await walk(tester, scanner);
    expect(find.textContaining('Dashed walls are guesses'), findsOneWidget);
    await tester.tap(find.text('Use this room'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).guessedWalls, {1});
    expect(
      find.text('Dashed walls are guesses. Tap one to check it.'),
      findsOneWidget,
    );

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    expect(find.text('Wall 2 (guess)'), findsOneWidget);
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await tapWall(tester, 1);
    expect(find.textContaining('Where it stands is a guess'), findsOneWidget);
    await tester.tap(find.text('It is right'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).guessedWalls, isEmpty);
  });

  testWidgets('the wall to measure is one that ends at a guess', (
    tester,
  ) async {
    final (db, scanner) = await open(
      tester,
      (_) async => foundBedroom(guessed: {0}),
    );
    await walk(tester, scanner);
    await tester.tap(find.text('Use this room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Measure one wall'));
    await tester.pumpAndSettle();
    // Walls 2 and 4 end at the guess, so their scanned length says nothing
    // about the scale. Wall 3 is as long as wall 1 and was seen.
    expect(find.text('Length of wall 3'), findsOneWidget);
    expect((await stored(tester, db)).guessedWalls, {0});
  });

  testWidgets('says so when no depth arrives', (tester) async {
    const text =
        'No distances are arriving yet. Keep moving, or mark corners instead.';
    final (_, scanner) = await open(tester, (_) async => throw nothing);
    await walk(tester, scanner);
    expect(find.text(text), findsNothing);
    await tester.pump(const Duration(seconds: 20));
    await scanner.session!.play(
      tester,
      scanner.phone.atCorner(SimulatedPhone.bedroom.first),
    );
    expect(find.text(text), findsOneWidget);
    // Trouble with the camera explains it better.
    scanner.phone.tracking = ScanTracking.tooDark;
    await scanner.session!.play(
      tester,
      scanner.phone.atCorner(SimulatedPhone.bedroom.first),
    );
    expect(find.text('Too dark. Turn on a light.'), findsOneWidget);
  });

  testWidgets('a phone held too low is told to look higher', (tester) async {
    var problem = EngineProblem.lookHigher;
    final (_, scanner) = await open(
      tester,
      (_) async => throw EngineFailure(problem: problem, detail: 'test'),
    );
    await walk(tester, scanner);
    const text = 'Point the phone higher, at the walls above the furniture.';
    expect(find.text(text), findsOneWidget);
    problem = EngineProblem.notEnoughSeen;
    await walk(tester, scanner);
    expect(find.text(text), findsNothing);
  });
}
