import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/model/item.dart';

const _size = ItemSize.new;

/// A bedroom where the desk blocks the door and faces the window.
final messyItems = [
  Item(
    catalogId: 'bed-double',
    size: _size(width: 1.6, depth: 2, height: 0.5),
    x: 3.3,
    z: 1.05,
  ),
  Item(
    catalogId: 'desk',
    size: _size(width: 1.2, depth: 0.6, height: 0.74),
    x: 3.2,
    z: 2.5,
  ),
  Item(
    catalogId: 'chair-office',
    size: _size(width: 0.6, depth: 0.6, height: 1.1),
    x: 0.9,
    z: 1.8,
  ),
  Item(
    catalogId: 'monitor-27',
    size: _size(width: 0.6, depth: 0.2, height: 0.48),
    x: 3.2,
    y: 0.74,
    z: 2.4,
  ),
  Item(
    catalogId: 'wardrobe',
    size: _size(width: 1, depth: 0.6, height: 2),
    x: 0.6,
    z: 0.5,
  ),
];

/// The engine works in real time, which the test clock knows nothing about.
Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 250; i++) {
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  fail('never appeared: $finder');
}
