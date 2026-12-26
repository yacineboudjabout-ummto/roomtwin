import '../model/room.dart';
import 'generated/api/scan.dart' as rust;
import 'room_engine.dart';

export 'generated/api/outline.dart' show FloorPoint;
export 'generated/api/scan.dart'
    show
        DepthSnapshot,
        FoundRoom,
        FoundWall,
        RoomScan,
        ScanAim,
        ScanAnchor,
        ScanCamera,
        ScanCeiling,
        ScanHint,
        ScanMark,
        ScanPlane,
        ScanPoint,
        ScanRefusal,
        ScanReport,
        ScanTracking,
        ScanUpright,
        ScanView,
        findRoom;

/// The room of a finished scan. A typed ceiling height replaces a measured one.
/// Throws EngineFailure when the scan is not finished or gives no real room.
Room finishScan(rust.RoomScan scan, {double? typedCeiling}) => _measured(
  scan.finish(typedCeiling: typedCeiling),
  tier: ScanTier.cornerTapping,
  ceilingSource: typedCeiling == null
      ? MeasurementSource.tapped
      : MeasurementSource.typed,
);

/// The room found in depth images. Throws EngineFailure when its ceiling was
/// not seen and is not typed either.
Room finishFoundRoom(rust.FoundRoom found, {double? typedCeiling}) => _measured(
  rust.measureFoundRoom(found: found, typedCeiling: typedCeiling),
  tier: ScanTier.depth,
  ceilingSource: typedCeiling == null
      ? MeasurementSource.scanned
      : MeasurementSource.typed,
  guessedWalls: {
    for (final (index, wall) in found.walls.indexed)
      if (wall.guessed) index,
  },
);

Room _measured(
  rust.MeasuredRoom measured, {
  required ScanTier tier,
  required MeasurementSource ceilingSource,
  Set<int> guessedWalls = const {},
}) {
  return Room(
    corners: cornersOf(measured.room),
    cornerUncertainty: measured.cornerUncertainty,
    scaleUncertainty: measured.scaleUncertainty,
    ceilingHeight: Measurement(
      measured.room.ceilingHeight,
      uncertainty: measured.ceilingUncertainty,
      source: ceilingSource,
    ),
    openings: const [],
    scanTier: tier,
    guessedWalls: guessedWalls,
  );
}

/// Makes the whole room larger or smaller, so that [wall] has the length a tape
/// measure gave. Throws EngineFailure when that cannot be.
Room calibrateRoom(Room room, int wall, double length) {
  final isTyped = room.ceilingHeight.source == MeasurementSource.typed;
  final after = rust.calibrateRoom(
    measured: rust.MeasuredRoom(
      room: toEngineRoom(room),
      cornerUncertainty: room.cornerUncertainty,
      scaleUncertainty: room.scaleUncertainty,
      ceilingUncertainty: room.ceilingHeight.uncertainty,
    ),
    ceilingTyped: isTyped,
    wall: wall,
    length: length,
  );
  return Room(
    corners: cornersOf(after.room),
    cornerUncertainty: after.cornerUncertainty,
    scaleUncertainty: after.scaleUncertainty,
    ceilingHeight: isTyped
        ? room.ceilingHeight
        : Measurement(
            after.room.ceilingHeight,
            uncertainty: after.ceilingUncertainty,
            source: MeasurementSource.calibrated,
          ),
    openings: room.openings,
    scanTier: room.scanTier,
    // Every other length changed with it.
    typedWalls: {wall},
    guessedWalls: room.guessedWalls,
    heading: room.heading,
    latitude: room.latitude,
    longitude: room.longitude,
    cityId: room.cityId,
  );
}
