import 'package:flutter/foundation.dart';

/// The compass of the phone. Indoors it is easily wrong by 20 degrees or more,
/// so the user can always correct it.
abstract interface class Compass {
  /// Where the top of the phone points, in degrees clockwise from true north,
  /// several times a second. Empty when the phone has no compass. The place
  /// corrects for the difference between true and magnetic north.
  Stream<double> readings({double? latitude, double? longitude});
}

/// For phones and systems without one.
class NoCompass implements Compass {
  const NoCompass();

  @override
  Stream<double> readings({double? latitude, double? longitude}) =>
      const Stream.empty();
}

/// A day and a time in a room, in minutes since midnight.
@immutable
class RoomMoment {
  const RoomMoment(this.day, this.minutes);

  final DateTime day;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is RoomMoment && other.day == day && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(day, minutes);
}
