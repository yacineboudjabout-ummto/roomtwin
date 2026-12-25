import 'package:drift/drift.dart';

import '../model/room.dart';
import 'app_database.dart';

typedef ProjectSummary = ({int id, String name, bool isSample});

typedef ProjectDetail = ({int id, String name, bool isSample, Room room});

/// Saves and loads rooms. Every write is one transaction, so a crash leaves
/// either the old state or the new one.
class ProjectRepository {
  ProjectRepository(this._db);

  final AppDatabase _db;

  Stream<List<ProjectSummary>> watchProjects() {
    final query = _db.select(_db.projects)
      ..orderBy([
        (p) => OrderingTerm.desc(p.createdAt),
        (p) => OrderingTerm.desc(p.id),
      ]);
    return query
        .map((p) => (id: p.id, name: p.name, isSample: p.isSample))
        .watch();
  }

  /// Emits null once the project is gone.
  Stream<ProjectDetail?> watchProject(int id) {
    final query = _db.select(_db.projects).join([
      innerJoin(_db.rooms, _db.rooms.projectId.equalsExp(_db.projects.id)),
    ])..where(_db.projects.id.equals(id));
    return query.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final project = row.readTable(_db.projects);
      return (
        id: project.id,
        name: project.name,
        isSample: project.isSample,
        room: await _loadRoom(row.readTable(_db.rooms)),
      );
    });
  }

  Future<int> create({required String name, required Room room}) =>
      _db.transaction(() => _insert(name: name, room: room, isSample: false));

  /// Returns the existing sample if there is one.
  Future<int> openSample({required String name, required Room room}) =>
      _db.transaction(() async {
        final existing =
            await (_db.select(_db.projects)
                  ..where((p) => p.isSample)
                  ..limit(1))
                .getSingleOrNull();
        return existing?.id ??
            await _insert(name: name, room: room, isSample: true);
      });

  Future<void> delete(int id) =>
      (_db.delete(_db.projects)..where((p) => p.id.equals(id))).go();

  Future<int> _insert({
    required String name,
    required Room room,
    required bool isSample,
  }) async {
    final now = DateTime.now().toUtc();
    final projectId = await _db
        .into(_db.projects)
        .insert(
          ProjectsCompanion.insert(
            name: name,
            isSample: Value(isSample),
            createdAt: now,
            updatedAt: now,
          ),
        );
    final roomId = await _db
        .into(_db.rooms)
        .insert(
          RoomsCompanion.insert(
            projectId: projectId,
            cornerUncertaintyM: room.cornerUncertainty,
            scaleUncertainty: room.scaleUncertainty,
            ceilingHeightM: room.ceilingHeight.value,
            ceilingUncertaintyM: room.ceilingHeight.uncertainty,
            ceilingSource: room.ceilingHeight.source,
            scanTier: room.scanTier,
            headingRad: Value(room.heading),
            latitude: Value(room.latitude),
            longitude: Value(room.longitude),
          ),
        );
    await _db.batch((batch) {
      batch.insertAll(_db.roomCorners, [
        for (final (position, corner) in room.corners.indexed)
          RoomCornersCompanion.insert(
            roomId: roomId,
            position: position,
            xM: corner.x,
            zM: corner.z,
          ),
      ]);
      batch.insertAll(_db.openings, [
        for (final o in room.openings)
          OpeningsCompanion.insert(
            roomId: roomId,
            kind: o.kind,
            wallIndex: o.wallIndex,
            offsetM: o.offset,
            widthM: o.width,
            heightM: o.height,
            sillHeightM: o.sillHeight,
            hinge: Value(o.hinge),
            swing: Value(o.swing),
          ),
      ]);
    });
    return projectId;
  }

  Future<Room> _loadRoom(RoomRow row) async {
    final corners =
        await (_db.select(_db.roomCorners)
              ..where((c) => c.roomId.equals(row.id))
              ..orderBy([(c) => OrderingTerm.asc(c.position)]))
            .get();
    final openings =
        await (_db.select(_db.openings)
              ..where((o) => o.roomId.equals(row.id))
              ..orderBy([(o) => OrderingTerm.asc(o.id)]))
            .get();
    return Room(
      corners: [for (final c in corners) Corner(c.xM, c.zM)],
      cornerUncertainty: row.cornerUncertaintyM,
      scaleUncertainty: row.scaleUncertainty,
      ceilingHeight: Measurement(
        row.ceilingHeightM,
        uncertainty: row.ceilingUncertaintyM,
        source: row.ceilingSource,
      ),
      openings: [
        for (final o in openings)
          Opening(
            kind: o.kind,
            wallIndex: o.wallIndex,
            offset: o.offsetM,
            width: o.widthM,
            height: o.heightM,
            sillHeight: o.sillHeightM,
            hinge: o.hinge,
            swing: o.swing,
          ),
      ],
      scanTier: row.scanTier,
      heading: row.headingRad,
      latitude: row.latitude,
      longitude: row.longitude,
    );
  }
}
