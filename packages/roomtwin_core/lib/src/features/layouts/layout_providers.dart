import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/project_repository.dart';
import '../../data/providers.dart';
import '../../editor/room_editor.dart';
import '../../engine/layout_engine.dart';

/// Layouts the user kept, newest first.
final savedLayoutsProvider = StreamProvider.autoDispose
    .family<List<SavedLayout>, int>(
      (ref, projectId) =>
          ref.watch(projectRepositoryProvider).watchLayouts(projectId),
      retry: _never,
    );

/// What stands in the room now, then the kept layouts, all judged in the room
/// as it is today. Empty once the project is gone.
final judgedLayoutsProvider = FutureProvider.autoDispose
    .family<List<JudgedLayout>, int>((ref, projectId) async {
      final saved = await ref.watch(savedLayoutsProvider(projectId).future);
      final state = await ref.watch(roomEditorProvider(projectId).future);
      if (state == null) return const [];
      return judgeLayouts(state.design, [for (final s in saved) s.items]);
    }, retry: _never);

/// The suggestions for a room. Null once the project is gone.
final layoutSearchProvider = AsyncNotifierProvider.autoDispose
    .family<LayoutSearcher, LayoutAnswer?, int>(
      LayoutSearcher.new,
      retry: _never,
    );

/// Searches as soon as it is watched, and stops when nobody does any more.
class LayoutSearcher extends AsyncNotifier<LayoutAnswer?> {
  LayoutSearcher(this.projectId);

  final int projectId;
  LayoutFinder? _finder;
  var _seed = 1;
  EngineWishes? _wishes;

  /// From 0 to 1.
  double get progress => _finder?.progress ?? 0;

  @override
  Future<LayoutAnswer?> build() async {
    var isGone = false;
    ref.onDispose(() {
      isGone = true;
      _finder?.stop();
    });
    // Only read: using a layout must not start another search.
    final state = await ref.read(roomEditorProvider(projectId).future);
    if (state == null || isGone) return null;
    final finder = _finder = findLayouts(
      state.design,
      seed: _seed,
      wishes: _wishes,
    );
    return finder.run();
  }

  void stop() => _finder?.stop();

  /// Starts again. Another seed finds other layouts.
  void searchAgain() {
    _seed++;
    ref.invalidateSelf();
  }

  /// Starts again with what the user asked for. Null forgets it.
  void searchFor(EngineWishes? wishes) {
    if (wishes == null && _wishes == null) return;
    _wishes = wishes;
    ref.invalidateSelf();
  }
}

/// A broken room stays broken, so trying again by itself helps nobody.
Duration? _never(int count, Object error) => null;
