import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/light/room_day.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/engine.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  Room placed(double latitude, double longitude, String? city) =>
      rectangularRoom().copyWith(
        heading: 0,
        place: (latitude: latitude, longitude: longitude, cityId: city),
      );

  test('the quick times follow the sun', () {
    final day = RoomDay.of(
      placed(36.75, 3.06, 'algiers'),
      DateTime.utc(2026, 6, 21),
    )!;
    // In Algiers on 21 June the sun rises at about 5:30 and sets at about 20:10.
    expect(day.morning, closeTo(5 * 60 + 29 + 60, 10));
    expect(day.evening, closeTo(20 * 60 + 10 - 45, 10));
    expect(day.noon, closeTo(12 * 60 + 50, 10));
    expect(day.skyOf(day.night).elevation, lessThan(0));
  });

  test('a day without sunrise still has a morning and an evening', () {
    for (final month in [6, 12]) {
      final day = RoomDay.of(
        placed(78.2, 15.6, null),
        DateTime.utc(2026, month, 21),
      )!;
      expect(day.morning, 8 * 60);
      expect(day.evening, 19 * 60);
    }
  });

  test('an unknown place has no day', () {
    final room = Room(
      corners: rectangularRoom().corners,
      cornerUncertainty: 0,
      scaleUncertainty: 0,
      ceilingHeight: rectangularRoom().ceilingHeight,
      openings: const [],
      scanTier: ScanTier.drawn,
    );
    expect(RoomDay.of(room, DateTime.utc(2026)), isNull);
  });

  test('looking at any wall gives the same direction of the room', () {
    final room = rectangularRoom().copyWith(heading: 0);
    // The top of the plan is north: wall 1 north, wall 2 east, and so on.
    for (final (wall, facing) in [0.0, 90.0, 180.0, 270.0].indexed) {
      expect(
        wallFaces(room, wall) * 180 / math.pi % 360,
        closeTo(facing, 1e-9),
      );
      final heading = headingFrom(room, wall, (facing + 30) * math.pi / 180);
      expect(heading * 180 / math.pi, closeTo(30, 1e-9));
    }
  });
}
