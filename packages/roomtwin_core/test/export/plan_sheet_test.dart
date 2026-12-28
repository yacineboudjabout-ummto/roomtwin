import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/export/pdf.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

import '../support/engine.dart';
import '../support/fonts.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';
import '../support/sheets.dart';

/// The drawing commands of the first page.
List<String> _commands(Uint8List file) {
  final text = latin1.decode(file);
  final start = text.indexOf('stream\n') + 7;
  final end = text.indexOf('\nendstream', start);
  return latin1.decode(zlib.decode(file.sublist(start, end))).split('\n');
}

void main() {
  setUpAll(() async {
    await initEngineForTest();
    await loadAppFont();
  });

  for (final unit in LengthUnit.values) {
    testWidgets('walls are exactly to scale on paper in ${unit.name}', (
      tester,
    ) async {
      final sheet = sheetOf(
        Design(room: rectangularRoom(), items: messyItems),
        unit: unit,
      );
      final file = await tester.runAsync(
        () => buildPdf(
          sheet.pages,
          title: 'Bedroom',
          language: 'en',
          created: DateTime.utc(2026),
        ),
      );
      final commands = _commands(file!);
      // The first shape is the outline of the room.
      final first = commands.indexOf('h');
      final corners = [
        for (final line in commands.sublist(first - 4, first))
          Offset(
            double.parse(line.split(' ')[0]),
            double.parse(line.split(' ')[1]),
          ),
      ];
      final millimetres = [
        for (var i = 0; i < 4; i++)
          (corners[(i + 1) % 4] - corners[i]).distance / 72 * 25.4,
      ];
      final ratio = sheet.scale.ratio;
      for (final (index, metres) in [4.2, 3.1, 4.2, 3.1].indexed) {
        expect(
          millimetres[index],
          closeTo(metres * 1000 / ratio, 0.01),
          reason: 'wall $index at 1:$ratio',
        );
      }
    });
  }

  for (final (unit, metres) in [
    (LengthUnit.centimetres, 1.0),
    (LengthUnit.inches, 48 * 0.0254),
  ]) {
    testWidgets('the scale bar tells the truth in ${unit.name}', (
      tester,
    ) async {
      final sheet = sheetOf(Design(room: rectangularRoom()), unit: unit);
      final file = await tester.runAsync(
        () => buildPdf(
          sheet.pages,
          title: 'Bedroom',
          language: 'en',
          created: DateTime.utc(2026),
        ),
      );
      // Its parts are the only boxes 5 points high.
      final parts = {
        for (final line in _commands(file!))
          if (line.split(' ') case [final x, _, final w, '5', 're'])
            double.parse(x): double.parse(w),
      };
      expect(parts, hasLength(4));
      final onPaper = parts.values.reduce((a, b) => a + b) / 72 * 0.0254;
      // The last number beside the bar.
      expect(onPaper * sheet.scale.ratio, closeTo(metres, 0.001));
    });
  }

  test('long lists continue on more pages', () {
    final design = Design(
      room: rectangularRoom(),
      items: [for (var i = 0; i < 60; i++) messyItems[i % 5]],
    );
    expect(sheetOf(design).pages.length, greaterThan(3));
    expect(sheetOf(Design(room: rectangularRoom())).pages, hasLength(2));
  });

  test('a huge room still fits on its page', () {
    final room = rectangularRoom().copyWith(openings: const []);
    final wide = Design(
      room: room.copyWith(
        corners: [
          for (final c in room.corners)
            // 50 m by 50 m.
            Corner(c.x * 50 / 4.2, c.z * 50 / 3.1),
        ],
      ),
      items: const [
        Item(size: ItemSize(width: 1, depth: 1, height: 1), x: 25, z: 25),
      ],
    );
    final sheet = sheetOf(wide);
    expect(sheet.scale.ratio, 500);
  });
}
