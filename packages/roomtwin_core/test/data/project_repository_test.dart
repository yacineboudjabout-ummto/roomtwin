import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';

import '../support/rooms.dart';

void main() {
  late AppDatabase db;
  late ProjectRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ProjectRepository(db);
  });
  tearDown(() => db.close());

  test('a saved room comes back exactly as it was', () async {
    final room = rectangularRoom().copyWith(
      typedWalls: {1, 2},
      guessedWalls: {3},
      heading: 1.2,
      place: (latitude: 36.75, longitude: 3.06, cityId: 'algiers'),
    );
    final id = await repository.create(name: 'Bedroom', room: room);

    final loaded = await repository.watchProject(id).first;

    expect(loaded!.name, 'Bedroom');
    expect(loaded.isSample, isFalse);
    expect(loaded.room, room);
  });

  test('corner order survives, because it defines the walls', () async {
    final room = rectangularRoom();
    final id = await repository.create(name: 'A', room: room);
    final loaded = await repository.watchProject(id).first;
    expect(loaded!.room.corners, orderedEquals(room.corners));
  });

  test('the list updates by itself, newest first', () async {
    final names = repository.watchProjects().map(
      (list) => list.map((p) => p.name).toList(),
    );
    final seen = expectLater(
      names,
      emitsInOrder([
        isEmpty,
        ['First'],
        ['Second', 'First'],
      ]),
    );
    await pumpEventQueue();
    await repository.create(name: 'First', room: rectangularRoom());
    await pumpEventQueue();
    await repository.create(name: 'Second', room: rectangularRoom());
    await seen;
  });

  test('deleting a project removes everything that belonged to it', () async {
    final id = await repository.create(name: 'A', room: rectangularRoom());
    final roomId = (await db.select(db.rooms).getSingle()).id;
    final layoutId = await db
        .into(db.layouts)
        .insert(
          LayoutsCompanion.insert(
            roomId: roomId,
            name: 'Current',
            createdAt: DateTime(2026),
          ),
        );
    await db
        .into(db.items)
        .insert(
          ItemsCompanion.insert(
            layoutId: layoutId,
            catalogId: const Value('desk'),
            widthM: 1.6,
            depthM: 0.8,
            heightM: 0.74,
            xM: 1,
            yM: 0,
            zM: 1,
            rotationRad: 0,
          ),
        );

    await repository.delete(id);

    expect(await repository.watchProject(id).first, isNull);
    for (final table in db.allTables) {
      expect(
        await db.select(table).get(),
        isEmpty,
        reason: table.actualTableName,
      );
    }
  });

  test('an item with a size of zero is refused by the database', () async {
    await repository.create(name: 'A', room: rectangularRoom());
    final roomId = (await db.select(db.rooms).getSingle()).id;
    final layoutId = await db
        .into(db.layouts)
        .insert(
          LayoutsCompanion.insert(
            roomId: roomId,
            name: 'L',
            createdAt: DateTime(2026),
          ),
        );
    await expectLater(
      db
          .into(db.items)
          .insert(
            ItemsCompanion.insert(
              layoutId: layoutId,
              widthM: 0,
              depthM: 1,
              heightM: 1,
              xM: 0,
              yM: 0,
              zM: 0,
              rotationRad: 0,
            ),
          ),
      throwsA(isA<Exception>()),
    );
  });

  test('opening the sample twice does not create two copies', () async {
    final a = await repository.openSample(
      name: 'Sample',
      room: rectangularRoom(),
    );
    final b = await repository.openSample(
      name: 'Sample',
      room: rectangularRoom(),
    );
    expect(b, a);
    final list = await repository.watchProjects().first;
    expect(list.single.isSample, isTrue);
  });

  test('saving an edited room keeps its layouts', () async {
    final id = await repository.create(name: 'A', room: rectangularRoom());
    final roomId = (await db.select(db.rooms).getSingle()).id;
    await db
        .into(db.layouts)
        .insert(
          LayoutsCompanion.insert(
            roomId: roomId,
            name: 'L',
            createdAt: DateTime(2026),
          ),
        );
    final edited = rectangularRoom(openings: [window(wallIndex: 1)]);

    await repository.saveDesign(id, Design(room: edited));

    expect((await repository.watchProject(id).first)!.room, edited);
    expect(await db.select(db.layouts).get(), hasLength(1));
  });

  test(
    'saving into a deleted project is an error, not a silent loss',
    () async {
      final id = await repository.create(name: 'A', room: rectangularRoom());
      await repository.delete(id);
      await expectLater(
        repository.saveDesign(id, Design(room: rectangularRoom())),
        throwsA(isA<ProjectGone>()),
      );
    },
  );

  group('saved layouts', () {
    const desk = Item(
      catalogId: 'desk',
      size: ItemSize(width: 1.4, depth: 0.7, height: 0.74),
      x: 1,
      z: 1,
    );

    Future<List<SavedLayout>> saved(int id) =>
        repository.watchLayouts(id).first;

    test('are kept beside the furniture in the room', () async {
      final room = rectangularRoom();
      final id = await repository.create(name: 'A', room: room);
      await repository.saveDesign(id, Design(room: room, items: const [desk]));
      final moved = desk.copyWith(x: 3);
      await repository.saveLayout(
        id,
        name: 'Beside the window',
        items: [moved],
      );

      expect((await repository.loadDesign(id))!.items, [desk]);
      final layout = (await saved(id)).single;
      expect(layout.name, 'Beside the window');
      expect(layout.items, [moved]);

      await repository.renameLayout(layout.id, 'Window');
      expect((await saved(id)).single.name, 'Window');
      await repository.deleteLayout(layout.id);
      expect(await saved(id), isEmpty);
      expect((await repository.loadDesign(id))!.items, [desk]);
    });

    test('never replace an empty room', () async {
      final room = rectangularRoom();
      final id = await repository.create(name: 'A', room: room);
      await repository.saveLayout(id, name: 'First', items: const [desk]);
      expect((await repository.loadDesign(id))!.items, isEmpty);
      expect((await saved(id)).single.items, [desk]);
    });

    test('are listed newest first, and stay in their room', () async {
      final room = rectangularRoom();
      final a = await repository.create(name: 'A', room: room);
      final b = await repository.create(name: 'B', room: room);
      for (final name in ['1', '2']) {
        await repository.saveLayout(a, name: name, items: const [desk]);
      }
      expect([for (final l in await saved(a)) l.name], ['2', '1']);
      expect(await saved(b), isEmpty);
      await expectLater(
        repository.saveLayout(99, name: 'x', items: const [desk]),
        throwsA(isA<ProjectGone>()),
      );
    });

    test('tell listeners when they change', () async {
      final room = rectangularRoom();
      final id = await repository.create(name: 'A', room: room);
      final counts = repository.watchLayouts(id).map((l) => l.length);
      final seen = expectLater(counts, emitsInOrder([0, 1, 0]));
      await pumpEventQueue();
      await repository.saveLayout(id, name: 'x', items: const [desk]);
      await pumpEventQueue();
      await repository.deleteLayout((await saved(id)).single.id);
      await seen;
    });
  });

  test('a project can be renamed', () async {
    final id = await repository.create(name: 'A', room: rectangularRoom());
    await repository.rename(id, 'Office');
    expect((await repository.watchProject(id).first)!.name, 'Office');
  });

  test('the light of a lamp is kept, and untouched lamps stay so', () async {
    const size = ItemSize(width: 0.2, depth: 0.2, height: 0.5);
    const items = [
      Item(catalogId: 'lamp-desk', size: size),
      Item(
        catalogId: 'led-strip',
        size: size,
        light: ItemLight(
          lumens: 300,
          kelvin: 4000,
          color: 0xFF3366FF,
          isOn: false,
        ),
      ),
      Item(
        catalogId: 'lamp-floor',
        size: size,
        light: ItemLight(lumens: 900, kelvin: 2700),
      ),
    ];
    final room = rectangularRoom();
    final id = await repository.create(name: 'A', room: room);
    await repository.saveDesign(id, Design(room: room, items: items));
    expect((await repository.loadDesign(id))!.items, items);
  });
}
