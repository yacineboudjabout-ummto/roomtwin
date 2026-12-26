import '../model/room.dart';
import 'generated/api/scan.dart' as rust;
import 'room_engine.dart';

export 'generated/api/scan.dart'
    show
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
        ScanView;

/// The room of a finished scan. A typed ceiling height replaces a measured one.
/// Throws EngineFailure when the scan is not finished or gives no real room.
Room finishScan(rust.RoomScan scan, {double? typedCeiling}) {
  final measured = scan.finish(typedCeiling: typedCeiling);
  return Room(
    corners: cornersOf(measured.room),
    cornerUncertainty: measured.cornerUncertainty,
    scaleUncertainty: measured.scaleUncertainty,
    ceilingHeight: Measurement(
      measured.room.ceilingHeight,
      uncertainty: measured.ceilingUncertainty,
      source: typedCeiling == null
          ? MeasurementSource.tapped
          : MeasurementSource.typed,
    ),
    openings: const [],
    scanTier: ScanTier.cornerTapping,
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
    heading: room.heading,
    latitude: room.latitude,
    longitude: room.longitude,
  );
}
