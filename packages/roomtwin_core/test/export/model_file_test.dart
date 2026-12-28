import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/export/model_file.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/rendering/linear_color.dart';
import 'package:roomtwin_core/src/theme/tokens.dart';

import '../support/engine.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

/// The readable part of a binary glTF file.
Map<String, Object?> _document(Uint8List file) {
  expect(ascii.decode(file.sublist(0, 4)), 'glTF');
  final data = ByteData.sublistView(file);
  expect(data.getUint32(8, Endian.little), file.length);
  final length = data.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(file.sublist(20, 20 + length)))
      as Map<String, Object?>;
}

void main() {
  setUpAll(initEngineForTest);

  test('holds the room, and furniture under its own names', () async {
    final design = Design(room: rectangularRoom(), items: messyItems);
    final names = ['سرير', 'Bureau', 'Chair', 'Screen', 'Wardrobe'];
    final file = _document(await buildModelFile(design, names));
    final nodes = (file['nodes']! as List).cast<Map<String, Object?>>();
    expect(nodes.map((n) => n['name']), [
      'Floor',
      'Walls',
      'Wall base',
      ...names,
      'Room',
    ]);
    expect(nodes[4]['translation'], [3.2, 0.0, 2.5]);
  });

  test('uses the same colours as the 3D view, in linear values', () async {
    final design = Design(room: rectangularRoom(), items: messyItems);
    final file = _document(
      await buildModelFile(design, [for (final _ in messyItems) 'x']),
    );
    final materials = (file['materials']! as List).cast<Map<String, Object?>>();
    List<double> color(int index) =>
        ((materials[index]['pbrMetallicRoughness']! as Map)['baseColorFactor']!
                as List)
            .cast<num>()
            .map((v) => v.toDouble())
            .toList();
    const tokens = RoomTwinTokens.light;
    for (final (index, expected) in [
      tokens.sceneFloor,
      tokens.sceneWall,
      tokens.ink,
      tokens.itemFrame,
      tokens.itemSurface,
      tokens.itemSoft,
      tokens.itemScreen,
      tokens.itemLeaf,
      tokens.itemGlow,
    ].indexed) {
      final linear = expected.linear;
      expect(color(index)[0], closeTo(linear.red, 1e-4), reason: '$index');
      expect(color(index)[1], closeTo(linear.green, 1e-4), reason: '$index');
      expect(color(index)[2], closeTo(linear.blue, 1e-4), reason: '$index');
    }
  });

  test('a room that cannot exist gives no file', () {
    expect(
      () => buildModelFile(Design(room: flatRoom()), const []),
      throwsA(isA<EngineFailure>()),
    );
  });
}
