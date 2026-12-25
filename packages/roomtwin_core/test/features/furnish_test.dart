import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/furniture/catalog.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';
import 'package:roomtwin_core/src/scene/orbit_camera.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_renderer.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String text) async {
    final field = find.widgetWithText(TextField, label);
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  Future<Design> stored(WidgetTester tester, AppDatabase db) async =>
      (await tester.runAsync(() async {
        final repository = ProjectRepository(db);
        final id = (await repository.watchProjects().first).first.id;
        return repository.loadDesign(id);
      }))!;

  /// Opens a 4 x 3 m room with these [items].
  Future<AppDatabase> openRoom(
    WidgetTester tester, {
    List<Item> items = const [],
    List<Opening> openings = const [],
    FakeRenderer? renderer,
  }) async {
    final db = await pumpApp(
      tester,
      createRenderer: renderer == null ? null : () async => renderer,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final room = drawRectangle(
          width: 4,
          depth: 3,
          ceilingHeight: 2.5,
        ).copyWith(openings: openings);
        final id = await repository.create(name: 'Office', room: room);
        await repository.saveDesign(id, Design(room: room, items: items));
      },
    );
    await tapText(tester, 'Office');
    return db;
  }

  Offset onPlan(WidgetTester tester, double x, double z) =>
      tester.getTopLeft(find.byType(PlanView)) +
      tester
          .state<PlanViewState>(find.byType(PlanView))
          .viewport
          .toScreen(Corner(x, z));

  Future<void> dragSlowly(WidgetTester tester, Offset from, Offset to) async {
    final gesture = await tester.startGesture(from);
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> scrollList(WidgetTester tester) async {
    await tester.drag(find.text('Wall 2'), const Offset(0, -400));
    await tester.pumpAndSettle();
  }

  const box = Item(
    customName: 'Box',
    size: ItemSize(width: 1, depth: 0.6, height: 0.7),
    x: 2,
    z: 1.5,
  );

  testWidgets('a desk from the catalog finds its place and says it fits', (
    tester,
  ) async {
    final db = await openRoom(tester);
    await tapText(tester, 'Add furniture');
    await tapText(tester, 'Desk');

    final desk = (await stored(tester, db)).items.single;
    expect(desk.catalogId, 'desk');
    expect(find.text('Desk'), findsOneWidget);
    expect(find.textContaining('Fits with'), findsOneWidget);
    expect(find.textContaining('Add the door to check'), findsOneWidget);
  });

  testWidgets('something too big is refused by the numbers', (tester) async {
    await openRoom(tester);
    await tapText(tester, 'Add furniture');
    await tapText(tester, 'Your own size');
    await enter(tester, 'Name', 'Piano');
    await enter(tester, 'Item width', '410');
    await enter(tester, 'Item depth', '200');
    await enter(tester, 'Item height', '120');
    await tapText(tester, 'Add');
    expect(find.text('Piano'), findsOneWidget);
    expect(find.text("Doesn't fit: 10 cm too wide"), findsOneWidget);
    expect(find.text('±0.8 cm'), findsOneWidget);
    expect(find.textContaining('No free place for Piano'), findsOneWidget);
  });

  testWidgets('an impossible size keeps the form open and says why', (
    tester,
  ) async {
    final db = await openRoom(tester);
    await tapText(tester, 'Add furniture');
    await tapText(tester, 'Your own size');
    await enter(tester, 'Item width', '99999');
    await enter(tester, 'Item depth', '60');
    await enter(tester, 'Item height', '70');
    await tapText(tester, 'Add');
    expect(
      find.text('That size is not possible. Check the number and its unit.'),
      findsOneWidget,
    );
    expect((await stored(tester, db)).items, isEmpty);
  });

  testWidgets('dragging clicks onto the wall and is one step to undo', (
    tester,
  ) async {
    final db = await openRoom(tester, items: const [box]);
    await dragSlowly(
      tester,
      onPlan(tester, 2.2, 1.6),
      onPlan(tester, 2.2, 0.45),
    );
    final moved = (await stored(tester, db)).items.single;
    // Its back is on the wall, though the finger was 5 cm short.
    expect(moved.z, closeTo(0.3, 1e-9));
    expect(moved.x, closeTo(2, 0.011));

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect((await stored(tester, db)).items.single, box);
    expect(
      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.undo))
          .onPressed,
      isNull,
    );
  });

  testWidgets('the answer is live while dragging, and buttons are away', (
    tester,
  ) async {
    await openRoom(
      tester,
      items: const [
        box,
        Item(
          customName: 'Shelf',
          size: ItemSize(width: 1, depth: 1, height: 1),
          x: 0.5,
          z: 0.5,
        ),
      ],
    );
    final gesture = await tester.startGesture(onPlan(tester, 2, 1.5));
    await gesture.moveTo(onPlan(tester, 1.5, 1.2));
    await tester.pump();
    await gesture.moveTo(onPlan(tester, 1, 0.7));
    await tester.pump();
    expect(find.textContaining('In the same place as Shelf'), findsOneWidget);
    expect(find.text('Rotate').hitTestable(), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Rotate').hitTestable(), findsOneWidget);
  });

  testWidgets('a bookcase dropped on a bed is told to move', (tester) async {
    Item from(String id, double x, double z) =>
        entryOf(id)!.toItem().copyWith(x: x, z: z);
    await openRoom(
      tester,
      items: [from('bookcase', 1, 1), from('bed-single', 3.4, 1.9)],
    );
    await dragSlowly(tester, onPlan(tester, 1, 1), onPlan(tester, 3.4, 1.9));
    expect(
      find.textContaining('In the same place as Single bed'),
      findsOneWidget,
    );
    expect(find.textContaining("Doesn't fit"), findsNothing);
  });

  testWidgets('drawers too high for the desk above them say so', (
    tester,
  ) async {
    await openRoom(
      tester,
      items: [
        entryOf('desk')!.toItem().copyWith(x: 2, z: 0.35),
        entryOf('drawers')!.toItem().copyWith(
          x: 2,
          z: 0.35,
          size: const ItemSize(width: 0.42, depth: 0.5, height: 0.73),
        ),
      ],
    );
    await tapText(tester, 'List');
    await scrollList(tester);
    expect(find.text("Doesn't fit: 2 cm too tall"), findsOneWidget);
  });

  testWidgets('a locked item stays, and the finger moves the plan', (
    tester,
  ) async {
    final db = await openRoom(tester, items: [box.copyWith(locked: true)]);
    await dragSlowly(tester, onPlan(tester, 2, 1.5), onPlan(tester, 3, 2));
    expect((await stored(tester, db)).items.single.x, 2);
  });

  testWidgets('turn, lock, duplicate and remove', (tester) async {
    final db = await openRoom(tester, items: const [box]);
    await tester.tapAt(onPlan(tester, 2, 1.5));
    await tester.pumpAndSettle();

    await tapText(tester, 'Rotate');
    expect(
      (await stored(tester, db)).items.single.rotation.abs(),
      closeTo(1.5708, 1e-4),
    );
    await tapText(tester, 'Lock');
    expect((await stored(tester, db)).items.single.locked, isTrue);
    await tapText(tester, 'Unlock');
    await tapText(tester, 'Duplicate');
    expect((await stored(tester, db)).items, hasLength(2));
    await tapText(tester, 'Remove');
    expect((await stored(tester, db)).items, hasLength(1));
  });

  testWidgets('a size can be typed exactly', (tester) async {
    final db = await openRoom(tester, items: const [box]);
    await tester.tapAt(onPlan(tester, 2, 1.5));
    await tester.pumpAndSettle();
    await tapText(tester, 'Edit size');
    await enter(tester, 'Item width', '123.5');
    await tapText(tester, 'Save');
    final size = (await stored(tester, db)).items.single.size;
    expect(size.width, closeTo(1.235, 1e-9));
    expect(size.depth, 0.6);
  });

  testWidgets('a monitor is sized by its diagonal', (tester) async {
    final db = await openRoom(tester);
    await tapText(tester, 'Add furniture');
    await tapText(tester, 'Screens and tech');
    await tapText(tester, '27-inch monitor');
    await tapText(tester, 'Edit size');
    await enter(tester, 'Screen diagonal', '32');
    await tapText(tester, 'Save');
    expect(
      (await stored(tester, db)).items.single.size.width,
      closeTo(0.708, 0.001),
    );
  });

  testWidgets('doors: whether it goes through, and whether it blocks', (
    tester,
  ) async {
    await openRoom(
      tester,
      openings: [door.copyWith(wallIndex: 0, offset: 1.5)],
      items: [box.copyWith(z: 0.4)],
    );
    await tester.tapAt(onPlan(tester, 2, 0.5));
    await tester.pumpAndSettle();
    expect(find.text('A door cannot open or be reached.'), findsOneWidget);
    expect(find.textContaining('Goes through the door with'), findsOneWidget);
    expect(find.textContaining('Corridors and stairs'), findsOneWidget);
  });

  testWidgets('the list shows furniture and opens the same choices', (
    tester,
  ) async {
    final db = await openRoom(tester, items: const [box]);
    await tapText(tester, 'List');
    await scrollList(tester);
    expect(find.text('Furniture'), findsOneWidget);
    expect(find.textContaining('Fits with'), findsOneWidget);
    await tapText(tester, 'Box');
    await tapText(tester, 'Remove');
    expect((await stored(tester, db)).items, isEmpty);
  });

  group('3D', () {
    Rect view(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('scene')));

    OrbitCamera cameraOf(WidgetTester tester) => OrbitCamera.fit(
      drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5),
      view(tester).size,
    );

    /// Where the middle of the box is drawn, using the camera's own maths.
    Offset boxOn(WidgetTester tester, OrbitCamera camera) =>
        view(tester).topLeft +
        camera.project(Vector3(2, 0.35, 1.5), view(tester).size)!;

    testWidgets('furniture is drawn, tapped and dragged', (tester) async {
      final renderer = FakeRenderer();
      final db = await openRoom(tester, items: const [box], renderer: renderer);
      await tapText(tester, '3D');
      final before = renderer.meshes.keys.toSet();
      expect(before.length, greaterThan(4));

      final camera = cameraOf(tester);
      await tester.tapAt(boxOn(tester, camera));
      await tester.pumpAndSettle();
      expect(find.text('Box'), findsOneWidget);

      final eyes = renderer.eyes.length;
      final ids = renderer.meshes.keys.toSet();
      // The dock grew, so the box is somewhere else on screen now.
      final middle = boxOn(tester, camera);
      await dragSlowly(tester, middle, middle + const Offset(40, 10));
      final moved = (await stored(tester, db)).items.single;
      expect((moved.x - 2).abs() + (moved.z - 1.5).abs(), greaterThan(0.1));
      // The camera stayed, and the shapes moved instead of being rebuilt.
      expect(renderer.eyes, hasLength(eyes));
      expect(renderer.meshes.keys.toSet(), ids);
      expect(renderer.moves, isNotEmpty);
    });

    testWidgets('dragging what is not selected walks around', (tester) async {
      final renderer = FakeRenderer();
      final db = await openRoom(tester, items: const [box], renderer: renderer);
      await tapText(tester, '3D');
      final middle = boxOn(tester, cameraOf(tester));
      await dragSlowly(tester, middle, middle + const Offset(60, 0));
      expect((await stored(tester, db)).items.single, box);
      expect(renderer.eyes.length, greaterThan(1));
    });

    testWidgets('removed furniture leaves the scene', (tester) async {
      final renderer = FakeRenderer();
      await openRoom(tester, items: const [box], renderer: renderer);
      await tapText(tester, '3D');
      final full = renderer.meshes.length;
      await tapText(tester, 'List');
      await scrollList(tester);
      await tapText(tester, 'Box');
      await tapText(tester, 'Remove');
      await tapText(tester, '3D');
      expect(renderer.meshes.length, lessThan(full));
      expect(renderer.meshes, hasLength(4));
    });
  });
}
