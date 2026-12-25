import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_renderer.dart';

void main() {
  setUpAll(initEngineForTest);

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> enter(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), text);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> drawRectangle(
    WidgetTester tester, {
    String width = '400',
    String depth = '300',
  }) async {
    await tapText(tester, 'Draw a room');
    await enter(tester, 'Name', 'Office');
    await enter(tester, 'Width', width);
    await enter(tester, 'Depth', depth);
    await enter(tester, 'Ceiling height', '250');
    await tapText(tester, 'Create room');
  }

  Future<Room> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() async {
        final repository = ProjectRepository(db);
        final id = (await repository.watchProjects().first).first.id;
        return (await repository.watchProject(id).first)!.room;
      }))!;

  /// Where a point of the room is on the screen.
  Offset onScreen(WidgetTester tester, double x, double z) {
    final plan = tester.state<PlanViewState>(find.byType(PlanView));
    return tester.getTopLeft(find.byType(PlanView)) +
        plan.viewport.toScreen(Corner(x, z));
  }

  testWidgets('typed sizes become a measured, saved room', (tester) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    expect(find.text('Office'), findsOneWidget);
    expect(find.text('12 m²'), findsOneWidget);
    final room = await stored(tester, db);
    expect(room.corners[2], const Corner(4, 3));
    expect(room.ceilingHeight.value, 2.5);
    expect(room.scanTier, ScanTier.drawn);
  });

  testWidgets('an L-shape asks for the missing corner', (tester) async {
    final db = await pumpApp(tester);
    await tapText(tester, 'Draw a room');
    await tapText(tester, 'L-shape');
    await enter(tester, 'Width', '400');
    await enter(tester, 'Depth', '400');
    await enter(tester, 'Missing corner width', '200');
    await enter(tester, 'Missing corner depth', '150');
    await enter(tester, 'Ceiling height', '250');
    await tapText(tester, 'Create room');
    expect((await stored(tester, db)).corners, hasLength(6));
  });

  testWidgets('mistakes are explained next to the form, and nothing is saved', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapText(tester, 'Draw a room');
    await enter(tester, 'Width', 'wide');
    await enter(tester, 'Depth', '300');
    await enter(tester, 'Ceiling height', '250');
    await tapText(tester, 'Create room');
    expect(find.text('Type a number, such as 420.'), findsOneWidget);

    // Metres typed where centimetres are expected.
    await enter(tester, 'Width', '4');
    await tapText(tester, 'Create room');
    expect(
      find.text('A wall is shorter than 10 cm. Check the number and its unit.'),
      findsOneWidget,
    );
    expect(find.text('Create room'), findsOneWidget);
  });

  testWidgets('tapping a wall lets you type its exact length', (tester) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    expect(find.text('Wall 1'), findsOneWidget);

    await tapText(tester, 'Type length');
    await tester.enterText(find.byType(TextField), '450,5');
    await tapText(tester, 'Save');

    final room = await stored(tester, db);
    expect(room.corners[1].x, closeTo(4.505, 1e-9));
    expect(room.corners[2].x, closeTo(4.505, 1e-9));
  });

  testWidgets('a refused length keeps the sheet open and says why', (
    tester,
  ) async {
    await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Type length');
    await tester.enterText(find.byType(TextField), '99999');
    await tapText(tester, 'Save');
    expect(
      find.text('A wall is longer than 50 m. Check the number and its unit.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('dragging a corner is one step to undo', (tester) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    final from = onScreen(tester, 4, 3);
    final to = onScreen(tester, 3.4, 2.5);
    final gesture = await tester.startGesture(from);
    for (var i = 1; i <= 8; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final moved = (await stored(tester, db)).corners[2];
    expect(moved.x, closeTo(3.4, 0.02));
    expect(moved.z, closeTo(2.5, 0.02));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).corners[2], const Corner(4, 3));
    await tester.tap(find.byTooltip('Redo'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).corners[2], moved);
  });

  testWidgets('a door can be added, changed and removed', (tester) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add opening');
    await enter(tester, 'From the left end', '50');
    await enter(tester, 'Opening width', '80');
    await tapText(tester, 'Save');

    var door = (await stored(tester, db)).openings.single;
    expect(door.kind, OpeningKind.door);
    expect(door.offset, closeTo(0.5, 1e-9));
    expect(door.width, closeTo(0.8, 1e-9));
    expect(door.hinge, isNotNull);

    await tester.tapAt(onScreen(tester, 0.9, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Change');
    await tapText(tester, 'Window');
    await enter(tester, 'Height above floor', '95');
    await enter(tester, 'Opening height', '110');
    await tapText(tester, 'Save');
    door = (await stored(tester, db)).openings.single;
    expect(door.kind, OpeningKind.window);
    expect(door.hinge, isNull);
    expect(door.sillHeight, closeTo(0.95, 1e-9));

    await tester.tapAt(onScreen(tester, 0.9, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Remove');
    expect((await stored(tester, db)).openings, isEmpty);
  });

  testWidgets('a new window starts at window height, not door height', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add opening');
    await tapText(tester, 'Window');
    await tapText(tester, 'Save');
    final window = (await stored(tester, db)).openings.single;
    expect(window.kind, OpeningKind.window);
    expect(window.height, closeTo(1.2, 1e-9));
    expect(window.sillHeight, closeTo(0.9, 1e-9));
  });

  testWidgets('switching the kind keeps numbers the user typed', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add opening');
    await enter(tester, 'Opening height', '140');
    await tapText(tester, 'Window');
    await tapText(tester, 'Save');
    expect(
      (await stored(tester, db)).openings.single.height,
      closeTo(1.4, 1e-9),
    );
  });

  testWidgets('trying another kind and going back keeps the saved size', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add opening');
    await enter(tester, 'Opening height', '200');
    await tapText(tester, 'Save');

    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Change');
    await tapText(tester, 'Door');
    await tapText(tester, 'Window');
    await tapText(tester, 'Door');
    await tapText(tester, 'Save');
    expect((await stored(tester, db)).openings.single.height, closeTo(2, 1e-9));
  });

  testWidgets('an opening without a size is explained', (tester) async {
    await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add opening');
    await enter(tester, 'Opening width', '0');
    await tapText(tester, 'Save');
    expect(find.text('Type a number, such as 420.'), findsOneWidget);
  });

  testWidgets('a room cannot lose its name', (tester) async {
    await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Rename');
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
  });

  testWidgets('a corner can be added to a wall and removed again', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tapAt(onScreen(tester, 2, 0));
    await tester.pumpAndSettle();
    await tapText(tester, 'Add corner');
    expect((await stored(tester, db)).corners, hasLength(5));
    // The new corner is selected, ready to drag or remove.
    await tapText(tester, 'Remove corner');
    expect((await stored(tester, db)).corners, hasLength(4));
  });

  testWidgets('the list edits walls without touching the drawing', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await drawRectangle(tester);
    await tapText(tester, 'List');
    await tapText(tester, 'Wall 2');
    await tester.enterText(find.byType(TextField), '350');
    await tapText(tester, 'Save');
    expect((await stored(tester, db)).corners[2].z, closeTo(3.5, 1e-9));

    await tapText(tester, 'Ceiling height');
    await tester.enterText(find.byType(TextField), '270');
    await tapText(tester, 'Save');
    expect((await stored(tester, db)).ceilingHeight.value, closeTo(2.7, 1e-9));
  });

  testWidgets('a room can be renamed', (tester) async {
    await pumpApp(tester);
    await drawRectangle(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Rename');
    await tester.enterText(find.byType(TextField), 'Studio');
    await tapText(tester, 'Save');
    expect(find.text('Studio'), findsOneWidget);
  });

  testWidgets('inches can be typed as a tape shows them', (tester) async {
    final db = await pumpApp(
      tester,
      preferences: const Preferences(
        languageCode: 'en',
        unit: LengthUnit.inches,
      ),
    );
    await tapText(tester, 'Draw a room');
    await enter(tester, 'Width', "13' 9 1/2");
    await enter(tester, 'Depth', '120');
    await enter(tester, 'Ceiling height', '98½');
    await tapText(tester, 'Create room');
    expect(
      (await stored(tester, db)).corners[1].x,
      closeTo(165.5 * 0.0254, 1e-9),
    );
  });

  group('3D', () {
    testWidgets('shows the room, hidden from light except at openings', (
      tester,
    ) async {
      final renderer = FakeRenderer();
      await pumpApp(tester, createRenderer: () async => renderer);
      await drawRectangle(tester);
      expect(renderer.active, isFalse);
      await tapText(tester, '3D');
      expect(find.byKey(const Key('scene')), findsOneWidget);
      expect(renderer.active, isTrue);
      expect(renderer.ambient, isNotNull);
      final kinds = renderer.meshes.values
          .map((m) => m.visibility.name)
          .toList();
      expect(kinds.where((k) => k == 'visible'), hasLength(3));
      expect(kinds.where((k) => k == 'shadowOnly'), hasLength(1));

      // Leaving stops drawing, which saves battery.
      await tapText(tester, 'Plan');
      expect(renderer.active, isFalse);
    });

    testWidgets('dragging walks around the room', (tester) async {
      final renderer = FakeRenderer();
      await pumpApp(tester, createRenderer: () async => renderer);
      await drawRectangle(tester);
      await tapText(tester, '3D');
      final before = renderer.eyes.last;
      await tester.drag(find.byKey(const Key('scene')), const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(renderer.eyes.last.distanceTo(before), greaterThan(1));
    });

    testWidgets('an edit replaces the room instead of adding a second one', (
      tester,
    ) async {
      final renderer = FakeRenderer();
      await pumpApp(tester, createRenderer: () async => renderer);
      await drawRectangle(tester);
      await tapText(tester, '3D');
      final first = renderer.meshes.keys.toSet();
      await tapText(tester, 'List');
      await tapText(tester, 'Wall 1');
      await tester.enterText(find.byType(TextField), '500');
      await tapText(tester, 'Save');
      expect(renderer.meshes, hasLength(4));
      expect(renderer.meshes.keys.toSet().intersection(first), isEmpty);
    });

    testWidgets('the renderer is freed when the room is closed', (
      tester,
    ) async {
      final renderer = FakeRenderer();
      await pumpApp(tester, createRenderer: () async => renderer);
      await drawRectangle(tester);
      await tapText(tester, '3D');
      await goBack(tester);
      await tester.pumpAndSettle();
      expect(renderer.disposed, isTrue);
    });

    testWidgets('a phone without working 3D keeps the plan', (tester) async {
      await pumpApp(
        tester,
        createRenderer: () async => throw Exception('no GPU'),
      );
      await drawRectangle(tester);
      await tapText(tester, '3D');
      expect(tester.takeException(), isA<Exception>());
      expect(find.text('The 3D view could not start.'), findsOneWidget);
      await tapText(tester, 'Plan');
      expect(find.byType(PlanView), findsOneWidget);
    });
  });
}
