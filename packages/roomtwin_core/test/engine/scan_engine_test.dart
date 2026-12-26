import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/engine/scan_engine.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/engine.dart';
import '../support/rooms.dart';
import '../support/simulated_phone.dart';

/// Marks all corners of the bedroom and closes it.
RoomScan scanCorners(SimulatedPhone phone, {bool record = false}) {
  final scan = RoomScan(record: record);
  const corners = SimulatedPhone.bedroom;
  for (final corner in [...corners, corners.first]) {
    for (final frame in phone.atCorner(corner)) {
      scan.onReport(report: frame.report);
    }
    final mark = scan.mark();
    expect(mark.refusal, isNull);
    final anchor = mark.anchor;
    if (anchor != null) phone.anchors[anchor.id] = anchor;
  }
  return scan;
}

void main() {
  setUpAll(initEngineForTest);

  test('a scanned room has its true size and says how sure it is', () {
    final phone = SimulatedPhone();
    final scan = scanCorners(phone);
    for (final frame in phone.aboveCorner(SimulatedPhone.bedroom[1], 2.5)) {
      scan.onReport(report: frame.report);
    }
    expect(scan.mark().refusal, isNull);

    final room = finishScan(scan);
    expect(room.scanTier, ScanTier.cornerTapping);
    expect(room.ceilingHeight.value, closeTo(2.5, 1e-6));
    expect(room.ceilingHeight.source, MeasurementSource.tapped);
    final walls = measureRoom(room).walls;
    expect(walls[0].value, closeTo(4.2, 1e-6));
    expect(walls[1].value, closeTo(3.1, 1e-6));
    // 3% before calibration, and a little for the marks.
    expect(walls[0].uncertainty, inInclusiveRange(0.126, 0.14));
  });

  test('a typed ceiling height is used instead of a measured one', () {
    final room = finishScan(scanCorners(SimulatedPhone()), typedCeiling: 2.61);
    expect(
      room.ceilingHeight,
      Measurement(
        2.61,
        uncertainty: typedUncertainty,
        source: MeasurementSource.typed,
      ),
    );
  });

  test('an unfinished scan gives no room', () {
    expect(
      () => finishScan(RoomScan(record: false)),
      throwsA(
        isA<EngineFailure>().having(
          (f) => f.problem,
          'problem',
          EngineProblem.scanUnfinished,
        ),
      ),
    );
  });

  test('recordings are only made on request', () {
    expect(scanCorners(SimulatedPhone()).takeRecording(), isEmpty);
    final recording = scanCorners(
      SimulatedPhone(),
      record: true,
    ).takeRecording();
    expect('\n'.allMatches(recording).length, 1 + 5 * 15 + 5);
  });

  group('calibrating', () {
    test('one real wall corrects the room and its margins', () {
      final before = rectangularRoom();
      final after = calibrateRoom(before, 0, 4.0);
      final walls = measureRoom(after).walls;
      expect(walls[0].value, closeTo(4, 1e-9));
      expect(walls[1].value, closeTo(3.1 * 4 / 4.2, 1e-9));
      expect(walls[1].uncertainty, lessThan(0.02));
      expect(after.ceilingHeight.value, closeTo(2.5 * 4 / 4.2, 1e-9));
      expect(after.ceilingHeight.source, MeasurementSource.calibrated);
      expect(after.openings, before.openings);
      expect(after.heading, before.heading);
    });

    test('a typed ceiling height stays', () {
      final typed = rectangularRoom().copyWith(
        ceilingHeight: Measurement(
          2.61,
          uncertainty: typedUncertainty,
          source: MeasurementSource.typed,
        ),
      );
      expect(calibrateRoom(typed, 0, 4).ceilingHeight, typed.ceilingHeight);
    });

    test('an impossible length is refused', () {
      expect(
        () => calibrateRoom(rectangularRoom(), 0, 400),
        throwsA(isA<EngineFailure>()),
      );
    });
  });

  group('a room found in depth images', () {
    FoundRoom found({double? ceiling = 2.5}) => FoundRoom(
      walls: const [
        FoundWall(from: ScanPoint(x: 1, y: -1.4, z: 1), guessed: false),
        FoundWall(from: ScanPoint(x: 5, y: -1.4, z: 1), guessed: true),
        FoundWall(from: ScanPoint(x: 5, y: -1.4, z: 4), guessed: false),
        FoundWall(from: ScanPoint(x: 1, y: -1.4, z: 4), guessed: false),
      ],
      ceiling: ceiling,
      cornerUncertainty: 0.03,
      scaleUncertainty: 0.03,
    );

    test('remembers which walls were guessed', () {
      final room = finishFoundRoom(found());
      expect(room.scanTier, ScanTier.depth);
      expect(room.guessedWalls, {1});
      expect(room.corners[2].x, closeTo(4, 1e-9));
      expect(room.corners[2].z, closeTo(3, 1e-9));
      expect(room.ceilingHeight.source, MeasurementSource.scanned);
    });

    test('needs a ceiling height from somewhere', () {
      expect(
        () => finishFoundRoom(found(ceiling: null)),
        throwsA(isA<EngineFailure>()),
      );
      final room = finishFoundRoom(found(ceiling: null), typedCeiling: 2.6);
      expect(room.ceilingHeight.value, 2.6);
      expect(room.ceilingHeight.source, MeasurementSource.typed);
    });

    test('nothing seen yet is said in words, not guessed', () async {
      final phone = SimulatedPhone();
      final scan = RoomScan(record: false);
      expect(scan.snapshot(), isNull);
      for (final frame in phone.atCorner(SimulatedPhone.bedroom.first)) {
        scan.onReport(report: frame.report);
      }
      await expectLater(
        findRoom(snapshot: scan.snapshot()!),
        throwsA(
          isA<EngineFailure>().having(
            (f) => f.problem,
            'problem',
            EngineProblem.notEnoughSeen,
          ),
        ),
      );
    });
  });
}
