import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/assistant/assistant_screen.dart';
import '../features/export/export_screen.dart';
import '../features/layouts/layouts_screen.dart';
import '../features/new_room/new_room_screen.dart';
import '../features/projects/rooms_screen.dart';
import '../features/room/room_screen.dart';
import '../features/scan/scan_screen.dart';
import '../features/settings/settings_screen.dart';

abstract final class Routes {
  static const rooms = '/';
  static const settings = '/settings';
  static const assistant = '/settings/assistant';
  static const newRoom = '/new';
  static const scan = '/scan';
  static String room(int id) => '/rooms/$id';
  static String layouts(int id) => '/rooms/$id/layouts';
  static String export(int id) => '/rooms/$id/export';
}

final routerProvider = Provider((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: Routes.rooms,
        builder: (_, _) => const RoomsScreen(),
        routes: [
          GoRoute(
            path: 'rooms/:id',
            // An id that is not a number matches no room, and says so.
            builder: (_, state) => RoomScreen(
              projectId: int.tryParse(state.pathParameters['id']!) ?? -1,
            ),
            routes: [
              GoRoute(
                path: 'layouts',
                builder: (_, state) => LayoutsScreen(
                  projectId: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
              GoRoute(
                path: 'export',
                builder: (_, state) => ExportScreen(
                  projectId: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
            ],
          ),
          GoRoute(path: 'new', builder: (_, _) => const NewRoomScreen()),
          GoRoute(path: 'scan', builder: (_, _) => const ScanScreen()),
          GoRoute(
            path: 'settings',
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'assistant',
                builder: (_, _) => const AssistantScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
