import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/scan_engine.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/scanning/room_scanner.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_scanner.dart';
import '../support/simulated_phone.dart';

const corners = SimulatedPhone.bedroom;

Future<AppDatabase> openScan(WidgetTester tester, FakeScanner scanner) async {
  final db = await pumpApp(tester, scanner: scanner);
  await tester.tap(find.text('Scan a room'));
  await tester.pumpAndSettle();
  return db;
}

Future<void> start(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Start scanning'));
  await tester.tap(find.text('Start scanning'));
  await tester.pumpAndSettle();
}

Future<void> markCorner(
  WidgetTester tester,
  FakeScanner scanner,
  (double, double) corner, {
  String button = 'Mark corner',
}) async {
  await scanner.session!.play(tester, scanner.phone.atCorner(corner));
  await tester.tap(find.text(button));
  // The next camera image shows what changed.
  await scanner.session!.play(tester, scanner.phone.atCorner(corner));
}

Future<void> markAllCorners(WidgetTester tester, FakeScanner scanner) async {
  for (final corner in corners) {
    await markCorner(tester, scanner, corner);
  }
  await markCorner(tester, scanner, corners.first, button: 'Close room');
}

void main() {
  setUpAll(initEngineForTest);

  testWidgets('walking around a room measures it and saves it', (tester) async {
    final scanner = FakeScanner();
    final db = await openScan(tester, scanner);
    await start(tester);
    expect(find.byKey(const Key('camera')), findsOneWidget);

    await markAllCorners(tester, scanner);
    await scanner.session!.play(
      tester,
      scanner.phone.aboveCorner(corners[1], 2.5),
    );
    expect(find.text('250 cm'), findsOneWidget);
    await tester.tap(find.text('Mark ceiling'));
    await scanner.session!.play(
      tester,
      scanner.phone.aboveCorner(corners[1], 2.5),
    );
    await tester.tap(find.text('Create room'));
    await tester.pumpAndSettle();

    expect(scanner.session!.stopped, isTrue);
    expect(find.text('Floor area'), findsOneWidget);
    final design = await tester.runAsync(
      () => ProjectRepository(db).loadDesign(1),
    );
    final room = design!.room;
    expect(room.scanTier, ScanTier.cornerTapping);
    expect(room.corners[1].x, closeTo(4.2, 1e-6));
    expect(room.corners[2].z, closeTo(3.1, 1e-6));
    expect(room.ceilingHeight.value, closeTo(2.5, 1e-6));
  });

  testWidgets('the wall being measured is shown with its margin', (
    tester,
  ) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await markCorner(tester, scanner, corners[0]);
    await scanner.session!.play(tester, scanner.phone.atCorner(corners[1]));
    expect(find.text('Wall 1'), findsOneWidget);
    expect(find.text('420 cm'), findsOneWidget);
    expect(find.text('±13 cm'), findsOneWidget);
  });

  testWidgets('a mark while moving is refused with a reason', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await scanner.session!.play(tester, scanner.phone.wander());
    await tester.tap(find.text('Mark corner'));
    await tester.pump();
    expect(
      find.text('The phone was moving. Hold still and try again.'),
      findsOneWidget,
    );
    expect(scanner.phone.anchors, isEmpty);
    // It makes room for the next instruction.
    await tester.pump(const Duration(seconds: 4));
    expect(
      find.text('The phone was moving. Hold still and try again.'),
      findsNothing,
    );
  });

  testWidgets('undo takes the last corner back', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await markCorner(tester, scanner, corners[0]);
    await markCorner(tester, scanner, corners[1]);
    expect(scanner.phone.anchors, hasLength(2));
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(scanner.phone.anchors, hasLength(1));
  });

  testWidgets('the ceiling height can be typed instead', (tester) async {
    final scanner = FakeScanner();
    final db = await openScan(tester, scanner);
    await start(tester);
    await markAllCorners(tester, scanner);
    await tester.tap(find.text('Type the height'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '261');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Floor area'), findsOneWidget);
    final design = await tester.runAsync(
      () => ProjectRepository(db).loadDesign(1),
    );
    expect(design!.room.ceilingHeight.value, 2.61);
    expect(design.room.ceilingHeight.source, MeasurementSource.typed);
  });

  testWidgets('says what is wrong when the phone cannot follow', (
    tester,
  ) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    const texts = {
      ScanTracking.tooDark: 'Too dark. Turn on a light.',
      ScanTracking.tooFast: 'Slow down.',
      ScanTracking.lost: 'Lost track. Point back at where you were.',
    };
    for (final MapEntry(key: tracking, value: text) in texts.entries) {
      scanner.phone.tracking = tracking;
      await scanner.session!.play(tester, scanner.phone.atCorner(corners[0]));
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('a hot phone is mentioned', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    scanner.phone.isHot = true;
    await scanner.session!.play(tester, scanner.phone.atCorner(corners[0]));
    expect(find.textContaining('getting hot'), findsOneWidget);
  });

  testWidgets('a phone without AR leads to drawing by hand', (tester) async {
    await openScan(tester, FakeScanner(support: ScannerSupport.unsupported));
    expect(find.text('This phone cannot scan rooms'), findsOneWidget);
    await tester.tap(find.text('Draw a room'));
    await tester.pumpAndSettle();
    expect(find.text('New room'), findsOneWidget);
  });

  testWidgets('a missing AR part is installed first', (tester) async {
    final scanner = FakeScanner(support: ScannerSupport.needsInstall);
    await openScan(tester, scanner);
    await start(tester);
    expect(scanner.installs, 1);
    expect(find.byKey(const Key('camera')), findsOneWidget);
  });

  testWidgets('declining the AR part is respected', (tester) async {
    final scanner = FakeScanner(
      support: ScannerSupport.needsInstall,
      afterInstall: ScannerSupport.needsInstall,
    );
    await openScan(tester, scanner);
    await start(tester);
    expect(scanner.requests, 0);
    expect(find.textContaining('Google Play Services for AR'), findsWidgets);
    expect(find.text('Draw a room'), findsOneWidget);
  });

  testWidgets('a refused camera can be allowed later', (tester) async {
    final scanner = FakeScanner(
      access: [CameraAccess.denied, CameraAccess.granted],
    );
    await openScan(tester, scanner);
    await start(tester);
    expect(find.text('RoomTwin needs the camera'), findsOneWidget);
    await tester.tap(find.text('Allow the camera'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('camera')), findsOneWidget);
  });

  testWidgets('a blocked camera leads to the phone settings', (tester) async {
    final scanner = FakeScanner(access: [CameraAccess.blocked]);
    await openScan(tester, scanner);
    await start(tester);
    await tester.tap(find.text('Open phone settings'));
    expect(scanner.openedSettings, 1);
  });

  testWidgets('a camera used by a call can be tried again', (tester) async {
    final scanner = FakeScanner(startProblem: ScannerProblem.cameraBusy);
    await openScan(tester, scanner);
    await start(tester);
    expect(find.text('The camera is being used'), findsOneWidget);
    scanner.startProblem = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('camera')), findsOneWidget);
  });

  testWidgets('a camera that stops says so and starts over', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await markCorner(tester, scanner, corners[0]);
    final first = scanner.session!..fail(ScannerProblem.other);
    await tester.pumpAndSettle();
    expect(find.text('The scan stopped'), findsOneWidget);
    expect(first.stopped, isTrue);
    scanner.phone.anchors.clear();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(scanner.session, isNot(first));
    expect(tester.takeException(), isA<ScannerException>());
  });

  testWidgets('leaving asks first once something is marked', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await markCorner(tester, scanner, corners[0]);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('Leave the scan?'), findsOneWidget);
    await tester.tap(find.text('Keep scanning'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('camera')), findsOneWidget);
    await goBack(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Rooms'), findsOneWidget);
    expect(scanner.session!.stopped, isTrue);
  });

  testWidgets('leaving right away needs no question', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('Rooms'), findsOneWidget);
    expect(scanner.session!.stopped, isTrue);
  });

  testWidgets('says who provides AR before the camera opens', (tester) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    expect(
      find.textContaining('runs on Google Play Services for AR (ARCore)'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Google Privacy Policy'));
    await tester.tap(find.text('Google Privacy Policy'));
    expect(scanner.openedPolicy, 1);
    expect(scanner.requests, 0);
  });

  testWidgets('the screen stays upright only while scanning', (tester) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          calls.add(call.arguments);
        }
        return null;
      },
    );
    await openScan(tester, FakeScanner());
    await start(tester);
    expect(calls.last, ['DeviceOrientation.portraitUp']);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(calls.last, isEmpty);
  });

  testWidgets('test builds keep a recording of each scan', (tester) async {
    final folder = Directory.systemTemp.createTempSync('scans');
    addTearDown(() => folder.deleteSync(recursive: true));
    final scanner = FakeScanner(recordings: folder);
    await openScan(tester, scanner);
    await start(tester);
    await markCorner(tester, scanner, corners[0]);
    await goBack(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    // Files need real time, and the code waiting for them the test clock.
    String saved([String ending = '.jsonl']) => folder
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith(ending))
        .map((file) => file.readAsStringSync())
        .join();
    for (var i = 0; i < 50 && saved().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(saved(), contains('"mark"'));
    expect(saved('.txt'), 'a lens');
  });

  testWidgets('a phone that lost its place for good offers a new start', (
    tester,
  ) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await markCorner(tester, scanner, corners[0]);
    await markCorner(tester, scanner, corners[1]);
    final first = scanner.session!;
    // Tracking is good again, but no mark is known any more.
    scanner.phone.anchors.clear();
    await first.play(tester, scanner.phone.atCorner(corners[2]));
    expect(find.textContaining('Point back at where you were'), findsOneWidget);
    expect(find.text('Start again'), findsNothing);
    for (var i = 0; i < 15; i++) {
      await first.play(tester, scanner.phone.atCorner(corners[2]));
    }
    expect(find.textContaining('or start again'), findsOneWidget);

    await tester.tap(find.text('Start again'));
    await tester.pumpAndSettle();
    expect(first.stopped, isTrue);
    expect(scanner.session, isNot(first));
    await markCorner(tester, scanner, corners[0]);
    expect(find.text('Start again'), findsNothing);
  });

  testWidgets('losing the way at the ceiling does not lose the room', (
    tester,
  ) async {
    final scanner = FakeScanner();
    await openScan(tester, scanner);
    await start(tester);
    await markAllCorners(tester, scanner);
    scanner.phone.anchors.clear();
    await scanner.session!.play(tester, scanner.phone.wander());
    expect(find.textContaining('The walls are measured'), findsOneWidget);
    // A mark could not count, so only typing is offered.
    expect(find.text('Mark ceiling'), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Type the height'),
      findsOneWidget,
    );
    expect(find.text('Start again'), findsNothing);
    // The phone finds the ceiling by itself.
    scanner.phone.ceiling = 2.6;
    await scanner.session!.play(tester, scanner.phone.wander());
    await tester.tap(find.text('Create room'));
    await tester.pumpAndSettle();
    expect(find.text('Floor area'), findsOneWidget);
  });
}
