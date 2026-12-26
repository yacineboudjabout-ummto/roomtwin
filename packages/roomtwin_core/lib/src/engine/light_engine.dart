import 'dart:typed_data';

import '../model/design.dart';
import '../model/room.dart';
import 'furniture_engine.dart' show toEngineItems;
import 'generated/api/light.dart' as rust;
import 'room_engine.dart';

export 'generated/api/light.dart' show EngineGlare, EngineGlareKind, EngineSky;

/// The sun and a clear sky at one moment. Angles are in degrees for the place
/// and radians for [heading], the compass direction of the top of the plan.
/// Throws EngineFailure when there is no such place.
rust.EngineSky skyAt({
  required double unixSeconds,
  required double latitude,
  required double longitude,
  required double heading,
}) => rust.skyAt(
  unixSeconds: unixSeconds,
  place: rust.EnginePlace(latitude: latitude, longitude: longitude),
  heading: heading,
);

/// When light disturbs the screens of a room on one day, in minutes since
/// midnight. Empty until the room has a place and a direction.
List<rust.EngineGlare> glareOnDay(
  Design design, {
  required double dayStarts,
  required int dayMinutes,
}) {
  final room = design.room;
  final (latitude, longitude, heading) = (
    room.latitude,
    room.longitude,
    room.heading,
  );
  if (latitude == null || longitude == null || heading == null) return const [];
  return rust.glareOnDay(
    room: toEngineRoom(room),
    windows: Uint32List.fromList([
      for (final (index, opening) in room.openings.indexed)
        if (opening.kind == OpeningKind.window) index,
    ]),
    items: toEngineItems(design.items),
    heading: heading,
    place: rust.EnginePlace(latitude: latitude, longitude: longitude),
    dayStarts: dayStarts,
    dayMinutes: dayMinutes,
  );
}
