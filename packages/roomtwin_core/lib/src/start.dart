import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/app_database.dart';
import 'data/providers.dart';
import 'engine/room_engine.dart';
import 'export/room_file.dart';
import 'features/startup/startup_failure_app.dart';
import 'light/compass.dart';
import 'rendering/scene_renderer.dart';
import 'scanning/room_scanner.dart';

/// Loads the engine, opens the database and shows the app.
Future<void> startRoomTwin({
  required CreateSceneRenderer createRenderer,
  required RoomScanner scanner,
  required Compass compass,
  required FileOutlet outlet,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicense);
  try {
    await loadEngine();
  } on Object catch (error, stack) {
    // A missing library is an Error, not an Exception. Nothing works without
    // the engine, so say so instead of failing at the first measurement.
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    runApp(StartupFailureApp(error));
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        createSceneRendererProvider.overrideWithValue(createRenderer),
        roomScannerProvider.overrideWithValue(scanner),
        compassProvider.overrideWithValue(compass),
        fileOutletProvider.overrideWithValue(outlet),
        databaseProvider.overrideWith((ref) {
          final db = AppDatabase.onDevice();
          ref.onDispose(db.close);
          return db;
        }),
      ],
      child: const RoomTwinApp(),
    ),
  );
}

Stream<LicenseEntry> _fontLicense() async* {
  final text = await rootBundle.loadString(
    'packages/roomtwin_core/assets/fonts/Cairo-OFL.txt',
  );
  yield LicenseEntryWithLineBreaks(const ['Cairo'], text);
}
