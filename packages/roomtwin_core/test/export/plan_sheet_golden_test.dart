@Tags(['golden'])
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/export/pdf.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

import '../support/engine.dart';
import '../support/fonts.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';
import '../support/sheets.dart';

void main() {
  setUpAll(() async {
    await initEngineForTest();
    await loadAppFont();
  });

  final design = Design(room: rectangularRoom(), items: messyItems);

  Future<void> check(WidgetTester tester, DrawnPage page, String name) async {
    final recorder = PictureRecorder();
    const scale = 1.5;
    final canvas = Canvas(recorder)
      ..scale(scale)
      ..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    page.paint(canvas);
    final image = recorder.endRecording().toImageSync(
      (page.size.width * scale).round(),
      (page.size.height * scale).round(),
    );
    await expectLater(image, matchesGoldenFile('goldens/$name.png'));
    image.dispose();
  }

  testWidgets('plan and lists in English', (tester) async {
    final sheet = sheetOf(design);
    await check(tester, sheet.pages[0], 'sheet_plan_en');
    await check(tester, sheet.pages[1], 'sheet_lists_en');
  });

  testWidgets('plan and lists in Arabic', (tester) async {
    final sheet = sheetOf(
      design,
      language: 'ar',
      name: 'غرفة النوم',
      date: '28 ديسمبر 2026',
    );
    await check(tester, sheet.pages[0], 'sheet_plan_ar');
    await check(tester, sheet.pages[1], 'sheet_lists_ar');
  });

  testWidgets('the picture, in inches', (tester) async {
    final sheet = sheetOf(design, unit: LengthUnit.inches);
    await check(tester, sheet.picture, 'plan_picture_inches');
  });
}
