import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  Future<void> openSample(WidgetTester tester) async {
    await tester.tap(find.text('Open the sample room'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new user can open the sample and read real measurements', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('No rooms yet'), findsOneWidget);

    await openSample(tester);

    expect(find.text('Sample bedroom'), findsOneWidget);
    // 4.2 m x 3.1 m, corners good to 1 cm, measured by the Rust engine.
    expect(find.text('13 m²'), findsOneWidget);
    expect(find.text('±0.1 m²'), findsOneWidget);

    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    expect(find.text('420 cm'), findsNWidgets(2));
    expect(find.text('310 cm'), findsNWidgets(2));
    expect(find.text('±2 cm'), findsNWidgets(4));
  });

  testWidgets('the sample is listed and marked as a sample', (tester) async {
    await pumpApp(tester);
    await openSample(tester);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('Sample bedroom'), findsOneWidget);
    expect(find.text('Sample'), findsOneWidget);
    expect(find.text('No rooms yet'), findsNothing);
  });

  testWidgets('the sample is renamed when the language changes', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await openSample(tester);
    await tester.runAsync(
      () =>
          PreferencesRepository(db).save(const Preferences(languageCode: 'ar')),
    );
    await tester.pumpAndSettle();
    expect(find.text('غرفة نوم للمثال'), findsOneWidget);
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('غرفة نوم للمثال'), findsOneWidget);
  });

  testWidgets('deleting asks first, then returns to the list', (tester) async {
    await pumpApp(tester);
    await openSample(tester);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(find.text('13 m²'), findsOneWidget);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete room'));
    await tester.pumpAndSettle();
    expect(find.text('No rooms yet'), findsOneWidget);
  });

  testWidgets('changing units changes every measurement', (tester) async {
    await pumpApp(
      tester,
      preferences: const Preferences(
        languageCode: 'en',
        unit: LengthUnit.inches,
      ),
    );
    await openSample(tester);
    expect(find.text('140 sq ft'), findsOneWidget);
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    expect(find.text('165½ in'), findsNWidgets(2));
    expect(find.text('±¾ in'), findsNWidgets(4));
  });

  testWidgets('choosing Arabic mirrors the app and is remembered', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(find.text('الإعدادات'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('الإعدادات'))),
      TextDirection.rtl,
    );
    final saved = await tester.runAsync(
      () => PreferencesRepository(db).watch().first,
    );
    expect(saved!.languageCode, 'ar');
  });

  testWidgets('a room that disappears explains itself', (tester) async {
    final db = await pumpApp(tester);
    await openSample(tester);
    await tester.runAsync(() async {
      final repository = ProjectRepository(db);
      final id = (await repository.watchProjects().first).single.id;
      await repository.delete(id);
    });
    await tester.pumpAndSettle();
    expect(find.text('This room no longer exists.'), findsOneWidget);
    await tester.tap(find.text('Back to rooms'));
    await tester.pumpAndSettle();
    expect(find.text('No rooms yet'), findsOneWidget);
  });

  testWidgets('a room whose corners make no sense shows why', (tester) async {
    final db = await pumpApp(tester);
    await tester.runAsync(
      () => ProjectRepository(db).create(name: 'Flat', room: flatRoom()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flat'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'These corners are on one line, so there is no floor to measure.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the licence of the font can be read', (tester) async {
    LicenseRegistry.addLicense(
      () => Stream.value(const LicenseEntryWithLineBreaks(['Cairo'], 'OFL')),
    );
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Licences'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Licences'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Licences'));
    await pumpUntil(tester, find.text('Cairo'));
  });
}
