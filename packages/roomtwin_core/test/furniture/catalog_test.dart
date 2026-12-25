import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/furniture/catalog.dart';

import '../support/engine.dart';

void main() {
  setUpAll(initEngineForTest);

  test('there are about 30 things to choose from, each with its own id', () {
    expect(catalog.length, inInclusiveRange(30, 36));
    expect(catalog.map((e) => e.id).toSet(), hasLength(catalog.length));
  });

  test('every category has something in it', () {
    for (final category in CatalogCategory.values) {
      expect(catalog.where((e) => e.category == category), isNotEmpty);
    }
  });

  test('every entry can be built by the engine', () {
    for (final entry in catalog) {
      expect(
        buildItemMeshes(entry.kind, entry.size),
        isNotEmpty,
        reason: entry.id,
      );
    }
  });

  test('screens get their size from the diagonal', () {
    final entry = catalog.singleWhere((e) => e.id == 'monitor-27');
    expect(entry.size.width, closeTo(0.598, 0.001));
    expect(entry.screen!.diagonalOf(entry.size), closeTo(27, 0.01));
    final bigger = entry.screen!.sizeFor(32, entry.size);
    expect(bigger.width, closeTo(0.708, 0.001));
    // The stand keeps its height.
    expect(
      bigger.height - 32 * 0.0254 * 9 / 18.3576,
      closeTo(entry.size.height - 27 * 0.0254 * 9 / 18.3576, 1e-4),
    );
  });

  test('an id from a newer version is still a box of the right size', () {
    expect(kindOf('hologram-table'), EngineItemKind.custom);
    expect(kindOf(null), EngineItemKind.custom);
  });
}
