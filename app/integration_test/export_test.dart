import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin/main.dart' as app;
import 'package:thermion_flutter/thermion_flutter.dart' hide View;

/// Saves and shares through the windows of the phone, which belong to Android
/// and not to the app. A person or a script must act at each "ACT" line:
/// `ACT save` wants Save, `ACT share` wants a look and then Back.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester, [int times = 10]) async {
    for (var i = 0; i < times; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 600 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
    await settle(tester, 5);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await waitFor(tester, find.text(text));
    await tester.ensureVisible(find.text(text).last);
    await settle(tester, 4);
    await tester.tap(find.text(text).last);
    await settle(tester, 8);
  }

  testWidgets('files reach the phone', (tester) async {
    await app.main();
    await tapText(tester, 'Open the sample room');
    for (final name in ['Desk', 'Desk lamp']) {
      await tapText(tester, 'List');
      await tapText(tester, 'Plan');
      await tapText(tester, 'Add furniture');
      if (name == 'Desk lamp') await tapText(tester, 'Decor and light');
      await tapText(tester, name);
    }
    await tapText(tester, 'List');
    await tapText(tester, '3D');
    await waitFor(tester, find.byType(ThermionWidget));
    await settle(tester, 40);
    debugPrint('ACT look');
    await settle(tester, 30);
    await tapText(tester, 'Save this view');
    await waitFor(tester, find.byType(RawImage));
    debugPrint('ACT save');
    await tester.tap(find.text('Save to phone'));
    await waitFor(tester, find.text('Saved: Sample bedroom.png'));
    Navigator.of(tester.element(find.byType(RawImage))).pop();
    await settle(tester);

    await tester.tap(find.byTooltip('More'));
    await settle(tester);
    await tapText(tester, 'Save or share');
    for (final (kind, extension) in const [
      ('PDF plan', 'pdf'),
      ('Picture', 'png'),
      ('3D model', 'glb'),
    ]) {
      await tapText(tester, kind);
      await tester.ensureVisible(find.text('Save to phone'));
      await settle(tester, 4);
      debugPrint('ACT save');
      await tester.tap(find.text('Save to phone'));
      await waitFor(tester, find.text('Saved: Sample bedroom.$extension'));
    }
    debugPrint('ACT share');
    await tester.tap(find.text('Share'));
    await settle(tester, 20);
    await waitFor(tester, find.text('Share'));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
