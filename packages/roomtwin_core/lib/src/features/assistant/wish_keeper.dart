import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../assistant/assistant.dart';
import '../../engine/layout_engine.dart';
import '../../model/design.dart';

@immutable
class WishState {
  const WishState({this.isAsking = false, this.problem, this.understood});

  final bool isAsking;
  final AssistantProblem? problem;

  /// What the suggestions follow now. Null when nothing was asked.
  final UnderstoodWish? understood;
}

/// The wish for one room, while its layouts are on the screen.
final wishProvider = NotifierProvider.autoDispose
    .family<WishKeeper, WishState, int>(WishKeeper.new);

class WishKeeper extends Notifier<WishState> {
  WishKeeper(this.projectId);

  final int projectId;

  @override
  WishState build() => const WishState();

  /// Returns what was understood, or null when something went wrong. An earlier
  /// wish stays until a new one is understood.
  Future<UnderstoodWish?> ask(
    Assistant assistant,
    String wish, {
    required Design design,
    required List<EngineSpot> spots,
    required String language,
  }) async {
    final before = state.understood;
    state = WishState(isAsking: true, understood: before);
    try {
      final understood = await assistant.understand(
        wish,
        design: design,
        spots: spots,
        language: language,
      );
      if (!ref.mounted) return null;
      state = WishState(understood: understood);
      return understood;
    } on AssistantException catch (error) {
      if (ref.mounted) {
        state = WishState(problem: error.problem, understood: before);
      }
      return null;
    }
  }

  void forget() => state = const WishState();
}
