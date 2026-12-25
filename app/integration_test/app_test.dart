import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:roomtwin/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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
    expect(find.text('420 cm'), findsNWidgets(2));
  });
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets);
  await tester.pumpAndSettle();
}
