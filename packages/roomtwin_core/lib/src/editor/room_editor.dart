import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../model/room.dart';

/// The room being edited, with the way back and forth through its edits.
@immutable
class EditorState {
  const EditorState(this.room, {this.past = const [], this.future = const []});

  final Room room;

  /// Earlier versions, oldest first.
  final List<Room> past;

  /// Undone versions, the next one to redo last.
  final List<Room> future;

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
    final project = ref
        .watch(projectRepositoryProvider)
        .watchProject(projectId)
        .asBroadcastStream();
    final first = await project.first;
    if (first == null) return null;
    final gone = project.listen((detail) {
      if (detail == null) state = const AsyncData(null);
    });
    ref.onDispose(gone.cancel);
    return _stored = EditorState(first.room);
  }

  /// Applies [change] and saves it. When [change] throws, nothing happens.
  Future<void> edit(Room Function(Room room) change) async {
    final now = state.value;
    if (now == null) return;
    final next = change(now.room);
    if (next == now.room) return;
    final past = [...now.past, now.room];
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
        future: [...now.future, now.room],
      ),
    );
  }

  Future<void> redo() async {
    final now = state.value;
    if (now == null || !now.canRedo) return;
    await _show(
      EditorState(
        now.future.last,
        past: [...now.past, now.room],
        future: now.future.sublist(0, now.future.length - 1),
      ),
    );
  }

  Future<void> _show(EditorState next) async {
    state = AsyncData(next);
    try {
      await ref.read(projectRepositoryProvider).saveRoom(projectId, next.room);
      _stored = next;
    } on Exception {
      if (ref.mounted) state = AsyncData(_stored);
      rethrow;
    }
  }
}
