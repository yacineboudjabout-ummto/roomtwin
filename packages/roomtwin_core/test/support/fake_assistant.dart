import 'dart:async';

import 'package:roomtwin_core/src/assistant/assistant.dart';
import 'package:roomtwin_core/src/assistant/messages.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';

/// Answers from a list, and remembers what it was sent.
class FakeAssistant implements Assistant {
  AssistantAccess? access;

  /// Thrown instead of any answer.
  AssistantProblem? problem;
  UnderstoodWish understood = const UnderstoodWish(
    wishes: EngineWishes(weights: usualWeights, list: []),
  );
  String words = 'Your desk gets better light.';

  /// Set to keep the app waiting.
  Completer<void>? wait;
  final sent = <Map<String, Object>>[];
  var checks = 0;

  Future<void> _answer() async {
    await wait?.future;
    if (problem case final problem?) throw AssistantException(problem);
  }

  @override
  Future<void> check() {
    checks++;
    return _answer();
  }

  @override
  Future<UnderstoodWish> understand(
    String wish, {
    required Design design,
    required List<EngineSpot> spots,
    required String language,
  }) async {
    sent.add(
      wishMessage(wish, design: design, spots: spots, language: language),
    );
    await _answer();
    return understood;
  }

  @override
  Future<String> explain({
    required List<String> better,
    required List<String> worse,
    required String language,
  }) async {
    sent.add(explainMessage(better: better, worse: worse, language: language));
    await _answer();
    return words;
  }
}

final access = AssistantAccess(
  address: Uri.parse('https://room.example'),
  code: 'a-code-for-tests',
);

/// Someone who agreed.
Preferences agreed({
  String language = 'en',
  ThemeChoice theme = ThemeChoice.system,
}) => Preferences(
  languageCode: language,
  theme: theme,
  agreedToAssistant: true,
  assistantAccess: access,
);
