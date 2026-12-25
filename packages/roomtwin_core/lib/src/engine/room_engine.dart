import '../model/room.dart';
import 'generated/api/outline.dart';
import 'generated/frb_generated.dart';

export 'generated/api/outline.dart'
    show EngineMeasured, OutlineFailure, OutlineProblem, OutlineReport;

/// Loads the Rust library. Call once before the first measurement.
Future<void> loadEngine() => EngineLibrary.init();

/// Wall lengths and floor area of [room]. Throws [OutlineFailure] when the
/// corners do not form a floor.
OutlineReport measureRoom(Room room) => measureOutline(
  corners: [for (final c in room.corners) FloorPoint(x: c.x, z: c.z)],
  cornerUncertaintyM: room.cornerUncertainty,
  scaleUncertainty: room.scaleUncertainty,
);
