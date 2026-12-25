import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/app.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/data/providers.dart';
import 'package:roomtwin_core/src/features/startup/startup_failure_app.dart';

void main() {
  testWidgets('an engine that does not load is explained, with the cause', (
    tester,
  ) async {
    await tester.pumpWidget(StartupFailureApp(StateError('no library')));
    await tester.pumpAndSettle();
    expect(find.text('RoomTwin could not start'), findsOneWidget);
    expect(find.textContaining('no library'), findsOneWidget);
  });

  testWidgets('a list that cannot be read offers another try', (tester) async {
    var broken = true;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          preferencesProvider.overrideWith(
            (ref) => Stream.value(const Preferences(languageCode: 'en')),
          ),
          projectsProvider.overrideWith(
            (ref) => broken
                ? Stream.error(Exception('disk'))
                : Stream.value(<ProjectSummary>[]),
          ),
        ],
        child: const RoomTwinApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your rooms could not be loaded.'), findsOneWidget);

    broken = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No rooms yet'), findsOneWidget);
  });
}
