import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/rooms.dart';

void main() {
  test('a measurement refuses values that cannot be true', () {
    Measurement make(double v, double u) =>
        Measurement(v, uncertainty: u, source: MeasurementSource.typed);
    expect(() => make(double.nan, 0), throwsArgumentError);
    expect(() => make(1, -0.1), throwsArgumentError);
    expect(() => make(1, double.infinity), throwsArgumentError);
    expect(make(2.5, 0.005).value, 2.5);
  });

  test('a room needs three corners', () {
    expect(
      () => rectangularRoom(corners: const [Corner(0, 0), Corner(1, 0)]),
      throwsArgumentError,
    );
  });

  test('an opening must sit on a wall that exists', () {
    expect(
      () => rectangularRoom(openings: [window(wallIndex: 4)]),
      throwsArgumentError,
    );
  });

  test('only doors have a hinge', () {
    expect(
      () => Opening(
        kind: OpeningKind.window,
        wallIndex: 0,
        offset: 1,
        width: 1,
        height: 1,
        sillHeight: 0.9,
        hinge: HingeSide.left,
        swing: DoorSwing.inward,
      ),
      throwsArgumentError,
    );
    expect(
      () => Opening(
        kind: OpeningKind.door,
        wallIndex: 0,
        offset: 1,
        width: 0.9,
        height: 2,
        sillHeight: 0,
      ),
      throwsArgumentError,
    );
  });
}
