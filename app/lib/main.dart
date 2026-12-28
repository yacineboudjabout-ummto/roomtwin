import 'package:roomtwin_core/roomtwin_core.dart';

import 'export/phone_files.dart';
import 'light/phone_compass.dart';
import 'rendering/thermion_scene_renderer.dart';
import 'scanning/arcore_room_scanner.dart';

Future<void> main() => startRoomTwin(
  createRenderer: ThermionSceneRenderer.create,
  scanner: ArCoreRoomScanner(),
  compass: PhoneCompass(),
  outlet: PhoneFiles(),
);
