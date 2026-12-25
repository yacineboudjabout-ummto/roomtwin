import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../model/design.dart';
import '../model/room.dart';

/// The room and furniture being edited, with the way back and forth through its edits.
@immutable
class EditorState {
  const EditorState(
    this.design, {
    this.past = const [],
    this.future = const [],
  });

  final Design design;

  Room get room => design.room;

  /// Earlier versions, oldest first.
  final List<Design> past;

  /// Undone versions, the next one to redo last.
  final List<Design> future;

  bool get canUndo => past.isNotEmpty;
  bool get canRedo => future.isNotEmpty;
}

/// Null once the project is gone.
final roomEditorProvider = AsyncNotifierProvider.autoDispose
    .family<RoomEditor, EditorState?, int>(RoomEditor.new);

/// Changes a room. Every change is saved immediately, so nothing is lost when
/// the app dies.
class RoomEditor extends AsyncNotifier<EditorState?> {
  RoomEditor(this.projectId);

  final int projectId;

  static const _maxSteps = 100;

  /// What the database holds, to return to if a save fails.
  EditorState? _stored;

  @override
  Future<EditorState?> build() async {
    final repository = ref.watch(projectRepositoryProvider);
    final design = await repository.loadDesign(projectId);
    if (design == null) return null;
    final gone = repository.watchProject(projectId).listen((detail) {
      if (detail == null) state = const AsyncData(null);
    });
    ref.onDispose(gone.cancel);
    return _stored = EditorState(design);
  }

  /// Changes the room only. See [editDesign].
  Future<void> edit(Room Function(Room room) change) =>
      editDesign((design) => design.copyWith(room: change(design.room)));

  /// Applies [change] and saves it. When [change] throws, nothing happens.
  Future<void> editDesign(Design Function(Design design) change) async {
    final now = state.value;
    if (now == null) return;
    final next = change(now.design);
    if (next == now.design) return;
    final past = [...now.past, now.design];
    await _show(
      EditorState(next, past: past.length > _maxSteps ? past.sublist(1) : past),
    );
  }

  Future<void> undo() async {
    final now = state.value;
    if (now == null || !now.canUndo) return;
    await _show(
      EditorState(
        now.past.last,
        past: now.past.sublist(0, now.past.length - 1),
        future: [...now.future, now.design],
      ),
    );
  }

  Future<void> redo() async {
    final now = state.value;
    if (now == null || !now.canRedo) return;
    await _show(
      EditorState(
        now.future.last,
        past: [...now.past, now.design],
        future: now.future.sublist(0, now.future.length - 1),
      ),
    );
  }

  Future<void> _show(EditorState next) async {
    state = AsyncData(next);
    try {
      await ref
          .read(projectRepositoryProvider)
          .saveDesign(projectId, next.design);
      _stored = next;
    } on Exception {
      if (ref.mounted) state = AsyncData(_stored);
      rethrow;
    }
  }
}
