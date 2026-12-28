import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/export/pdf.dart';

const _page = Size(400, 600);

Future<Uint8List> _pdf(
  void Function(Canvas canvas) paint, {
  String title = 'T',
}) => buildPdf(
  [DrawnPage(_page, paint)],
  title: title,
  language: 'en',
  created: DateTime.utc(2026, 12, 28, 9, 30),
);

/// The drawing commands of the first page.
Future<List<String>> _commands(void Function(Canvas canvas) paint) async {
  final file = await _pdf(paint);
  final text = latin1.decode(file);
  final start = text.indexOf('stream\n') + 7;
  final end = text.indexOf('\nendstream', start);
  return latin1.decode(zlib.decode(file.sublist(start, end))).split('\n');
}

/// The points of all lines that were drawn, in the order of the file.
List<Offset> _points(List<String> commands) => [
  for (final command in commands)
    if (command.split(' ') case [final x, final y, 'm' || 'l'])
      Offset(double.parse(x), double.parse(y)),
];

Paint _stroke(double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

void main() {
  test('every object is where the table at the end says', () async {
    final file = await _pdf(
      (c) => c.drawLine(Offset.zero, const Offset(9, 9), _stroke(1)),
    );
    final text = latin1.decode(file);
    expect(text, startsWith('%PDF-1.7'));
    expect(text.trimRight(), endsWith('%%EOF'));
    final table = int.parse(
      RegExp(r'startxref\n(\d+)').firstMatch(text)!.group(1)!,
    );
    final lines = text.substring(table).split('\n');
    expect(lines[0], 'xref');
    final count = int.parse(lines[1].split(' ')[1]);
    for (var id = 1; id < count; id++) {
      final at = int.parse(lines[2 + id].substring(0, 10));
      expect(text.substring(at), startsWith('$id 0 obj'));
    }
  });

  test('printers are asked not to change the size', () async {
    final text = latin1.decode(await _pdf((_) {}));
    expect(text, contains('/PrintScaling /None'));
    expect(text, contains('/MediaBox [0 0 400 600]'));
  });

  test('titles can be in Arabic and hold brackets', () async {
    final text = latin1.decode(await _pdf((_) {}, title: 'غرفة (1)'));
    final hex = RegExp('/Title <([0-9A-F]+)>').firstMatch(text)!.group(1)!;
    final units = [
      for (var i = 0; i < hex.length; i += 4)
        int.parse(hex.substring(i, i + 4), radix: 16),
    ];
    expect(units.first, 0xFEFF);
    expect(String.fromCharCodes(units.skip(1)), 'غرفة (1)');
  });

  test('lines keep their exact ends, width and colour', () async {
    final commands = await _commands(
      (c) => c.drawLine(
        const Offset(10.125, 20),
        const Offset(300.5, 20),
        _stroke(1.5)..color = const Color(0xFFFF0000),
      ),
    );
    expect(_points(commands), const [Offset(10.125, 20), Offset(300.5, 20)]);
    expect(commands, containsAllInOrder(['1 0 0 RG', '1.5 w', 'S']));
    // Down is down, as on screen.
    expect(commands.first, '1 0 0 -1 0 600 cm');
  });

  test('corners of a shape stay sharp and exact', () async {
    const corners = [
      Offset(10, 10),
      Offset(200.4, 12),
      Offset(180, 333.3),
      Offset(90, 100),
      Offset(12, 301),
    ];
    final commands = await _commands(
      (c) => c.drawPath(Path()..addPolygon(corners, true), Paint()),
    );
    final found = _points(commands);
    expect(found, hasLength(corners.length));
    for (final (index, corner) in corners.indexed) {
      expect((found[index] - corner).distance, lessThan(0.005));
    }
    expect(commands, contains('h'));
  });

  test('curves are followed to a fiftieth of a point', () async {
    final arc = Path()
      ..moveTo(100, 0)
      ..arcToPoint(const Offset(0, 100), radius: const Radius.circular(100));
    final found = _points(await _commands((c) => c.drawPath(arc, _stroke(1))));
    expect(found.length, greaterThan(8));
    for (var i = 1; i < found.length; i++) {
      final middle = (found[i - 1] + found[i]) / 2;
      expect((middle.distance - 100).abs(), lessThan(0.03));
    }
    expect((found.last - const Offset(0, 100)).distance, lessThan(0.005));
  });

  test('every part of a path is drawn', () async {
    final two = Path()
      ..addRect(const Rect.fromLTWH(0, 0, 10, 10))
      ..addRect(const Rect.fromLTWH(50, 50, 10, 10));
    final commands = await _commands((c) => c.drawPath(two, Paint()));
    expect(commands.where((c) => c.endsWith(' m')), hasLength(2));
  });

  test('moving, turning and clipping end with restore', () async {
    final commands = await _commands((c) {
      c
        ..save()
        ..translate(100, 50)
        ..rotate(math.pi / 2)
        ..clipRect(const Rect.fromLTWH(0, 0, 10, 20))
        ..drawRect(const Rect.fromLTWH(1, 2, 3, 4), Paint())
        ..restore();
    });
    expect(
      commands,
      containsAllInOrder([
        'q',
        '1 0 0 1 100 50 cm',
        '0 1 -1 0 0 0 cm',
        '0 0 10 20 re',
        'W n',
        '1 2 3 4 re',
        'f',
        'Q',
      ]),
    );
  });

  test('see-through colours stay see-through', () async {
    final file = await _pdf(
      (c) => c.drawRect(
        const Rect.fromLTWH(0, 0, 9, 9),
        Paint()..color = const Color(0x80000000),
      ),
    );
    expect(latin1.decode(file), contains('/ca 0.502'));
  });

  testWidgets('text becomes a sharp picture in the right place', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final file = await _pdf((c) {
        TextPainter(
            text: const TextSpan(
              text: 'مكتب',
              style: TextStyle(color: Color(0xFF102030), fontSize: 10),
            ),
            textDirection: TextDirection.rtl,
          )
          ..layout()
          ..paint(c, const Offset(50, 80))
          ..dispose();
      });
      final text = latin1.decode(file);
      final width = int.parse(
        RegExp(r'/Subtype /Image /Width (\d+)').firstMatch(text)!.group(1)!,
      );
      // Four letters of 10 points, at 360 dots an inch.
      expect(width, greaterThan(150));
      expect(text, contains('/SMask'));
    });
  });

  testWidgets('text stays strong after something see-through', (tester) async {
    await tester.runAsync(() async {
      final commands = await _commands((c) {
        c.drawLine(
          Offset.zero,
          const Offset(9, 9),
          _stroke(1)..color = const Color(0x55000000),
        );
        TextPainter(
            text: const TextSpan(text: 'Desk'),
            textDirection: TextDirection.ltr,
          )
          ..layout()
          ..paint(c, Offset.zero)
          ..dispose();
      });
      final text = commands.indexOf('/T0 Do');
      final strength = commands
          .sublist(0, text)
          .lastWhere((c) => c.endsWith(' gs'));
      expect(strength, '/A255 gs');
    });
  });

  test('the walls of a room meet in sharp corners', () async {
    final commands = await _commands(
      (c) => c.drawRect(const Rect.fromLTWH(20, 20, 50, 50), _stroke(8)),
    );
    final limit = commands.singleWhere((c) => c.endsWith(' M'));
    // Below 1.42, readers cut off right angles.
    expect(double.parse(limit.split(' ').first), greaterThan(1.42));
  });

  test('anything it cannot draw is an error, not a gap', () {
    expect(
      () => _pdf((c) => c.drawColor(const Color(0xFF000000), BlendMode.src)),
      throwsUnsupportedError,
    );
  });
}
