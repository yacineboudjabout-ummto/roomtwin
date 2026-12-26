import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/roomtwin_core.dart' show SceneQuality;
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/light/compass.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_renderer.dart';
import '../support/rooms.dart';

class FakeCompass implements Compass {
  final values = StreamController<double>.broadcast();

  @override
  Stream<double> readings({double? latitude, double? longitude}) =>
      values.stream;
}

const lamp = Item(
  catalogId: 'lamp-floor',
  size: ItemSize(width: 0.4, depth: 0.4, height: 1.6),
  x: 1,
  z: 2,
);
const strip = Item(
  catalogId: 'led-strip',
  size: ItemSize(width: 1, depth: 0.01, height: 0.01),
  x: 2.1,
  z: 2.9,
);

/// Close to the window at the top of the plan, and facing it.
const screen = Item(
  catalogId: 'monitor-27',
  size: ItemSize(width: 0.6, depth: 0.2, height: 0.48),
  x: 2,
  y: 0.74,
  z: 1.2,
  rotation: math.pi,
);

void main() {
  setUpAll(initEngineForTest);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Room bare() => Room(
    corners: rectangularRoom().corners,
    cornerUncertainty: 0,
    scaleUncertainty: 0,
    ceilingHeight: rectangularRoom().ceilingHeight,
    openings: [window()],
    scanTier: ScanTier.drawn,
  );

  /// In Algiers, with the window facing south.
  Room placed() => bare().copyWith(
    heading: math.pi,
    place: (latitude: 36.75, longitude: 3.06, cityId: 'algiers'),
  );

  Future<(AppDatabase, FakeRenderer)> open(
    WidgetTester tester, {
    required Room room,
    List<Item> items = const [],
    Compass? compass,
    bool in3d = true,
  }) async {
    final renderer = FakeRenderer();
    final db = await pumpApp(
      tester,
      createRenderer: () async => renderer,
      compass: compass,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final id = await repository.create(name: 'Sunny', room: room);
        await repository.saveDesign(id, Design(room: room, items: items));
      },
    );
    await tapText(tester, 'Sunny');
    if (in3d) await tapText(tester, '3D');
    return (db, renderer);
  }

  Future<Design> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() => ProjectRepository(db).loadDesign(1)))!;

  testWidgets('a room without a place asks for it and shows no sun', (
    tester,
  ) async {
    final (db, renderer) = await open(tester, room: bare(), items: [lamp]);
    expect(renderer.sun, isNull);
    expect(renderer.lamps, isEmpty);
    expect(find.byType(Slider), findsNothing);

    await tapText(tester, 'Set the place');
    await tester.enterText(find.byType(TextField), 'orán');
    await tester.pumpAndSettle();
    await tapText(tester, 'Oran');
    await tapText(tester, 'Set the direction');
    await tapText(tester, 'Save');

    expect(find.byType(Slider), findsOneWidget);
    final room = (await stored(tester, db)).room;
    expect(room.cityId, 'oran');
    // The window is in wall 1, and the user looks north at it.
    expect(room.heading, closeTo(0, 1e-9));
  });

  testWidgets('the slider and quick buttons move the sun', (tester) async {
    final (_, renderer) = await open(tester, room: placed(), items: [lamp]);
    await tapText(tester, 'Noon');
    final noon = renderer.sun!;
    expect(find.textContaining('in the south'), findsOneWidget);
    // Lamps wait for the evening.
    expect(renderer.lamps, isEmpty);
    final brightDay = renderer.exposure!;

    await tapText(tester, 'Morning');
    expect(renderer.sun!.lux, lessThan(noon.lux));
    expect(renderer.sun!.kelvin, lessThan(noon.kelvin));

    await tapText(tester, 'Night');
    expect(renderer.sun, isNull);
    expect(find.text('The sun is down'), findsOneWidget);
    expect(renderer.lamps, hasLength(1));
    expect(renderer.exposure, lessThan(brightDay));
    expect(renderer.glows.values.any((strength) => strength > 0), isTrue);

    await tester.ensureVisible(find.byType(Slider));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), const Offset(-20, 0));
    await tester.pumpAndSettle();
    expect(renderer.sun, isNotNull);
  });

  testWidgets('glare is reported with its hours, for the screen and in 3D', (
    tester,
  ) async {
    await open(tester, room: placed(), items: [screen], in3d: false);
    await tapText(tester, 'List');
    await tester.scrollUntilVisible(
      find.text('27-inch monitor'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapText(tester, '27-inch monitor');
    expect(find.textContaining('A window is mirrored'), findsOneWidget);
    expect(find.textContaining(' to '), findsWidgets);
  });

  testWidgets('a lamp can be changed, and that can be undone', (tester) async {
    final (db, renderer) = await open(tester, room: placed(), items: [lamp]);
    await tapText(tester, 'List');
    await tester.scrollUntilVisible(
      find.text('Floor lamp'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapText(tester, 'Floor lamp');
    await tapText(tester, 'Change light');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).items.single.light!.isOn, isFalse);
    expect(find.textContaining('lumens'), findsOneWidget);
    Navigator.of(tester.element(find.byType(Switch))).pop();
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Change light'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).items.single.light, isNull);
    expect(renderer.quality, SceneQuality.full);
  });

  testWidgets('a strip is coloured and stuck along the ceiling', (
    tester,
  ) async {
    final (db, _) = await open(tester, room: placed(), items: [strip]);
    await tapText(tester, 'List');
    await tester.scrollUntilVisible(
      find.text('LED strip'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tapText(tester, 'LED strip');
    await tapText(tester, 'Change light');
    await tester.ensureVisible(find.byTooltip('Blue'));
    await tester.tap(find.byTooltip('Blue'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Behind the desk');
    expect(find.text('Add a desk or a screen first.'), findsOneWidget);
    await tapText(tester, 'Along the ceiling');
    final item = (await stored(tester, db)).items.single;
    expect(item.light!.color, 0xFF2F6BFF);
    expect(item.y, closeTo(2.44, 1e-9));
    // Along the nearest wall, at the bottom of the plan.
    expect(item.z, closeTo(3.1 - 0.015, 1e-9));
    expect(item.size.width, closeTo(4.1, 1e-9));
  });

  testWidgets('the compass sets the direction until the user takes over', (
    tester,
  ) async {
    final compass = FakeCompass();
    final (db, _) = await open(tester, room: placed(), compass: compass);
    await tapText(tester, 'Top of plan: south');
    await tapText(tester, 'Use the compass');
    compass.values.add(135);
    await tester.pumpAndSettle();
    expect(find.text('south-east, 135°'), findsOneWidget);
    await tapText(tester, 'Keep this direction');
    compass.values.add(10);
    await tester.pumpAndSettle();
    expect(find.text('south-east, 135°'), findsOneWidget);
    await tapText(tester, 'Save');
    final heading = (await stored(tester, db)).room.heading!;
    expect(heading * 180 / math.pi, closeTo(135, 1e-9));
  });

  testWidgets('a phone without a compass says so', (tester) async {
    await open(tester, room: placed());
    await tapText(tester, 'Top of plan: south');
    await tapText(tester, 'Use the compass');
    expect(find.textContaining('no working compass'), findsOneWidget);
  });

  testWidgets('a place that does not exist is refused', (tester) async {
    final (db, _) = await open(tester, room: bare());
    await tapText(tester, 'Set the place');
    await tapText(tester, 'Type coordinates');
    await tester.enterText(find.byType(TextField).first, '95');
    await tester.enterText(find.byType(TextField).last, '3,06');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.textContaining('This place does not exist'), findsOneWidget);
    expect((await stored(tester, db)).room.latitude, isNull);
  });

  testWidgets('a slow phone gets fewer lamps and simpler shadows', (
    tester,
  ) async {
    final (_, renderer) = await open(
      tester,
      room: placed(),
      items: [strip, strip, lamp],
    );
    await tapText(tester, 'Night');
    expect(renderer.lamps, hasLength(5));
    renderer.speed = const Duration(milliseconds: 16);
    await tester.pump(const Duration(seconds: 5));
    expect(renderer.quality, SceneQuality.full);
    renderer.speed = const Duration(milliseconds: 45);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(renderer.quality, SceneQuality.reduced);
    expect(renderer.lamps, hasLength(3));
  });
}
