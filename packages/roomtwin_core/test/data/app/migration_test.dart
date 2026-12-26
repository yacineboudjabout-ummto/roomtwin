import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/model/room.dart';

import 'generated/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUp(() => verifier = SchemaVerifier(GeneratedHelper()));

  // Upgrades from every released version to the current one. If this fails after
  // a table change, raise schemaVersion, run `dart run drift_dev
  // make-migrations`, and write the migration.
  for (final from in GeneratedHelper.versions) {
    test('a version $from database opens with the current schema', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    });
  }

  // Catches a table edited without raising schemaVersion, which would break
  // every installed copy of the app.
  test('a new database matches the saved schema of its version', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await verifier.migrateAndValidate(db, db.schemaVersion);
    await db.close();
  });

  test('the rooms of version 1 are kept', () async {
    final schema = await verifier.schemaAt(1);
    schema.rawDatabase.execute('''
      INSERT INTO projects (id, name, created_at, updated_at)
        VALUES (7, 'Old room', '2026-12-25T10:00:00Z', '2026-12-25T10:00:00Z');
      INSERT INTO rooms (id, project_id, corner_uncertainty_m, scale_uncertainty,
          ceiling_height_m, ceiling_uncertainty_m, ceiling_source, scan_tier)
        VALUES (3, 7, 0.0035, 0, 2.5, 0.005, 'typed', 'drawn');
      INSERT INTO room_corners (room_id, position, x_m, z_m)
        VALUES (3, 0, 0, 0), (3, 1, 4, 0), (3, 2, 4, 3), (3, 3, 0, 3);
    ''');
    final db = AppDatabase(schema.newConnection());
    final design = await ProjectRepository(db).loadDesign(7);
    expect(design!.room.corners[2], const Corner(4, 3));
    expect(design.room.typedWalls, isEmpty);
    expect(design.room.guessedWalls, isEmpty);
    await db.close();
  });
}
