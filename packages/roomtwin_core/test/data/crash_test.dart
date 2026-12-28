import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/model/design.dart';

import '../support/layouts.dart';
import '../support/rooms.dart';

/// Copies what is on the disk while the app still runs, as after a crash.
void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('roomtwin'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<Design?> afterCrash(int id) async {
    final copy = Directory('${folder.path}/copy')..createSync();
    for (final file in folder.listSync().whereType<File>()) {
      file.copySync('${copy.path}/${file.uri.pathSegments.last}');
    }
    final db = AppDatabase(NativeDatabase(File('${copy.path}/rooms')));
    final found = await ProjectRepository(db).loadDesign(id);
    await db.close();
    copy.deleteSync(recursive: true);
    return found;
  }

  test('every finished save is on the disk, without closing the app', () async {
    final db = AppDatabase(NativeDatabase(File('${folder.path}/rooms')));
    final repository = ProjectRepository(db);
    final room = rectangularRoom();
    final id = await repository.create(name: 'Room', room: room);
    for (var step = 0; step < 5; step++) {
      final design = Design(
        room: room,
        items: [
          for (final item in messyItems) item.copyWith(x: item.x + step / 100),
        ],
      );
      await repository.saveDesign(id, design);
      expect(await afterCrash(id), design, reason: 'step $step');
    }
    await db.close();
  });

  test('saving waits for the disk once, not several times', () async {
    final db = AppDatabase(NativeDatabase(File('${folder.path}/rooms')));
    final mode = await db.customSelect('PRAGMA journal_mode').getSingle();
    expect(mode.read<String>('journal_mode'), 'wal');
    // 2 is FULL: a save also survives a phone that loses its power.
    final sync = await db.customSelect('PRAGMA synchronous').getSingle();
    expect(sync.read<int>('synchronous'), 2);
    await db.close();
  });
}
