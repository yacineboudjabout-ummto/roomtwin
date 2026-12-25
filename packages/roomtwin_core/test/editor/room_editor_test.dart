import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/data/providers.dart';
import 'package:roomtwin_core/src/editor/room_editor.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/engine.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  late AppDatabase db;
  late ProviderContainer container;
  late int id;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    id = await ProjectRepository(db).create(
      name: 'A',
      room: rectangularRoom(openings: const []),
    );
    container.listen(roomEditorProvider(id), (_, _) {});
    await container.read(roomEditorProvider(id).future);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  RoomEditor editor() => container.read(roomEditorProvider(id).notifier);
  EditorState state() => container.read(roomEditorProvider(id)).value!;
  Future<Room> saved() async =>
      (await ProjectRepository(db).watchProject(id).first)!.room;

  test('every edit is saved at once', () async {
    await editor().edit((room) => setWallLength(room, 0, 5));
    expect((await saved()).corners[1], const Corner(5, 0));
    expect(state().canUndo, isTrue);
  });

  test('undo and redo walk through the edits and save each step', () async {
    final original = state().room;
    await editor().edit((room) => setWallLength(room, 0, 5));
    await editor().edit((room) => setWallLength(room, 1, 4));
    final edited = state().room;

    await editor().undo();
    await editor().undo();
    expect(state().room, original);
    expect(await saved(), original);
    expect(state().canUndo, isFalse);

    await editor().redo();
    await editor().redo();
    expect(state().room, edited);
    expect(await saved(), edited);
    expect(state().canRedo, isFalse);
  });

  test('a new edit after undo drops the undone steps', () async {
    await editor().edit((room) => setWallLength(room, 0, 5));
    await editor().undo();
    await editor().edit((room) => setWallLength(room, 0, 6));
    expect(state().canRedo, isFalse);
  });

  test('a refused edit changes nothing', () async {
    final before = state().room;
    await expectLater(
      editor().edit((room) => setWallLength(room, 0, 0.01)),
      throwsA(isA<EngineFailure>()),
    );
    expect(state().room, before);
    expect(state().canUndo, isFalse);
  });

  test('an edit that changes nothing is not an undo step', () async {
    await editor().edit((room) => room.copyWith());
    expect(state().canUndo, isFalse);
  });

  test('undo at the start and redo at the end do nothing', () async {
    await editor().undo();
    await editor().redo();
    expect(state().room, await saved());
  });

  test('quick edits are saved in order', () async {
    await Future.wait([
      for (var i = 0; i < 10; i++)
        editor().edit((room) => setWallLength(room, 0, 4 + i / 10)),
    ]);
    expect(await saved(), state().room);
    expect(state().room.corners[1].x, closeTo(4.9, 1e-9));
  });

  test('when saving fails the screen goes back to what is stored', () async {
    final before = state().room;
    await db.customStatement(
      "CREATE TRIGGER broken BEFORE UPDATE ON rooms BEGIN SELECT RAISE(ABORT, 'disk'); END",
    );
    await expectLater(
      editor().edit((room) => setWallLength(room, 0, 5)),
      throwsA(isA<Exception>()),
    );
    expect(state().room, before);
    expect(state().canUndo, isFalse);
  });

  test('a deleted project leaves an empty editor', () async {
    await ProjectRepository(db).delete(id);
    await pumpEventQueue();
    expect(container.read(roomEditorProvider(id)).value, isNull);
  });
}
