import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../assistant/assistant.dart';
import '../assistant/http_assistant.dart';
import '../export/room_file.dart';
import '../light/compass.dart';
import '../rendering/scene_renderer.dart';
import '../scanning/room_scanner.dart';
import 'app_database.dart';
import 'preferences_repository.dart';
import 'project_repository.dart';

/// Set at startup, so tests can use an in-memory database.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('databaseProvider was not set at startup'),
);

/// Set at startup. This package does not know which 3D engine is used.
final createSceneRendererProvider = Provider<CreateSceneRenderer>(
  (ref) =>
      throw StateError('createSceneRendererProvider was not set at startup'),
);

/// Set at startup. This package does not know which AR system is used.
final roomScannerProvider = Provider<RoomScanner>(
  (ref) => throw StateError('roomScannerProvider was not set at startup'),
);

/// Set at startup. This package does not know how phones store or share files.
final fileOutletProvider = Provider<FileOutlet>(
  (ref) => throw StateError('fileOutletProvider was not set at startup'),
);

/// What day it is. Tests set their own.
final todayProvider = Provider.autoDispose((ref) => DateTime.now());

/// Set at startup.
final compassProvider = Provider<Compass>((ref) => const NoCompass());

final projectRepositoryProvider = Provider(
  (ref) => ProjectRepository(ref.watch(databaseProvider)),
);

final preferencesRepositoryProvider = Provider(
  (ref) => PreferencesRepository(ref.watch(databaseProvider)),
);

final projectsProvider = StreamProvider(
  (ref) => ref.watch(projectRepositoryProvider).watchProjects(),
);

/// For a picture of the room in the list. Every edit touches its project, so the
/// list, and with it this, is read again.
final roomPreviewProvider = FutureProvider.autoDispose.family((
  Ref ref,
  int id,
) {
  ref.watch(projectsProvider);
  return ref.watch(projectRepositoryProvider).loadDesign(id);
});

final projectProvider = StreamProvider.autoDispose.family(
  (Ref ref, int id) => ref.watch(projectRepositoryProvider).watchProject(id),
);

final preferencesProvider = StreamProvider(
  (ref) => ref.watch(preferencesRepositoryProvider).watch(),
);

/// Tests put their own in place of the server.
final connectAssistantProvider = Provider<Assistant Function(AssistantAccess)>(
  (ref) => HttpAssistant.new,
);

/// Null unless the user agreed. Nothing is ever sent without it.
final assistantProvider = Provider<Assistant?>((ref) {
  final preferences = ref.watch(preferencesProvider).value;
  final access = preferences?.assistantAccess;
  if (preferences == null || !preferences.agreedToAssistant || access == null) {
    return null;
  }
  return ref.watch(connectAssistantProvider)(access);
});
