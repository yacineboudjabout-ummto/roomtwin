import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/light_engine.dart';
import 'package:roomtwin_core/src/light/cities.dart';
import 'package:roomtwin_core/src/light/room_clock.dart';

import '../support/engine.dart';

void main() {
  setUpAll(initEngineForTest);

  final summer = DateTime.utc(2026, 6, 21);

  test('noon is worked out in the time zone of the city', () {
    double utcHour(String id) {
      final at = RoomClock(cityOf(id)).unixSeconds(summer, 12 * 60);
      return at % 86400 / 3600;
    }

    expect(utcHour('algiers'), 11);
    // Summer time, two hours ahead.
    expect(utcHour('paris'), 10);
    expect(utcHour('tokyo'), 3);
  });

  test('days on which clocks change are shorter and longer', () {
    final paris = RoomClock(cityOf('paris'));
    expect(paris.minutesIn(summer), 1440);
    expect(paris.minutesIn(DateTime.utc(2026, 3, 29)), 1380);
    expect(paris.minutesIn(DateTime.utc(2026, 10, 25)), 1500);
    // Half past two did not happen: four hours after midnight, it is five.
    expect(paris.shown(DateTime.utc(2026, 3, 29), 240), (hour: 5, minute: 0));
  });

  test('a moment becomes a day and minutes there', () {
    final moment = DateTime.utc(2026, 6, 21, 22, 30);
    final (:day, :minutes) = RoomClock(cityOf('tokyo')).of(moment);
    expect(day, DateTime.utc(2026, 6, 22));
    expect(minutes, 7 * 60 + 30);
  });

  test('every city has a place, a zone and a name that fit together', () {
    expect(cities.map((c) => c.id).toSet(), hasLength(cities.length));
    for (final city in cities) {
      // The sun is highest near noon. A wrong longitude or zone moves that.
      final clock = RoomClock(city);
      var best = (minutes: 0, elevation: -9.0);
      for (var minutes = 0; minutes < 1440; minutes += 10) {
        final sky = skyAt(
          unixSeconds: clock.unixSeconds(summer, minutes),
          latitude: city.latitude,
          longitude: city.longitude,
          heading: 0,
        );
        if (sky.elevation > best.elevation) {
          best = (minutes: minutes, elevation: sky.elevation);
        }
      }
      expect(
        best.minutes,
        inInclusiveRange(11 * 60, 14 * 60 + 30),
        reason: city.id,
      );
      expect(city.ar, matches(RegExp('[\u0600-\u06ff]')), reason: city.id);
    }
  });

  test('cities are found in any language and without accents', () {
    List<String> find(String text) => [
      for (final city in cities)
        if (city.matches(text)) city.id,
    ];
    expect(find('alger'), ['algiers']);
    expect(find('الجزائر'), ['algiers']);
    expect(find('setif'), ['setif']);
    expect(find('Sétif'), ['setif']);
    expect(find('sao'), ['sao-paulo']);
  });
}
