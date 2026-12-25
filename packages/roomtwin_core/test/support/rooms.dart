import 'package:roomtwin_core/src/model/room.dart';

Opening window({int wallIndex = 0}) => Opening(
  kind: OpeningKind.window,
  wallIndex: wallIndex,
  offset: 1.2,
  width: 1.6,
  height: 1.2,
  sillHeight: 0.9,
);

final door = Opening(
  kind: OpeningKind.door,
  wallIndex: 2,
  offset: 0.3,
  width: 0.9,
  height: 2.05,
  sillHeight: 0,
  hinge: HingeSide.left,
  swing: DoorSwing.inward,
);

Room rectangularRoom({List<Corner>? corners, List<Opening>? openings}) => Room(
  corners:
      corners ??
      const [Corner(0, 0), Corner(4.2, 0), Corner(4.2, 3.1), Corner(0, 3.1)],
  cornerUncertainty: 0.01,
  scaleUncertainty: 0.03,
  ceilingHeight: Measurement(
    2.5,
    uncertainty: 0.02,
    source: MeasurementSource.tapped,
  ),
  openings: openings ?? [window(), door],
  scanTier: ScanTier.cornerTapping,
  heading: 1.25,
);

/// Three corners on one line. It can be stored, but has no floor.
Room flatRoom() => rectangularRoom(
  corners: const [Corner(0, 0), Corner(1, 1), Corner(2, 2)],
  openings: const [],
);
