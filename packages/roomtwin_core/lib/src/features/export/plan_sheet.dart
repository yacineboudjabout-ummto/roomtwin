import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/furniture_engine.dart';
import '../../engine/room_engine.dart';
import '../../export/pdf.dart';
import '../../export/plan_scale.dart';
import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../plan/plan_painter.dart';
import '../../plan/plan_viewport.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
import '../../widgets/measure_text.dart';
import '../room/item_panel.dart';
import '../room/sheets.dart';

/// A room as an architect would hand it over: the plan at an exact scale with a
/// title block, then lists of every size. Sizes are points of 1/72 inch.
class PlanSheet {
  PlanSheet({
    required this.design,
    required this.name,
    required this.date,
    required this.format,
    required this.direction,
  }) : _report = measureRoom(design.room),
       _fits = [
         for (var i = 0; i < design.items.length; i++) checkFit(design, i),
       ],
       _bounds = planBounds(design);

  final Design design;
  final String name;

  /// As text, in the user's language.
  final String date;
  final MeasureFormat format;

  /// Of the text. The plan itself is never mirrored.
  final TextDirection direction;

  final OutlineReport _report;
  final List<EngineFit> _fits;
  final Rect _bounds;

  static const _tokens = RoomTwinTokens.paper;
  static final _theme = roomTwinTheme(_tokens, Brightness.light).textTheme;

  static const _margin = 36.0;
  static const _blockHeight = 56.0;
  static const _barHeight = 46.0;
  static const _footerHeight = 20.0;

  /// For the dimension lines around the room.
  static const _padding = 46.0;

  AppLocalizations get _l10n => format.l10n;

  late final PlanScale scale = PlanScale.fit(
    _bounds.size,
    unit: format.unit,
    padding: _padding,
    taken: const Size(
      _margin * 2,
      _margin * 2 + _blockHeight + _barHeight + _footerHeight,
    ),
  );

  /// The plan first, then as many pages of lists as it takes.
  late final List<DrawnPage> pages = _pages();

  /// The plan alone, as large as the room needs.
  late final DrawnPage picture = _picture();

  List<DrawnPage> _pages() {
    final size = scale.page;
    final lists = _split(size);
    final count = lists.length + 1;
    final sheet = Offset.zero & size;
    final content = sheet.deflate(_margin);
    return [
      DrawnPage(size, (canvas) {
        _plan(canvas, content, isToScale: true);
        _footer(canvas, content, 1, count);
      }),
      for (final (index, rows) in lists.indexed)
        DrawnPage(size, (canvas) {
          var y = content.top;
          for (final row in rows) {
            y += row.paint(this, canvas, content, y);
          }
          _footer(canvas, content, index + 2, count);
        }),
    ];
  }

  DrawnPage _picture() {
    final drawing = _bounds.size * scale.pointsPerMetreOfRoom;
    final size = Size(
      math.max(drawing.width + 2 * _padding, 440) + _margin,
      drawing.height + 2 * _padding + _margin + _blockHeight + _barHeight,
    );
    return DrawnPage(size, (canvas) {
      canvas.drawRect(Offset.zero & size, Paint()..color = _tokens.sheet);
      _plan(
        canvas,
        (Offset.zero & size).deflate(_margin / 2),
        isToScale: false,
      );
    });
  }

  // The plan

  void _plan(Canvas canvas, Rect content, {required bool isToScale}) {
    final block = Rect.fromLTRB(
      content.left,
      content.bottom - _blockHeight - (isToScale ? _footerHeight : 0),
      content.right,
      content.bottom - (isToScale ? _footerHeight : 0),
    );
    final bar = Rect.fromLTRB(
      content.left,
      block.top - _barHeight,
      content.right,
      block.top,
    );
    final area = Rect.fromLTRB(
      content.left,
      content.top,
      content.right,
      bar.top,
    );
    final perMetre = scale.pointsPerMetreOfRoom;
    final walls = _report.walls;
    canvas
      ..save()
      ..translate(area.left, area.top);
    PlanPainter(
      room: design.room,
      view: PlanViewport(
        scale: perMetre,
        origin: area.size.center(Offset.zero) - _bounds.center * perMetre,
      ),
      tokens: _tokens,
      wallLabels: [
        for (final wall in walls)
          format.length(wall.value, wall.uncertainty).value,
      ],
      labelStyle: _style(_theme.labelMedium!, 10.5),
      textDirection: direction,
      showHandles: false,
      items: [
        for (final (index, item) in design.items.indexed)
          PlanItem(item, itemName(_l10n, item), _fits[index]),
      ],
    ).paint(canvas, area.size);
    canvas.restore();
    _scaleBar(canvas, bar, isToScale: isToScale);
    final heading = design.room.heading;
    if (heading != null) _north(canvas, bar, heading);
    _titleBlock(canvas, block, isToScale: isToScale);
  }

  /// Black and white, like on a map. It stays right even if a copier or a
  /// printer changes the size.
  void _scaleBar(Canvas canvas, Rect strip, {required bool isToScale}) {
    const parts = 4;
    final (step, paper) = _barStep(parts);
    final width = step * scale.pointsPerMetreOfRoom;
    // Always counts from left to right, as numbers do.
    final left = _isRtl ? strip.right - width * parts - 20 : strip.left + 20;
    final top = strip.top + 20;
    final ink = Paint()..color = _tokens.ink;
    final line = Paint()
      ..color = _tokens.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < parts; i++) {
      final box = Rect.fromLTWH(left + i * width, top, width, 5);
      if (i.isEven) canvas.drawRect(box, ink);
      canvas.drawRect(box, line);
    }
    final small = _style(_theme.labelMedium!, 8.5);
    for (final i in const [0, 2, 4]) {
      final text = _layout(format.length(i * step, 0).value, small);
      text
        ..paint(
          canvas,
          Offset(left + i * width - text.width / 2, top - text.height - 1),
        )
        ..dispose();
    }
    if (!isToScale) return;
    final hint = _layout(
      _l10n.printHint(format.length(paper, 0).value),
      _style(_theme.bodySmall!, 8.5),
      width: strip.width - 80,
    );
    hint
      ..paint(
        canvas,
        Offset(_isRtl ? strip.right - hint.width : strip.left, top + 8),
      )
      ..dispose();
  }

  /// Metres of one part, and how long all [parts] are on paper.
  (double, double) _barStep(int parts) {
    const foot = 0.3048;
    final steps = switch (format.unit) {
      LengthUnit.centimetres => const [0.1, 0.25, 0.5, 1.0, 2.5, 5.0],
      LengthUnit.inches => const [
        foot / 2,
        foot,
        2 * foot,
        4 * foot,
        8 * foot,
        16 * foot,
      ],
    };
    final step = steps.lastWhere(
      (s) => s * parts * scale.pointsPerMetreOfRoom <= 180,
      orElse: () => steps.first,
    );
    return (step, step * parts / scale.ratio);
  }

  void _north(Canvas canvas, Rect strip, double heading) {
    final center = Offset(
      _isRtl ? strip.left + 24 : strip.right - 24,
      strip.top + 16,
    );
    final line = Paint()
      ..color = _tokens.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas
      ..drawCircle(center, 13, line)
      ..save()
      ..translate(center.dx, center.dy)
      // The top of the plan faces this way, so north is as far back.
      ..rotate(-heading)
      ..drawPath(
        Path()..addPolygon(const [
          Offset(0, -12),
          Offset(5, 8),
          Offset(0, 4),
          Offset(-5, 8),
        ], true),
        Paint()..color = _tokens.ink,
      )
      ..restore();
    final text = _layout(_l10n.north, _style(_theme.labelMedium!, 8.5));
    text
      ..paint(canvas, center + Offset(-text.width / 2, 14))
      ..dispose();
  }

  void _titleBlock(Canvas canvas, Rect block, {required bool isToScale}) {
    final room = design.room;
    final area = format.area(_report.area.value, _report.area.uncertainty);
    final ceiling = format.length(
      room.ceilingHeight.value,
      room.ceilingHeight.uncertainty,
    );
    final cells = [
      if (isToScale) (_l10n.planScale, scale.name, null),
      (_l10n.floorArea, area.value, area.margin),
      (_l10n.ceilingHeight, ceiling.value, ceiling.margin),
      (_l10n.planDate, date, null),
    ];
    final line = Paint()
      ..color = _tokens.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(block, line);
    final cellWidth = math.min(block.width * 0.18, 92.0);
    final nameWidth = block.width - cellWidth * cells.length;
    // Counted from the side where reading starts.
    double x(double from) => _isRtl ? block.right - from : block.left + from;
    final title = _layout(
      name,
      _style(_theme.titleMedium!, 15),
      width: nameWidth - 16,
      maxLines: 2,
    );
    title
      ..paint(
        canvas,
        Offset(
          _isRtl ? x(8) - title.width : x(8),
          block.center.dy - title.height / 2,
        ),
      )
      ..dispose();
    for (final (index, (label, value, margin)) in cells.indexed) {
      final from = nameWidth + index * cellWidth;
      canvas.drawLine(
        Offset(x(from), block.top),
        Offset(x(from), block.bottom),
        line,
      );
      var y = block.top + 5;
      for (final (text, style) in [
        (label, _style(_theme.bodySmall!, 8)),
        (value, _style(_theme.labelLarge!, 11)),
      ]) {
        final shown = _layout(text, style, width: cellWidth - 10, maxLines: 1);
        shown.paint(
          canvas,
          Offset(_isRtl ? x(from + 5) - shown.width : x(from + 5), y),
        );
        y += shown.height;
        shown.dispose();
      }
      if (margin != null) _tag(canvas, margin, x(from + 5), y + 1);
    }
  }

  /// A margin on yellow, as everywhere in the app. Returns its width.
  double _tag(Canvas canvas, String margin, double start, double y) {
    final text = _layout(
      margin,
      _style(_theme.labelMedium!, 8.5).copyWith(color: _tokens.onTape),
    );
    final width = text.width + 6;
    final box = Rect.fromLTWH(
      _isRtl ? start - width : start,
      y,
      width,
      text.height,
    );
    canvas.drawRect(box, Paint()..color = _tokens.tape);
    text
      ..paint(canvas, box.topLeft + const Offset(3, 0))
      ..dispose();
    return width;
  }

  void _footer(Canvas canvas, Rect content, int page, int count) {
    final style = _style(_theme.bodySmall!, 8.5);
    final number = _layout(_l10n.pageOf(page, count), style);
    final note = _layout(
      _l10n.planNote,
      style,
      width: content.width - number.width - 16,
      maxLines: 1,
    );
    final y = content.bottom - note.height;
    note
      ..paint(
        canvas,
        Offset(_isRtl ? content.right - note.width : content.left, y),
      )
      ..dispose();
    number
      ..paint(
        canvas,
        Offset(_isRtl ? content.left : content.right - number.width, y),
      )
      ..dispose();
  }

  // The lists

  List<_Row> get _rows {
    final room = design.room;
    String wall(int index) => _l10n.wallNumber(index + 1);
    return [
      _Row.note(_l10n.marginMeaning),
      _Row.heading(_l10n.walls),
      for (final (index, length) in _report.walls.indexed)
        _Row(
          room.guessedWalls.contains(index)
              ? '${wall(index)} (${_l10n.guessedMark})'
              : wall(index),
          format.length(length.value, length.uncertainty),
        ),
      _Row(
        _l10n.ceilingHeight,
        format.length(room.ceilingHeight.value, room.ceilingHeight.uncertainty),
      ),
      if (room.openings.isNotEmpty) _Row.heading(_l10n.openings),
      for (final opening in room.openings)
        _Row(
          '${openingName(_l10n, opening.kind)}, ${wall(opening.wallIndex)}',
          DisplayMeasure(
            _l10n.widthByHeight(
              format.length(opening.width, typedUncertainty).value,
              format.length(opening.height, typedUncertainty).value,
            ),
            '',
          ),
          detail: opening.sillHeight == 0
              ? null
              : _l10n.aboveFloor(
                  format.length(opening.sillHeight, typedUncertainty).value,
                ),
        ),
      if (design.items.isNotEmpty) _Row.heading(_l10n.furniture),
      for (final (index, item) in design.items.indexed)
        _furniture(index, itemName(_l10n, item)),
    ];
  }

  _Row _furniture(int index, String name) {
    final size = design.items[index].size;
    String side(double metres) => format.length(metres, typedUncertainty).value;
    final answer = ItemAnswer.of(_l10n, format, design, _fits[index]);
    return _Row(
      name,
      DisplayMeasure(
        _l10n.sizeOf(side(size.width), side(size.depth), side(size.height)),
        '',
      ),
      detail: answer.title,
      detailMargin: answer.margin,
      warnings: itemWarnings(_l10n, format, _fits[index]),
    );
  }

  /// Rows for each page. A heading is never the last thing on a page.
  List<List<_Row>> _split(Size size) {
    final content = (Offset.zero & size).deflate(_margin);
    final room = content.height - _footerHeight;
    final pages = <List<_Row>>[[]];
    var used = 0.0;
    final rows = _rows;
    for (final (index, row) in rows.indexed) {
      final height = row.paint(this, null, content, 0);
      final next = row.isHeading && index + 1 < rows.length
          ? rows[index + 1].paint(this, null, content, 0)
          : 0.0;
      if (used + height + next > room && pages.last.isNotEmpty) {
        pages.add([]);
        used = 0;
      }
      pages.last.add(row);
      used += height;
    }
    return pages;
  }

  // Text

  bool get _isRtl => direction == TextDirection.rtl;

  static TextStyle _style(TextStyle style, double size) =>
      style.copyWith(fontSize: size, height: 1.35);

  TextPainter _layout(
    String text,
    TextStyle style, {
    double width = double.infinity,
    int? maxLines,
  }) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: direction,
    maxLines: maxLines,
    ellipsis: maxLines == null ? null : '…',
  )..layout(maxWidth: width);
}

/// A name and what there is to say about it.
class _Row {
  const _Row(
    this.name,
    this.value, {
    this.detail,
    this.detailMargin,
    this.warnings = const [],
  }) : isHeading = false,
       _isNote = false;

  const _Row.heading(this.name)
    : value = null,
      detail = null,
      detailMargin = null,
      warnings = const [],
      isHeading = true,
      _isNote = false;

  const _Row.note(this.name)
    : value = null,
      detail = null,
      detailMargin = null,
      warnings = const [],
      isHeading = false,
      _isNote = true;

  final String name;

  /// Its margin is empty when the size was typed.
  final DisplayMeasure? value;
  final String? detail;
  final String? detailMargin;
  final List<String> warnings;
  final bool isHeading;
  final bool _isNote;

  /// Draws the row, or only measures it when there is no [canvas]. Returns its
  /// height.
  double paint(PlanSheet sheet, Canvas? canvas, Rect content, double y) {
    final theme = PlanSheet._theme;
    final value = this.value;
    void write(TextPainter text, double from, double top) {
      if (canvas != null) {
        text.paint(
          canvas,
          Offset(
            sheet._isRtl
                ? content.right - from - text.width
                : content.left + from,
            top,
          ),
        );
      }
      text.dispose();
    }

    if (value == null) {
      final text = sheet._layout(
        name,
        isHeading
            ? PlanSheet._style(theme.titleMedium!, 13)
            : PlanSheet._style(theme.bodySmall!, 9.5),
        width: content.width,
      );
      final height = text.height;
      write(text, 0, y + (_isNote ? 0 : 14));
      return height + (_isNote ? 0 : 18);
    }
    const top = 5.0;
    final split = content.width * 0.42;
    final label = sheet._layout(
      name,
      PlanSheet._style(theme.bodyMedium!, 10.5),
      width: split - 12,
    );
    var height = label.height;
    write(label, 0, y + top);

    var right = 0.0;
    void part(String text, String margin, TextStyle style) {
      final shown = sheet._layout(
        text,
        style,
        width: content.width - split - (margin.isEmpty ? 0 : 60),
      );
      final (width, tall) = (shown.width, shown.height);
      write(shown, split, y + top + right);
      if (margin.isNotEmpty && canvas != null) {
        final from = split + width + 6;
        sheet._tag(
          canvas,
          margin,
          sheet._isRtl ? content.right - from : content.left + from,
          y + top + right + 2,
        );
      }
      right += tall;
    }

    part(value.value, value.margin, PlanSheet._style(theme.labelLarge!, 10.5));
    if (detail case final detail?) {
      part(detail, detailMargin ?? '', PlanSheet._style(theme.bodySmall!, 9.5));
    }
    for (final warning in warnings) {
      part(
        warning,
        '',
        PlanSheet._style(
          theme.labelMedium!,
          9.5,
        ).copyWith(color: PlanSheet._tokens.redline),
      );
    }
    height = math.max(height, right) + top * 2;
    canvas?.drawLine(
      Offset(content.left, y + height),
      Offset(content.right, y + height),
      Paint()
        ..color = PlanSheet._tokens.pencil.withValues(alpha: 0.35)
        ..strokeWidth = 0.5,
    );
    return height;
  }
}
