import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';

import '../support/engine.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  Item desk({double width = 1.4}) => Item(
    catalogId: 'desk',
    size: ItemSize(width: width, depth: 0.7, height: 0.74),
  );
  Design room([List<Item> items = const []]) => Design(
    room: drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5),
    items: items,
  );

  test('adding, moving, turning, resizing and removing', () {
    final added = addItem(room(), desk());
    expect(added.found, isTrue);
    var design = added.design;
    expect(design.items.single.catalogId, 'desk');

    final placed = placeItem(design, 0, 2, 1.5, tolerance: 0.05);
    expect(placed.design.items.single.x, 2);
    design = turnItem(placed.design, 0, 1);
    expect(design.items.single.rotation, closeTo(1.5708, 1e-4));
    design = resizeItem(
      design,
      0,
      const ItemSize(width: 1.8, depth: 0.8, height: 0.74),
    );
    expect(design.items.single.size.width, 1.8);
    expect(removeItem(design, 0).items, isEmpty);
  });

  test('names, locks and ids survive an edit in Rust', () {
    final custom = Item(
      customName: 'Aquarium',
      size: const ItemSize(width: 1, depth: 0.4, height: 0.5),
      locked: true,
    );
    final design = addItem(room([custom]), desk()).design;
    expect(design.items.first.customName, 'Aquarium');
    expect(design.items.first.locked, isTrue);
  });

  test('the uncertainty of the room reaches the answer', () {
    final scanned = Design(
      room: rectangularRoom(openings: const []),
      items: [
        Item(
          catalogId: 'desk',
          size: const ItemSize(width: 4.1, depth: 0.7, height: 0.74),
          x: 2.1,
          z: 1.5,
        ),
      ],
    );
    final fit = checkFit(scanned, 0);
    // 1 cm corners, 3% scale over 4.2 m, 0.5 cm for the desk.
    expect(fit.uncertainty, closeTo(0.1269, 0.001));
    expect(fit.verdict, EngineVerdict.tight);
  });

  test('a door that opens inwards is protected', () {
    final design = Design(
      room: rectangularRoom(openings: [door]),
      items: [
        Item(
          customName: 'Box',
          size: const ItemSize(width: 0.4, depth: 0.4, height: 0.5),
          x: 3.5,
          z: 2.8,
        ),
      ],
    );
    expect(checkFit(design, 0).blocksDoor, 0);
    expect(checkDelivery(design, 0)!.verdict, EngineVerdict.fits);
  });

  test('an impossible size is refused with a reason', () {
    expect(
      () => addItem(room(), desk(width: 140)),
      throwsA(
        isA<EngineFailure>().having(
          (f) => f.problem,
          'problem',
          EngineProblem.itemSizeOutOfRange,
        ),
      ),
    );
  });
}
