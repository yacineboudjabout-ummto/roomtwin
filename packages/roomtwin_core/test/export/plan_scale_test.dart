import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/export/plan_scale.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

import '../support/rooms.dart';

PlanScale _fit(double width, double depth, [LengthUnit? unit]) => PlanScale.fit(
  Size(width, depth),
  unit: unit ?? LengthUnit.centimetres,
  padding: 40,
  taken: const Size(72, 180),
);

Opening _door(DoorSwing swing) => Opening(
  kind: OpeningKind.door,
  wallIndex: 0,
  offset: 1,
  width: 0.9,
  height: 2,
  sillHeight: 0,
  hinge: HingeSide.left,
  swing: swing,
);

void main() {
  test('small rooms are drawn large, and large rooms still fit', () {
    expect(_fit(2, 2).ratio, 20);
    expect(_fit(3.6, 3).ratio, 25);
    // A common bedroom fills an upright page.
    expect(_fit(4.2, 3.1).ratio, 30);
    expect(_fit(4.2, 3.1).page.aspectRatio, lessThan(1));
    expect(_fit(6, 5).ratio, 40);
    expect(_fit(49, 49).ratio, 500);
  });

  test('the paper is turned only when that helps', () {
    expect(_fit(2, 2).page.aspectRatio, lessThan(1));
    // 5.8 m at 1:25 is wider than upright A4.
    final wide = _fit(5.8, 2.5);
    expect(wide.ratio, 25);
    expect(wide.page.aspectRatio, greaterThan(1));
  });

  test('inches get their own paper and scales', () {
    final scale = _fit(4, 3, LengthUnit.inches);
    expect(scale.ratio, 32);
    expect(scale.page, const Size(612, 792));
  });

  test('a metre is as long on paper as the scale says', () {
    const scale = PlanScale(25, Size(1, 1));
    // 4 cm.
    expect(scale.pointsPerMetreOfRoom / 72 * 2.54, closeTo(4, 1e-9));
  });

  test('doors that open outwards need space, others do not', () {
    Rect bounds(DoorSwing swing) =>
        planBounds(Design(room: rectangularRoom(openings: [_door(swing)])));
    expect(bounds(DoorSwing.inward), const Rect.fromLTRB(0, 0, 4.2, 3.1));
    final outward = bounds(DoorSwing.outward);
    expect(outward.top, closeTo(-0.9, 1e-9));
    expect(outward.bottom, 3.1);
  });

  test('turned furniture that sticks out of the room is not cut off', () {
    final bounds = planBounds(
      Design(
        room: rectangularRoom(openings: const []),
        items: const [
          Item(
            size: ItemSize(width: 2, depth: 0.5, height: 1),
            x: 4.2,
            z: 1,
            rotation: 0.5235987755982988,
          ),
        ],
      ),
    );
    // Half the width times cos 30° and half the depth times sin 30°.
    expect(bounds.right, closeTo(4.2 + 0.8660254 + 0.125, 1e-6));
  });
}
