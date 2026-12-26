import 'package:flutter/foundation.dart';
import 'package:timezone/data/latest_10y.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

import 'cities.dart';

/// Time where the room is.
@immutable
class RoomClock {
  /// Without a [city], the clock of this phone.
  RoomClock(City? city) : _zone = city == null ? null : _find(city.zone);

  static bool _loaded = false;

  static tz.Location _find(String name) {
    if (!_loaded) {
      zones.initializeTimeZones();
      _loaded = true;
    }
    return tz.getLocation(name);
  }

  final tz.Location? _zone;

  DateTime _at(DateTime day, int minutes) {
    final zone = _zone;
    return zone == null
        ? DateTime(day.year, day.month, day.day, 0, minutes)
        : tz.TZDateTime(zone, day.year, day.month, day.day, 0, minutes);
  }

  /// Seconds since 1970 UTC, [minutes] after midnight on that day.
  double unixSeconds(DateTime day, int minutes) =>
      _at(day, 0).millisecondsSinceEpoch / 1000 + minutes * 60;

  /// 1440, except on days on which clocks change.
  int minutesIn(DateTime day) {
    final next = DateTime.utc(day.year, day.month, day.day + 1);
    return _at(next, 0).difference(_at(day, 0)).inMinutes;
  }

  /// What the clock shows [minutes] after midnight.
  ({int hour, int minute}) shown(DateTime day, int minutes) {
    final zone = _zone;
    final at = DateTime.fromMillisecondsSinceEpoch(
      (unixSeconds(day, minutes) * 1000).round(),
      isUtc: zone != null,
    );
    final there = zone == null ? at : tz.TZDateTime.from(at, zone);
    return (hour: there.hour, minute: there.minute);
  }

  /// The day and minutes of a moment.
  ({DateTime day, int minutes}) of(DateTime moment) {
    final zone = _zone;
    final there = zone == null
        ? moment.toLocal()
        : tz.TZDateTime.from(moment, zone);
    final day = DateTime.utc(there.year, there.month, there.day);
    return (day: day, minutes: moment.difference(_at(day, 0)).inMinutes);
  }
}
