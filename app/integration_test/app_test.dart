import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin/main.dart' as app;
import 'package:thermion_flutter/thermion_flutter.dart' hide View;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;

  // Runs the real app: Rust loaded by name and the database on disk.
  testWidgets('the sample room is measured by Rust and stored on the device', (
    tester,
  ) async {
    await app.main();
    await _waitFor(tester, find.byType(Scrollable));

    final open = find.text('Open the sample room');
    if (open.evaluate().isNotEmpty) {
      await tester.tap(open);
    } else {
      await tester.tap(find.text('Sample bedroom'));
    }
    await _waitFor(tester, find.text('13 m²'));
    expect(find.text('±0.1 m²'), findsOneWidget);
    await tester.tap(find.text('List'));
    await _waitFor(tester, find.text('420 cm'));
    expect(find.text('420 cm'), findsNWidgets(2));
    await tester.pageBack();
    await _waitFor(tester, find.text('Draw a room'));

    // Asks the real ARCore. A phone without it must lead to drawing by hand. One
    // with it stops here, because a camera needs a person and a room.
    await tester.tap(find.text('Scan a room'));
    await _waitFor(tester, find.text('Draw a room'));
    if (find.text('This phone cannot scan rooms').evaluate().isEmpty) {
      expect(find.text('Start scanning'), findsOneWidget);
    }
    await tester.pageBack();
    await _waitFor(tester, find.text('Scan a room'));

    // Draws a room from typed sizes and walks around it, more than once: the
    // 3D engine must start and stop cleanly each time.
    await tester.tap(find.text('Draw a room'));
    await tester.pumpAndSettle();
    for (final (label, size) in const [
      ('Width', '360'),
      ('Depth', '280'),
      ('Ceiling height', '240'),
      ('Name', 'Test room'),
    ]) {
      final field = find.widgetWithText(TextField, label);
      await tester.scrollUntilVisible(
        field,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, size);
      await tester.pumpAndSettle();
    }
    // The page moves while the keyboard slides away, so wait until it is gone.
    FocusManager.instance.primaryFocus?.unfocus();
    for (var i = 0; i < 50 && tester.view.viewInsets.bottom > 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create room'));
    await _waitFor(tester, find.text('3D'));

    // Furnishes it from the catalog. The answer comes from the Rust engine.
    for (final (category, name) in const [
      ('Desks', 'Desk'),
      ('Screens and tech', '27-inch monitor'),
      ('Seating', 'Office chair'),
      ('Storage', 'Bookcase'),
    ]) {
      if (find.text('Add furniture').evaluate().isEmpty) {
        // Tapping the empty floor deselects the last item.
        await tester.tap(find.text('List'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Plan'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Add furniture'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(category));
      await tester.pumpAndSettle();
      await tester.tap(find.text(category));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(name).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await _waitFor(tester, find.textContaining('Fits with'));
    }

    // The search runs in Rust threads while the page keeps drawing.
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Suggest layouts'));
    await tester.pumpAndSettle();
    final search = Stopwatch()..start();
    await tester.tap(find.text('Suggest layouts'));
    await _waitFor(tester, find.text('Try others'));
    debugPrint('SUGGESTED in ${search.elapsedMilliseconds} ms');
    expect(find.text('Balanced'), findsOneWidget);
    // Kept for later, then used.
    await tester.ensureVisible(find.text('Keep for later'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep for later'));
    await _waitFor(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await _waitFor(tester, find.text('Kept: Balanced'));
    await _pumpFor(tester, const Duration(seconds: 6));
    await tester.ensureVisible(find.text('Use this layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this layout'));
    await _waitFor(tester, find.text('3D'));

    for (var visit = 0; visit < 3; visit++) {
      await tester.tap(find.text('3D'));
      await _waitFor(tester, find.byType(ThermionWidget));
      // Starting the engine and compiling shaders takes a moment.
      for (var i = 0; i < 150 && await _framesDrawn() == 0; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final before = await _framesDrawn();
      expect(before, greaterThan(0));
      await tester.dragFrom(
        tester.getRect(find.byType(ThermionWidget)).center,
        const Offset(150, 20),
      );
      await _pumpFor(tester, const Duration(seconds: 1));
      expect(await _framesDrawn(), greaterThan(before + 10));
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await _waitFor(tester, find.text('Test room'));
      await tester.tap(find.text('Test room').first);
      await _waitFor(tester, find.text('3D'));
    }
  });
}

Future<int> _framesDrawn() async {
  final frames = await FilamentApp.instance!.getFrameInfoHistory();
  return frames.isEmpty ? 0 : frames.first.frameId;
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets);
  await tester.pumpAndSettle();
}
