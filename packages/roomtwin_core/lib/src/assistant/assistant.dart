import 'package:flutter/foundation.dart';

import '../engine/layout_engine.dart';
import '../model/design.dart';

/// Why the assistant gave no answer.
enum AssistantProblem {
  offline,
  wrongCode,

  /// The server has no key, or one that does not work.
  notSetUp,
  busy,
  tooMany,
  refused,
  unusable,
}

class AssistantException implements Exception {
  const AssistantException(this.problem, [this.detail]);

  final AssistantProblem problem;

  /// For logs. Never holds what the user wrote.
  final String? detail;

  @override
  String toString() => 'AssistantException: ${problem.name} ${detail ?? ''}';
}

/// What a wish means for the layout engine. It holds no positions.
@immutable
class UnderstoodWish {
  const UnderstoodWish({required this.wishes, this.notPossible});

  final EngineWishes wishes;

  /// What the layout engine cannot do, in the words of the AI.
  final String? notPossible;

  /// Whether another search would find anything else.
  bool get changesLayouts =>
      wishes.list.isNotEmpty || wishes.weights != usualWeights;
}

const usualWeights = EngineWeights(
  ergonomics: 1,
  movement: 1,
  light: 1,
  airflow: 1,
  appearance: 1,
);

/// Turns words into settings, and reasons into friendlier words. It never
/// decides where anything stands.
abstract interface class Assistant {
  /// Whether the address and the code are right. Throws an
  /// [AssistantException] if not. Costs nothing and sends nothing else.
  Future<void> check();

  /// Throws an [AssistantException]. [spots] are where the items stand now.
  Future<UnderstoodWish> understand(
    String wish, {
    required Design design,
    required List<EngineSpot> spots,
    required String language,
  });

  /// Says the same as [better] and [worse]. Throws an [AssistantException].
  Future<String> explain({
    required List<String> better,
    required List<String> worse,
    required String language,
  });
}

/// Where the server is, and the code that opens it. The code is not the API
/// key: that never leaves the server.
@immutable
class AssistantAccess {
  const AssistantAccess({required this.address, required this.code});

  final Uri address;
  final String code;

  @override
  bool operator ==(Object other) =>
      other is AssistantAccess &&
      other.address == address &&
      other.code == code;

  @override
  int get hashCode => Object.hash(address, code);
}

/// Reads what the user typed. Null unless nobody on the way can read what is
/// sent: `http` is only allowed to this phone itself, for testing.
Uri? serverAddress(String text) {
  final uri = Uri.tryParse(text.trim());
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  if (uri.hasQuery || uri.hasFragment) return null;
  final isHere = uri.host == 'localhost' || uri.host == '127.0.0.1';
  if (uri.scheme != 'https' && !(uri.scheme == 'http' && isHere)) return null;
  final path = uri.path.endsWith('/')
      ? uri.path.substring(0, uri.path.length - 1)
      : uri.path;
  return uri.replace(path: path);
}
