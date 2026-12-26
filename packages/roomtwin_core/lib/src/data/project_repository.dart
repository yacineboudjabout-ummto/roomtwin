import 'package:drift/drift.dart';

import '../model/design.dart';
import '../model/item.dart';
import '../model/room.dart';
import 'app_database.dart';

typedef ProjectSummary = ({int id, String name, bool isSample});

typedef ProjectDetail = ({int id, String name, bool isSample, Room room});

/// A furniture arrangement the user kept.
typedef SavedLayout = ({int id, String name, List<Item> items});

/// The project was deleted while it was still open.
class ProjectGone implements Exception {
  const ProjectGone();
}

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
    final query = _db.select(_db.projects)..where((p) => p.id.equals(id));
    // Read again in one transaction: the project may be deleted between this
    // event and the moment its room is loaded.
    return query.watchSingleOrNull().asyncMap(
      (_) => _db.transaction(() async {
        final project = await query.getSingleOrNull();
        final room = await _roomOf(id);
        if (project == null || room == null) return null;
        return (
          id: project.id,
          name: project.name,
          isSample: project.isSample,
          room: await _loadRoom(room),
        );
      }),
    );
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

  /// The room with the furniture of its first layout. Null when it is gone.
  Future<Design?> loadDesign(int projectId) => _db.transaction(() async {
    final room = await _roomOf(projectId);
    if (room == null) return null;
    final layout = await _layoutOf(room.id);
    return Design(
      room: await _loadRoom(room),
      items: layout == null ? const [] : await _loadItems(layout.id),
    );
  });

  /// Replaces the room and its furniture. Other layouts stay.
  Future<void> saveDesign(int projectId, Design design) =>
      _db.transaction(() async {
        final row = await _roomOf(projectId);
        if (row == null) throw const ProjectGone();
        final room = design.room;
        await (_db.update(_db.rooms)..where((r) => r.id.equals(row.id))).write(
          _roomColumns(projectId, room),
        );
        await (_db.delete(
          _db.roomCorners,
        )..where((c) => c.roomId.equals(row.id))).go();
        await (_db.delete(
          _db.openings,
        )..where((o) => o.roomId.equals(row.id))).go();
        await _insertParts(row.id, room);
        await _saveItems(row.id, design.items);
        await _touch(projectId, const ProjectsCompanion());
      });

  /// Arrangements the user kept, newest first. The furniture that stands in the
  /// room is not among them.
  Stream<List<SavedLayout>> watchLayouts(int projectId) => _db
      .select(_db.layouts)
      .join([innerJoin(_db.rooms, _db.rooms.id.equalsExp(_db.layouts.roomId))])
      .watch()
      .asyncMap(
        (_) => _db.transaction(() async {
          final room = await _roomOf(projectId);
          if (room == null) return const <SavedLayout>[];
          final rows =
              await (_db.select(_db.layouts)
                    ..where((l) => l.roomId.equals(room.id))
                    ..orderBy([(l) => OrderingTerm.asc(l.id)]))
                  .get();
          return [
            // The first one is what stands in the room.
            for (final row in rows.skip(1).toList().reversed)
              (id: row.id, name: row.name, items: await _loadItems(row.id)),
          ];
        }),
      );

  /// Keeps an arrangement beside the furniture in the room.
  Future<void> saveLayout(
    int projectId, {
    required String name,
    required List<Item> items,
  }) => _db.transaction(() async {
    final room = await _roomOf(projectId);
    if (room == null) throw const ProjectGone();
    // The first layout is what stands in the room, even if that is nothing.
    if (await _layoutOf(room.id) == null) await _addLayout(room.id, '');
    await _insertItems(await _addLayout(room.id, name), items);
  });

  Future<void> renameLayout(int id, String name) => (_db.update(
    _db.layouts,
  )..where((l) => l.id.equals(id))).write(LayoutsCompanion(name: Value(name)));

  Future<void> deleteLayout(int id) =>
      (_db.delete(_db.layouts)..where((l) => l.id.equals(id))).go();

  Future<int> _addLayout(int roomId, String name) => _db
      .into(_db.layouts)
      .insert(
        LayoutsCompanion.insert(
          roomId: roomId,
          name: name,
          createdAt: DateTime.now().toUtc(),
        ),
      );

  Future<RoomRow?> _roomOf(int projectId) => (_db.select(
    _db.rooms,
  )..where((r) => r.projectId.equals(projectId))).getSingleOrNull();

  Future<LayoutRow?> _layoutOf(int roomId) =>
      (_db.select(_db.layouts)
            ..where((l) => l.roomId.equals(roomId))
            ..orderBy([(l) => OrderingTerm.asc(l.id)])
            ..limit(1))
          .getSingleOrNull();

  Future<void> _saveItems(int roomId, List<Item> items) async {
    final known = (await _layoutOf(roomId))?.id;
    if (known == null && items.isEmpty) return;
    // It needs no name: only kept layouts are listed.
    final id = known ?? await _addLayout(roomId, '');
    await (_db.delete(_db.items)..where((i) => i.layoutId.equals(id))).go();
    await _insertItems(id, items);
  }

  Future<void> _insertItems(int id, List<Item> items) => _db.batch(
    (batch) => batch.insertAll(_db.items, [
      for (final item in items)
        ItemsCompanion.insert(
          layoutId: id,
          catalogId: Value(item.catalogId),
          customName: Value(item.customName),
          widthM: item.size.width,
          depthM: item.size.depth,
          heightM: item.size.height,
          xM: item.x,
          yM: item.y,
          zM: item.z,
          rotationRad: item.rotation,
          locked: Value(item.locked),
          lumens: Value(item.light?.lumens),
          kelvin: Value(item.light?.kelvin),
          lightColor: Value(item.light?.color),
          lightOn: Value(item.light?.isOn),
        ),
    ]),
  );

  Future<List<Item>> _loadItems(int layoutId) async {
    final rows =
        await (_db.select(_db.items)
              ..where((i) => i.layoutId.equals(layoutId))
              ..orderBy([(i) => OrderingTerm.asc(i.id)]))
            .get();
    return [
      for (final row in rows)
        Item(
          catalogId: row.catalogId,
          customName: row.customName,
          size: ItemSize(
            width: row.widthM,
            depth: row.depthM,
            height: row.heightM,
          ),
          x: row.xM,
          y: row.yM,
          z: row.zM,
          rotation: row.rotationRad,
          locked: row.locked,
          light: switch ((row.lumens, row.kelvin)) {
            (final lumens?, final kelvin?) => ItemLight(
              lumens: lumens,
              kelvin: kelvin,
              color: row.lightColor,
              isOn: row.lightOn ?? true,
            ),
            _ => null,
          },
        ),
    ];
  }

  Future<void> rename(int id, String name) =>
      _touch(id, ProjectsCompanion(name: Value(name)));

  Future<void> _touch(int id, ProjectsCompanion changes) =>
      (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(
        changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
      );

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
        .insert(_roomColumns(projectId, room));
    await _insertParts(roomId, room);
    return projectId;
  }

  RoomsCompanion _roomColumns(int projectId, Room room) =>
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
        cityId: Value(room.cityId),
      );

  Future<void> _insertParts(int roomId, Room room) => _db.batch((batch) {
    batch.insertAll(_db.roomCorners, [
      for (final (position, corner) in room.corners.indexed)
        RoomCornersCompanion.insert(
          roomId: roomId,
          position: position,
          xM: corner.x,
          zM: corner.z,
          wallTyped: Value(room.typedWalls.contains(position)),
          wallGuessed: Value(room.guessedWalls.contains(position)),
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
      typedWalls: {
        for (final (wall, c) in corners.indexed)
          if (c.wallTyped) wall,
      },
      guessedWalls: {
        for (final (wall, c) in corners.indexed)
          if (c.wallGuessed) wall,
      },
      heading: row.headingRad,
      latitude: row.latitude,
      longitude: row.longitude,
      cityId: row.cityId,
    );
  }
}
