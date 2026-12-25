import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_target.dart';
import 'package:roomtwin_core/src/plan/plan_viewport.dart';

import '../support/rooms.dart';

void main() {
  const size = Size(360, 500);
  final room = rectangularRoom();
  final view = PlanViewport.fit(room.corners, size, padding: 60);

  test('the whole room fits, centred', () {
    final a = view.toScreen(const Corner(0, 0));
    final c = view.toScreen(const Corner(4.2, 3.1));
    expect(a.dx, closeTo(60, 1e-6));
    expect(c.dx, closeTo(300, 1e-6));
    expect((a.dy + c.dy) / 2, closeTo(250, 1e-6));
  });

  test('a point on screen maps back to the same place in the room', () {
    final back = view.toRoom(view.toScreen(const Corner(1.3, 2.2)));
    expect(back.x, closeTo(1.3, 1e-9));
    expect(back.z, closeTo(2.2, 1e-9));
  });

  test('zooming keeps the point under the fingers in place', () {
    const focus = Offset(100, 200);
    final before = view.toRoom(focus);
    final after = view.zoomed(2, focus).toRoom(focus);
    expect(after.x, closeTo(before.x, 1e-9));
    expect(after.z, closeTo(before.z, 1e-9));
  });

  test('zoom has limits, so the plan cannot be lost', () {
    expect(view.zoomed(1e9, Offset.zero).scale, lessThanOrEqualTo(2000));
    expect(view.zoomed(1e-9, Offset.zero).scale, greaterThanOrEqualTo(4));
  });

  group('touching', () {
    PlanTarget? touch(Offset at) => findTarget(room, view, at);
    Offset screen(double x, double z) => view.toScreen(Corner(x, z));

    test('a corner wins over its walls', () {
      expect(
        touch(screen(4.2, 0) + const Offset(-10, 8)),
        const CornerTarget(1),
      );
    });

    test('a wall reacts on both sides of its line', () {
      expect(
        touch(screen(4.2, 1.5) + const Offset(18, 0)),
        const WallTarget(1),
      );
      expect(
        touch(screen(4.2, 1.5) - const Offset(18, 0)),
        const WallTarget(1),
      );
    });

    test('a window wins over the wall it is in', () {
      expect(touch(screen(2, 0)), const OpeningTarget(0));
    });

    test('the middle of the floor is nothing', () {
      expect(touch(screen(2.1, 1.5)), isNull);
    });
  });
}
