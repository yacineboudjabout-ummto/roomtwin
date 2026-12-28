import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// A page of paper, in points of 1/72 inch.
@immutable
class DrawnPage {
  const DrawnPage(this.size, this.paint);

  final Size size;
  final void Function(Canvas canvas) paint;
}

/// Writes pages as a PDF file. Lines stay lines, so they are exact at every
/// size. Text becomes sharp pictures: Flutter has already joined the letters of
/// Arabic, which PDF does not do by itself. See docs/decisions/0015.
Future<Uint8List> buildPdf(
  List<DrawnPage> pages, {
  required String title,
  required String language,
  required DateTime created,
}) async {
  final file = _PdfFile();
  final catalog = file.reserve();
  final tree = file.reserve();
  final info = file.reserve();
  final pageIds = <int>[];
  for (final page in pages) {
    final canvas = _PdfCanvas(page.size);
    page.paint(canvas);
    final contents = file.stream('', ascii.encode(canvas._out.join('\n')));
    final images = <String>[];
    for (final (index, text) in canvas._texts.indexed) {
      images.add('/T$index ${await _addText(file, text)} 0 R');
    }
    final alphas = [
      for (final alpha in canvas._alphas)
        '/A$alpha << /ca ${_number(alpha / 255, 3)} '
            '/CA ${_number(alpha / 255, 3)} >>',
    ];
    pageIds.add(
      file.object(
        '<< /Type /Page /Parent $tree 0 R /Contents $contents 0 R '
        '/MediaBox [0 0 ${_number(page.size.width)} '
        '${_number(page.size.height)}] '
        '/Resources << /ExtGState << ${alphas.join(' ')} >> '
        '/XObject << ${images.join(' ')} >> >> >>',
      ),
    );
  }
  file
    ..fill(
      catalog,
      '<< /Type /Catalog /Pages $tree 0 R /Lang (${language.toLowerCase()}) '
      // Fitting the page to the paper would spoil the scale.
      '/ViewerPreferences << /PrintScaling /None /DisplayDocTitle true >> >>',
    )
    ..fill(
      tree,
      '<< /Type /Pages /Count ${pageIds.length} '
      '/Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] >>',
    )
    ..fill(
      info,
      '<< /Title ${_text(title)} /Producer (RoomTwin) '
      '/CreationDate (${_date(created)}) >>',
    );
  return file.finish(catalog: catalog, info: info);
}

/// Dots per point of a picture of text. 360 dots an inch.
const _textScale = 5.0;

/// Letters may reach a little out of their line.
const _textMargin = 2.0;

typedef _DrawnText = ({ui.Picture picture, int width, int height});

Future<int> _addText(_PdfFile file, _DrawnText text) async {
  final (:picture, :width, :height) = text;
  final image = await picture.toImage(width, height);
  picture.dispose();
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  image.dispose();
  final pixels = data!.buffer.asUint8List();
  // Readers blend neighbouring dots, so dots without colour take the colour of
  // the text. Otherwise letters would get a dark edge.
  var strongest = 0;
  for (var i = 0; i < pixels.length; i += 4) {
    if (pixels[i + 3] > pixels[strongest + 3]) strongest = i;
  }
  final colors = Uint8List(width * height * 3);
  final alphas = Uint8List(width * height);
  for (var i = 0; i < alphas.length; i++) {
    final alpha = alphas[i] = pixels[i * 4 + 3];
    final from = alpha < 32 ? strongest : i * 4;
    for (var c = 0; c < 3; c++) {
      colors[i * 3 + c] = pixels[from + c];
    }
  }
  final size =
      '/Type /XObject /Subtype /Image /Width $width /Height $height '
      '/BitsPerComponent 8 ';
  final mask = file.stream('$size/ColorSpace /DeviceGray', alphas);
  return file.stream('$size/ColorSpace /DeviceRGB /SMask $mask 0 R', colors);
}

/// Collects numbered objects and writes the table that finds them.
class _PdfFile {
  final _objects = <List<int>?>[];

  /// A number for an object whose content is not known yet.
  int reserve() {
    _objects.add(null);
    return _objects.length;
  }

  void fill(int id, String content) => _objects[id - 1] = ascii.encode(content);

  int object(String content) {
    final id = reserve();
    fill(id, content);
    return id;
  }

  int stream(String entries, List<int> content) {
    final packed = zlib.encode(content);
    _objects.add([
      ...ascii.encode(
        '<< $entries /Filter /FlateDecode /Length ${packed.length} >>\n'
        'stream\n',
      ),
      ...packed,
      ...ascii.encode('\nendstream'),
    ]);
    return _objects.length;
  }

  Uint8List finish({required int catalog, required int info}) {
    final out = BytesBuilder(copy: false)
      ..add(ascii.encode('%PDF-1.7\n'))
      // Tells programs that copy the file that it is not text.
      ..add(const [0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);
    final places = <int>[];
    for (final (index, content) in _objects.indexed) {
      places.add(out.length);
      out
        ..add(ascii.encode('${index + 1} 0 obj\n'))
        ..add(content!)
        ..add(ascii.encode('\nendobj\n'));
    }
    final table = out.length;
    final count = _objects.length + 1;
    out.add(
      ascii.encode(
        'xref\n0 $count\n0000000000 65535 f \n'
        '${places.map((at) => '${'$at'.padLeft(10, '0')} 00000 n \n').join()}'
        'trailer\n<< /Size $count /Root $catalog 0 R /Info $info 0 R >>\n'
        'startxref\n$table\n%%EOF\n',
      ),
    );
    return out.takeBytes();
  }
}

/// The part of [Canvas] that plans need, written as PDF commands.
class _PdfCanvas implements Canvas {
  _PdfCanvas(Size size) {
    // PDF counts from the bottom, Flutter from the top.
    _out.add('1 0 0 -1 0 ${_number(size.height)} cm');
  }

  final _out = <String>[];
  final _texts = <_DrawnText>[];
  final _alphas = <int>{};

  @override
  void save() => _out.add('q');

  @override
  void restore() => _out.add('Q');

  @override
  void translate(double dx, double dy) =>
      _out.add('1 0 0 1 ${_number(dx)} ${_number(dy)} cm');

  @override
  void rotate(double radians) {
    final (s, c) = (math.sin(radians), math.cos(radians));
    _out.add(
      '${_number(c, 7)} ${_number(s, 7)} ${_number(-s, 7)} '
      '${_number(c, 7)} 0 0 cm',
    );
  }

  @override
  void clipRect(
    Rect rect, {
    ui.ClipOp clipOp = ui.ClipOp.intersect,
    bool doAntiAlias = true,
  }) {
    if (clipOp != ui.ClipOp.intersect) throw _unsupported('clipOp');
    _rect(rect);
    _out.add('W n');
  }

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) {
    _path(path);
    _out.add(path.fillType == ui.PathFillType.evenOdd ? 'W* n' : 'W n');
  }

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) {
    _begin(paint);
    _out
      ..add('${_point(p1)} m')
      ..add('${_point(p2)} l')
      // A line has no inside, whatever the paint says.
      ..add('S');
  }

  @override
  void drawRect(Rect rect, Paint paint) {
    _begin(paint);
    _rect(rect);
    _finish(paint);
  }

  @override
  void drawCircle(Offset c, double radius, Paint paint) =>
      drawOval(Rect.fromCircle(center: c, radius: radius), paint);

  @override
  void drawOval(Rect rect, Paint paint) {
    _begin(paint);
    // How far the handles of four curves reach to form a circle.
    const reach = 0.5522847498;
    final center = rect.center;
    final (rx, ry) = (rect.width / 2, rect.height / 2);
    String at(double x, double y) => _point(center + Offset(x * rx, y * ry));
    _out
      ..add('${at(1, 0)} m')
      ..add('${at(1, reach)} ${at(reach, 1)} ${at(0, 1)} c')
      ..add('${at(-reach, 1)} ${at(-1, reach)} ${at(-1, 0)} c')
      ..add('${at(-1, -reach)} ${at(-reach, -1)} ${at(0, -1)} c')
      ..add('${at(reach, -1)} ${at(1, -reach)} ${at(1, 0)} c')
      ..add('h');
    _finish(paint);
  }

  @override
  void drawPath(Path path, Paint paint) {
    _begin(paint);
    _path(path);
    _finish(paint, isEvenOdd: path.fillType == ui.PathFillType.evenOdd);
  }

  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) {
    // Text without a limit to its width starts at the left.
    final width = paragraph.width.isFinite
        ? paragraph.width
        : paragraph.longestLine;
    final area = (offset & Size(width, paragraph.height)).inflate(_textMargin);
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(_textScale)
      ..drawParagraph(paragraph, const Offset(_textMargin, _textMargin));
    // Now, because the paragraph may be gone when the page is written.
    final text = (
      picture: recorder.endRecording(),
      width: (area.width * _textScale).ceil(),
      height: (area.height * _textScale).ceil(),
    );
    final (w, h) = (text.width / _textScale, text.height / _textScale);
    _alphas.add(255);
    _out
      ..add('q')
      // The picture holds the strength of its colour itself.
      ..add('/A255 gs')
      ..add(
        '${_number(w)} 0 0 ${_number(-h)} ${_number(area.left)} '
        '${_number(area.top + h)} cm',
      )
      ..add('/T${_texts.length} Do')
      ..add('Q');
    _texts.add(text);
  }

  void _begin(Paint paint) {
    final color = paint.color;
    final alpha = (color.a * 255).round();
    _alphas.add(alpha);
    final rgb = [color.r, color.g, color.b].map((v) => _number(v)).join(' ');
    // Flutter says 0 when it means its default.
    final miter = paint.strokeMiterLimit == 0 ? 4.0 : paint.strokeMiterLimit;
    _out
      ..add('/A$alpha gs')
      ..add('$rgb rg')
      ..add('$rgb RG')
      ..add('${_number(paint.strokeWidth)} w')
      ..add('${paint.strokeCap.index} J')
      ..add('${paint.strokeJoin.index} j')
      ..add('${_number(miter)} M');
  }

  void _finish(Paint paint, {bool isEvenOdd = false}) => _out.add(
    paint.style == PaintingStyle.stroke
        ? 'S'
        : isEvenOdd
        ? 'f*'
        : 'f',
  );

  void _rect(Rect r) => _out.add(
    '${_number(r.left)} ${_number(r.top)} '
    '${_number(r.width)} ${_number(r.height)} re',
  );

  void _path(Path path) {
    for (final metric in path.computeMetrics()) {
      final points = _outline(metric);
      if (points.length < 2) continue;
      _out.add('${_point(points.first)} m');
      for (final point in points.skip(1)) {
        _out.add('${_point(point)} l');
      }
      if (metric.isClosed) _out.add('h');
    }
  }

  static String _point(Offset p) => '${_number(p.dx)} ${_number(p.dy)}';

  static UnsupportedError _unsupported(String what) =>
      UnsupportedError('PDF pages cannot draw this yet: $what');

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw _unsupported('${invocation.memberName}');
}

/// Flutter does not tell what a path is made of, only where it runs. This finds
/// its corners again, and follows curves closely, all in points of 1/72 inch.
List<Offset> _outline(ui.PathMetric metric) {
  const tolerance = 0.02;
  const smallest = 1e-3;
  Offset at(double way) => metric.getTangentForOffset(way)!.position;
  final found = [(at: at(0), isCorner: false)];

  void follow(double from, Offset start, double to, Offset end) {
    final isStraight =
        _isEven(metric, from, to) &&
        const [0.25, 0.5, 0.75].every(
          (t) =>
              (at(from + (to - from) * t) - Offset.lerp(start, end, t)!)
                  .distance <
              tolerance,
        );
    if (isStraight) {
      found.add((at: end, isCorner: false));
      return;
    }
    final middle = (from + to) / 2;
    final point = at(middle);
    if (to - from < smallest) {
      found.add((at: point, isCorner: true));
      return;
    }
    follow(from, start, middle, point);
    follow(middle, point, to, end);
  }

  const parts = 8;
  final step = metric.length / parts;
  for (var i = 0; i < parts; i++) {
    final (from, to) = (step * i, step * (i + 1));
    follow(from, at(from), to, at(to));
  }
  return _simplified(found, isClosed: metric.isClosed);
}

/// Does the path run in one direction at both ends? A corner close to an end is
/// too small to see from the middle.
bool _isEven(ui.PathMetric metric, double from, double to) {
  final a = metric.getTangentForOffset(from)!.vector;
  final b = metric.getTangentForOffset(to)!.vector;
  return (a - b).distance < 0.1;
}

/// Without points that repeat or lie on a straight line. Points found on the
/// way to a corner give way to it, or it would look cut off.
List<Offset> _simplified(
  List<({Offset at, bool isCorner})> points, {
  required bool isClosed,
}) {
  const same = 5e-3;
  final kept = <({Offset at, bool isCorner})>[];
  for (final point in points) {
    while (kept.length > 1 &&
        !kept.last.isCorner &&
        ((point.at - kept.last.at).distance < same ||
            _isBetween(kept[kept.length - 2].at, kept.last.at, point.at))) {
      kept.removeLast();
    }
    if (kept.isEmpty || (point.at - kept.last.at).distance >= same) {
      kept.add(point);
    }
  }
  if (isClosed &&
      kept.length > 1 &&
      (kept.first.at - kept.last.at).distance < same) {
    kept.removeLast();
  }
  return [for (final point in kept) point.at];
}

bool _isBetween(Offset a, Offset middle, Offset b) {
  final along = b - a;
  final length = along.distance;
  if (length == 0) return false;
  final to = middle - a;
  final ahead = (to.dx * along.dx + to.dy * along.dy) / length;
  final aside = (to.dx * along.dy - to.dy * along.dx).abs() / length;
  return aside < 1e-3 && ahead > 0 && ahead < length;
}

/// PDF knows no exponents, so tiny numbers must not be written with one.
String _number(double value, [int digits = 4]) {
  if (!value.isFinite) throw ArgumentError.value(value, 'value');
  final text = value
      .toStringAsFixed(digits)
      .replaceFirst(RegExp(r'\.?0+$'), '');
  return text == '-0' || text.isEmpty ? '0' : text;
}

String _text(String value) {
  final units = [0xFEFF, ...value.codeUnits];
  String hex(int unit) => unit.toRadixString(16).padLeft(4, '0').toUpperCase();
  return '<${units.map(hex).join()}>';
}

String _date(DateTime time) {
  final utc = time.toUtc();
  String two(int value) => '$value'.padLeft(2, '0');
  return 'D:${utc.year}${two(utc.month)}${two(utc.day)}'
      '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
}
