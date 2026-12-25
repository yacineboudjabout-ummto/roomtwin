import '../../model/room.dart';

/// A bedroom that lets people try the app before measuring their own.
Room sampleRoom() => Room(
  corners: const [
    Corner(0, 0),
    Corner(4.2, 0),
    Corner(4.2, 3.1),
    Corner(0, 3.1),
  ],
  cornerUncertainty: 0.01,
  scaleUncertainty: 0,
  ceilingHeight: Measurement(
    2.5,
    uncertainty: 0.01,
    source: MeasurementSource.typed,
  ),
  openings: [
    Opening(
      kind: OpeningKind.window,
      wallIndex: 0,
      offset: 1.2,
      width: 1.6,
      height: 1.2,
      sillHeight: 0.9,
    ),
    Opening(
      kind: OpeningKind.door,
      wallIndex: 2,
      offset: 3,
      width: 0.9,
      height: 2.05,
      sillHeight: 0,
      hinge: HingeSide.left,
      swing: DoorSwing.inward,
    ),
  ],
  scanTier: ScanTier.drawn,
);
