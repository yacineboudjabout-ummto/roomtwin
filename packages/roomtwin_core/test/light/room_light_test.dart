import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/light_engine.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/light/lamps.dart';
import 'package:roomtwin_core/src/light/room_light.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../support/engine.dart';
import '../support/rooms.dart';

const lamp = Item(
  catalogId: 'lamp-floor',
  size: ItemSize(width: 0.4, depth: 0.4, height: 1.6),
  x: 1,
  z: 2,
);
const strip = Item(
  catalogId: 'led-strip',
  size: ItemSize(width: 2, depth: 0.01, height: 0.01),
  x: 2,
  y: 0.7,
  z: 1,
);

void main() {
  setUpAll(initEngineForTest);

  /// The window of [rectangularRoom] is in wall 1, at the top of the plan.
  Design design({List<Item> items = const [], bool hasWindow = true}) => Design(
    room: rectangularRoom(openings: [if (hasWindow) window()]),
    items: items,
  );

  /// In Algiers on the longest day, [hour] in UTC. [heading] in radians.
  EngineSky sky(int hour, {double heading = 3.14159}) => skyAt(
    unixSeconds: DateTime.utc(2026, 6, 21, hour).millisecondsSinceEpoch / 1000,
    latitude: 36.75,
    longitude: 3.06,
    heading: heading,
  );

  RoomLight light(Design design, EngineSky sky, {int limit = 8}) =>
      RoomLight.of(design, sky, lampLimit: limit);

  test('the sun shines from where it stands', () {
    final noon = light(design(), sky(12));
    final down = noon.sun!.direction;
    expect(down.y, lessThan(-0.9));
    expect(down.length, closeTo(1, 1e-9));
    // The top of the plan faces south, so light comes from there.
    expect(down.z, greaterThan(0));
    expect(light(design(), sky(0)).sun, isNull);
  });

  test('a room is bright by day, dim at night, and brighter with a lamp', () {
    final noon = light(design(), sky(12));
    final night = light(design(), sky(0));
    final lamplight = light(design(items: [lamp]), sky(0));
    expect(noon.ambient.lux, inInclusiveRange(100, 3000));
    expect(night.ambient.lux, lessThan(1));
    expect(lamplight.ambient.lux, inInclusiveRange(5, 60));
    // Shown brightness: more light than exposure looks brighter. Lamps also
    // shine on the 63 square metres of floor, walls and ceiling directly.
    double shown(RoomLight l) {
      final direct = l.lamps.fold(0.0, (sum, lamp) => sum + lamp.lumens) / 63;
      return (l.ambient.lux + direct) / l.exposure;
    }

    expect(shown(night), lessThan(shown(lamplight)));
    expect(shown(night), lessThan(shown(noon)));
  });

  test('without a window no daylight gets in', () {
    final closed = light(design(hasWindow: false), sky(12));
    expect(closed.ambient.lux, lessThan(1));
  });

  test('sun on the window side brightens the room more than on the back', () {
    final facing = light(design(), sky(15, heading: 4.7));
    final behind = light(design(), sky(15, heading: 1.6));
    expect(facing.ambient.lux, greaterThan(behind.ambient.lux * 1.5));
  });

  group('lamps', () {
    test('stand where their item stands', () {
      final found = lampsOf(lamp, stripParts: 4).single;
      expect(found.position.x, 1);
      expect(found.position.y, inInclusiveRange(1.2, 1.6));
      expect(found.lumens, 1000);
      expect(found.color.red, greaterThan(found.color.blue));
    });

    test('a strip becomes a row that follows its turn', () {
      final row = lampsOf(strip.copyWith(rotation: 1.5707963), stripParts: 4);
      expect(row, hasLength(4));
      for (final part in row) {
        expect(part.position.x, closeTo(2, 1e-6));
      }
      // The same corner as the engine: turning is counter-clockwise from above.
      final ends = [row.first.position.z, row.last.position.z];
      expect(ends, [closeTo(1.75, 1e-6), closeTo(0.25, 1e-6)]);
      expect(row.fold(0.0, (sum, l) => sum + l.lumens), closeTo(800, 1e-9));
    });

    test('can be off, coloured, warm or cold', () {
      const off = ItemLight(lumens: 500, kelvin: 3000, isOn: false);
      expect(lampsOf(lamp.copyWith(light: off), stripParts: 1), isEmpty);
      const blue = ItemLight(lumens: 500, kelvin: 3000, color: 0xFF0000FF);
      final shown = lampsOf(lamp.copyWith(light: blue), stripParts: 1).single;
      expect(shown.color, (red: 0.0, green: 0.0, blue: 1.0));
      expect(kelvinColor(2700).b, lessThan(0.7));
      expect(kelvinColor(6500).b, greaterThan(0.95));
    });

    test('too many are reduced, the strongest stay', () {
      final many = [strip, strip, lamp];
      expect(lampsIn(many, limit: 9), hasLength(9));
      expect(lampsIn(many, limit: 5), hasLength(5));
      final two = lampsIn(many, limit: 2);
      expect(two, hasLength(2));
      expect(two.first.lumens, 1000);
    });

    test('other furniture gives no light', () {
      const desk = Item(
        catalogId: 'desk-140',
        size: ItemSize(width: 1, depth: 1, height: 1),
      );
      expect(lightOf(desk), isNull);
      expect(Vector3.zero().length, 0);
    });
  });

  test('glare needs a place and a direction', () {
    const screen = Item(
      catalogId: 'monitor-27',
      size: ItemSize(width: 0.6, depth: 0.2, height: 0.48),
      x: 2,
      y: 0.74,
      z: 1.4,
      rotation: 3.14159,
    );
    final open = Room(
      corners: rectangularRoom().corners,
      cornerUncertainty: 0,
      scaleUncertainty: 0,
      ceilingHeight: rectangularRoom().ceilingHeight,
      openings: [window()],
      scanTier: ScanTier.drawn,
    );
    List<EngineGlare> glare(Room room) => glareOnDay(
      Design(room: room, items: const [screen]),
      dayStarts: DateTime.utc(2026, 12, 21).millisecondsSinceEpoch / 1000,
      dayMinutes: 1440,
    );
    expect(glare(open), isEmpty);
    final placed = open.copyWith(
      heading: 3.14159,
      place: (latitude: 36.75, longitude: 3.06, cityId: null),
    );
    // It faces the window at the top of the plan, which faces south: low winter
    // sun reaches it around noon.
    final found = glare(placed);
    expect(found.map((g) => g.kind), contains(EngineGlareKind.directSun));
    expect(measureRoom(placed).walls, hasLength(4));
  });
}
