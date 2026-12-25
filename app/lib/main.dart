import 'package:roomtwin_core/roomtwin_core.dart';

import 'rendering/thermion_scene_renderer.dart';

Future<void> main() =>
    startRoomTwin(createRenderer: ThermionSceneRenderer.create);
