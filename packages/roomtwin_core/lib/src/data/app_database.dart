// drift reads a column's own getter inside check(); it never actually recurses.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../model/room.dart';
import 'app_database.steps.dart';

part 'app_database.g.dart';

/// One saved room and its layouts, as listed on the first screen.
@DataClassName('ProjectRow')
class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  BoolColumn get isSample => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Lengths are metres and angles are radians.
@DataClassName('RoomRow')
class Rooms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().unique().references(
    Projects,
    #id,
    onDelete: KeyAction.cascade,
  )();
  RealColumn get cornerUncertaintyM => real()();
  RealColumn get scaleUncertainty => real()();
  RealColumn get ceilingHeightM => real()();
  RealColumn get ceilingUncertaintyM => real()();
  TextColumn get ceilingSource => textEnum<MeasurementSource>()();
  TextColumn get scanTier => textEnum<ScanTier>()();
  RealColumn get headingRad => real().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();

  /// See `cities.dart`. Null for a typed place.
  TextColumn get cityId => text().nullable()();
}

class RoomCorners extends Table {
  IntColumn get roomId =>
      integer().references(Rooms, #id, onDelete: KeyAction.cascade)();

  /// Order of the corner around the room.
  IntColumn get position => integer()();
  RealColumn get xM => real()();
  RealColumn get zM => real()();

  /// The wall from this corner to the next was measured with a tape.
  BoolColumn get wallTyped => boolean().withDefault(const Constant(false))();

  /// The camera did not see that wall well enough. Its place is a guess.
  BoolColumn get wallGuessed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {roomId, position};
}

@DataClassName('OpeningRow')
class Openings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get roomId =>
      integer().references(Rooms, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<OpeningKind>()();
  IntColumn get wallIndex => integer()();
  RealColumn get offsetM => real()();
  RealColumn get widthM => real().check(widthM.isBiggerThanValue(0))();
  RealColumn get heightM => real().check(heightM.isBiggerThanValue(0))();
  RealColumn get sillHeightM => real()();
  TextColumn get hinge => textEnum<HingeSide>().nullable()();
  TextColumn get swing => textEnum<DoorSwing>().nullable()();
}

/// A furniture arrangement. Scores are 0 to 100, null until calculated.
@DataClassName('LayoutRow')
class Layouts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get roomId =>
      integer().references(Rooms, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  RealColumn get ergonomicsScore => real().nullable()();
  RealColumn get movementScore => real().nullable()();
  RealColumn get lightScore => real().nullable()();
  RealColumn get airflowScore => real().nullable()();
  RealColumn get appearanceScore => real().nullable()();
}

/// A piece of furniture placed in a layout. A null catalog id means custom.
@DataClassName('ItemRow')
class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get layoutId =>
      integer().references(Layouts, #id, onDelete: KeyAction.cascade)();
  TextColumn get catalogId => text().nullable()();
  TextColumn get customName => text().nullable()();
  RealColumn get widthM => real().check(widthM.isBiggerThanValue(0))();
  RealColumn get depthM => real().check(depthM.isBiggerThanValue(0))();
  RealColumn get heightM => real().check(heightM.isBiggerThanValue(0))();
  RealColumn get xM => real()();
  RealColumn get yM => real()();
  RealColumn get zM => real()();
  RealColumn get rotationRad => real()();
  BoolColumn get locked => boolean().withDefault(const Constant(false))();

  /// Light of a lamp. All null until the user changes it.
  RealColumn get lumens => real().nullable()();
  RealColumn get kelvin => real().nullable()();
  IntColumn get lightColor => integer().nullable()();
  BoolColumn get lightOn => boolean().nullable()();
}

class PreferenceEntries extends Table {
  TextColumn get name => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {name};
}

@DriftDatabase(
  tables: [
    Projects,
    Rooms,
    RoomCorners,
    Openings,
    Layouts,
    Items,
    PreferenceEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.onDevice() : super(driftDatabase(name: 'roomtwin'));

  /// Raise this with every change to a table, then run
  /// `dart run drift_dev make-migrations`.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      from1To2: (m, schema) =>
          m.addColumn(schema.roomCorners, schema.roomCorners.wallTyped),
      from2To3: (m, schema) =>
          m.addColumn(schema.roomCorners, schema.roomCorners.wallGuessed),
      from3To4: (m, schema) async {
        await m.addColumn(schema.rooms, schema.rooms.cityId);
        await m.addColumn(schema.items, schema.items.lumens);
        await m.addColumn(schema.items, schema.items.kelvin);
        await m.addColumn(schema.items, schema.items.lightColor);
        await m.addColumn(schema.items, schema.items.lightOn);
      },
    ),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // A crash loses what is not on the disk yet. This mode waits for the disk
      // only once for each save, so that moment is shorter.
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );
}
