import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:roomtwin_core/src/engine/generated/frb_generated.dart';

/// Loads the engine that the build hook compiled for this computer.
///
/// On a phone the library is found by name. Under `flutter test` it sits in
/// the package's build folder instead.
Future<void> initEngineForTest() {
  final name = Platform.isMacOS
      ? 'macos/roomtwin_engine.framework/roomtwin_engine'
      : 'linux/libroomtwin_engine.so';
  return EngineLibrary.init(
    externalLibrary: ExternalLibrary.open('build/native_assets/$name'),
  );
}
