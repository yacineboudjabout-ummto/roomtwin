import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/app_database.dart';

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
}
