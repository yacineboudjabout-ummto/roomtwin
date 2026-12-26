import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin/main.dart' as app;
import 'package:thermion_flutter/thermion_flutter.dart' hide View;

/// Walks a furnished room through a day. Stops at each time, so a person or a
/// script can take pictures: `adb exec-out screencap -p` at each "LOOK" line.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester, [int times = 20]) async {
    for (var i = 0; i < times; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    for (var i = 0; i < 80 && find.text(text).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.ensureVisible(find.text(text).last);
    await settle(tester, 4);
    await tester.tap(find.text(text).last);
    await settle(tester, 8);
  }

  Future<void> look(WidgetTester tester, String name) async {
    await settle(tester, 15);
    debugPrint('LOOK $name');
    await settle(tester, 40);
  }

  testWidgets('light through a day', (tester) async {
    await app.main();
    await tapText(tester, 'Open the sample room');
    await tapText(tester, 'List');
    await tapText(tester, 'Plan');
    for (final (category, name) in const [
      ('Desks', 'Desk'),
      ('Screens and tech', '27-inch monitor'),
      ('Seating', 'Office chair'),
      ('Beds', 'Double bed'),
      ('Decor and light', 'Floor lamp'),
      ('Decor and light', 'LED strip'),
    ]) {
      await tapText(tester, 'List');
      await tapText(tester, 'Plan');
      await tapText(tester, 'Add furniture');
      await tapText(tester, category);
      await tapText(tester, name);
    }
    // The strip is still selected.
    await tapText(tester, 'Change light');
    await tester.ensureVisible(find.byTooltip('Purple'));
    await settle(tester, 4);
    await tester.tap(find.byTooltip('Purple'));
    await settle(tester, 5);
    await tapText(tester, 'Behind the screen');
    Navigator.of(tester.element(find.byType(Switch))).pop();
    await settle(tester, 8);
    await tapText(tester, '3D');
    for (var i = 0; i < 100; i++) {
      if (find.byType(ThermionWidget).evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tapAt(const Offset(20, 200));
    await settle(tester, 30);
    await look(tester, 'soft');
    await tapText(tester, 'Set the place');
    await tapText(tester, 'Algiers');
    await tapText(tester, 'Set the direction');
    // The window faces south.
    await tester.tap(find.byType(Slider));
    await settle(tester, 5);
    await tapText(tester, 'Save');
    for (final time in ['Morning', 'Noon', 'Evening', 'Night']) {
      await tapText(tester, time);
      await look(tester, time.toLowerCase());
    }
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
