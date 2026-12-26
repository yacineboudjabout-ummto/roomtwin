import 'dart:math' as math;

import '../engine/light_engine.dart';
import '../model/design.dart';
import '../model/room.dart';
import 'cities.dart';
import 'compass.dart';
import 'room_clock.dart';

/// One day in a room that has a place and a direction.
class RoomDay {
  RoomDay._(this.room, this.day, this.clock) {
    // The sun's way across the sky, to find the times people know.
    var highest = -math.pi;
    for (var minutes = 0; minutes < length; minutes += 5) {
      final height = skyOf(minutes).elevation;
      if (height > highest) {
        highest = height;
        noon = minutes;
      }
      if (height > 0) {
        _sunrise ??= minutes;
        _sunset = minutes;
      }
    }
  }

  static bool isKnown(Room room) =>
      room.latitude != null && room.longitude != null && room.heading != null;

  /// Null until the room has a place and a direction.
  static RoomDay? of(Room room, DateTime day) => isKnown(room)
      ? RoomDay._(room, day, RoomClock(cityOf(room.cityId)))
      : null;

  final Room room;
  final DateTime day;
  final RoomClock clock;

  /// In minutes.
  late final int length = clock.minutesIn(day);

  /// When the sun is highest.
  int noon = 720;
  int? _sunrise;
  int? _sunset;

  /// An hour after sunrise. Fixed where the sun does not rise or set.
  int get morning => _isOrdinary ? _sunrise! + 60 : 8 * 60;

  /// Three quarters of an hour before sunset.
  int get evening => _isOrdinary ? _sunset! - 45 : 19 * 60;
  int get night => math.min(23 * 60, length - 1);

  bool get _isOrdinary {
    final (rise, set) = (_sunrise, _sunset);
    return rise != null && set != null && rise > 0 && set - rise > 180;
  }

  EngineSky skyOf(int minutes) => skyAt(
    unixSeconds: clock.unixSeconds(day, minutes),
    latitude: room.latitude!,
    longitude: room.longitude!,
    heading: room.heading!,
  );

  List<EngineGlare> glare(Design design) => glareOnDay(
    design,
    dayStarts: clock.unixSeconds(day, 0),
    dayMinutes: length,
  );
}

/// Now, where the room is.
RoomMoment nowIn(Room room) {
  final now = RoomClock(cityOf(room.cityId)).of(DateTime.now());
  return RoomMoment(now.day, now.minutes ~/ 5 * 5);
}

/// The compass direction, in radians, of someone who looks straight at [wall].
double wallFaces(Room room, int wall) =>
    _turn(room.heading! + _wallTurn(room, wall));

/// The heading of a room whose [wall] is in this compass direction, in radians.
double headingFrom(Room room, int wall, double facing) =>
    _turn(facing - _wallTurn(room, wall));

/// How far a wall is turned from the top of the plan.
double _wallTurn(Room room, int wall) {
  final a = room.corners[wall];
  final b = room.corners[(wall + 1) % room.corners.length];
  // Outwards from the room, as corners run counter-clockwise in (x, z).
  final (x, z) = (b.z - a.z, a.x - b.x);
  return math.atan2(x, -z);
}

double _turn(double angle) => angle % (2 * math.pi);
