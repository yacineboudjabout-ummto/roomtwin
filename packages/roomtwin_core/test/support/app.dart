import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/providers.dart';
import 'package:roomtwin_core/src/features/scan/scan_controller.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';

import 'fake_assistant.dart';
import 'fake_outlet.dart';
import 'fake_renderer.dart';
import 'fake_scanner.dart';

/// Runs the whole app on an in-memory database, sized like a small phone.
Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  Preferences preferences = const Preferences(languageCode: 'en'),
  double textScale = 1,
  Size size = const Size(360, 740),
  CreateSceneRenderer? createRenderer,
  RoomScanner? scanner,
  FindRoom? findRoom,
  Compass? compass,
  FileOutlet? outlet,
  FakeAssistant? assistant,
  Future<void> Function(AppDatabase db)? fill,
}) async {
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  // Database futures never finish under the test clock, so direct calls run in
  // real time.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });
  await tester.runAsync(() async {
    await PreferencesRepository(db).save(preferences);
    // Before the app starts: once it listens, its reads wait for the test clock
    // and would block further writes made in real time.
    await fill?.call(db);
  });
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        createSceneRendererProvider.overrideWithValue(
          createRenderer ?? () async => FakeRenderer(),
        ),
        fileOutletProvider.overrideWithValue(outlet ?? FakeOutlet()),
        roomScannerProvider.overrideWithValue(scanner ?? FakeScanner()),
        // Whoever has not agreed must never get here.
        connectAssistantProvider.overrideWithValue(
          (access) => assistant == null
              ? throw StateError('the assistant is off')
              : (assistant..access = access),
        ),
        todayProvider.overrideWithValue(DateTime(2026, 12, 28)),
        if (compass != null) compassProvider.overrideWithValue(compass),
        if (findRoom != null) findRoomProvider.overrideWithValue(findRoom),
      ],
      child: const RoomTwinApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

/// Like `pageBack`, but works in every language.
Future<void> goBack(WidgetTester tester) => tester.tap(find.byType(BackButton));

/// Taps the middle of a wall on the plan.
Future<void> tapWall(WidgetTester tester, int wall) async {
  final plan = find.byType(PlanView);
  final state = tester.state<PlanViewState>(plan);
  final corners = tester.widget<PlanView>(plan).design.room.corners;
  final (a, b) = (corners[wall], corners[(wall + 1) % corners.length]);
  await tester.tapAt(
    tester.getTopLeft(plan) +
        state.viewport.toScreen(Corner((a.x + b.x) / 2, (a.z + b.z) / 2)),
  );
  await tester.pumpAndSettle();
}
