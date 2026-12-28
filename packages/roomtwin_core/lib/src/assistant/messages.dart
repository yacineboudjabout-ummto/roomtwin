import '../engine/layout_engine.dart';
import '../furniture/catalog.dart' show kindOf;
import '../model/design.dart';
import '../model/room.dart';
import 'assistant.dart';

const longestWish = 500;

/// Everything that is sent for a wish, and nothing else. The app shows exactly
/// this when asked what is sent.
Map<String, Object> wishMessage(
  String wish, {
  required Design design,
  required List<EngineSpot> spots,
  required String language,
}) {
  final room = design.room;
  double span(double Function(Corner corner) along) {
    final all = room.corners.map(along);
    return all.reduce((a, b) => a > b ? a : b) -
        all.reduce((a, b) => a < b ? a : b);
  }

  int count(OpeningKind kind) =>
      room.openings.where((o) => o.kind == kind).length;

  return {
    'language': language,
    'wish': wish.trim(),
    'room': {
      'width': _metres(span((c) => c.x)),
      'depth': _metres(span((c) => c.z)),
      'windows': count(OpeningKind.window),
      'doors': count(OpeningKind.door),
    },
    'items': [
      for (final (index, item) in design.items.indexed)
        {
          'kind': kindOf(item.catalogId).name,
          'width': _metres(item.size.width),
          'depth': _metres(item.size.depth),
          'height': _metres(item.size.height),
          'spot': spots[index].name,
          'locked': item.locked,
        },
    ],
  };
}

Map<String, Object> explainMessage({
  required List<String> better,
  required List<String> worse,
  required String language,
}) => {'language': language, 'better': better, 'worse': worse};

double _metres(double value) => (value * 100).round() / 100;

/// Reads the answer to a wish. Believes nothing: throws a [FormatException] for
/// everything the layout engine would not take.
UnderstoodWish readUnderstood(Object? json, {required int items}) {
  final weights = _map(_map(json)['weights']);
  double weight(String name) {
    final value = weights[name];
    if (value is! num || !(value >= 0.25 && value <= 4)) {
      throw FormatException('weight $name');
    }
    return value.toDouble();
  }

  int item(Object? value) => value is int && value >= 0 && value < items
      ? value
      : throw const FormatException('item');

  final list = _map(json)['wishes'];
  if (list is! List || list.length > 12) throw const FormatException('wishes');
  final note = _map(json)['notPossible'];
  if (note is! String?) throw const FormatException('notPossible');
  return UnderstoodWish(
    wishes: EngineWishes(
      weights: EngineWeights(
        ergonomics: weight('ergonomics'),
        movement: weight('movement'),
        light: weight('light'),
        airflow: weight('airflow'),
        appearance: weight('appearance'),
      ),
      list: [
        for (final wish in list.map(_map))
          switch (_kinds[wish['kind']]) {
            EngineWishKind.stay => EngineWish(
              kind: EngineWishKind.stay,
              item: item(wish['item']),
            ),
            final EngineWishKind kind
                when kind == EngineWishKind.at ||
                    kind == EngineWishKind.notAt =>
              EngineWish(
                kind: kind,
                item: item(wish['item']),
                spot:
                    EngineSpot.values.asNameMap()[wish['spot']] ??
                    (throw const FormatException('spot')),
              ),
            final EngineWishKind kind => EngineWish(
              kind: kind,
              item: item(wish['item']),
              partner: item(wish['other']),
            ),
            null => throw const FormatException('kind'),
          },
      ],
    ),
    notPossible: _short(note),
  );
}

const _kinds = {
  'stay': EngineWishKind.stay,
  'at': EngineWishKind.at,
  'not_at': EngineWishKind.notAt,
  'near': EngineWishKind.near,
  'apart': EngineWishKind.apart,
};

/// Reads friendly words. Throws a [FormatException] when they hold a number that
/// is not in the [notes] they were made from.
String readExplanation(Object? json, {required List<String> notes}) {
  final value = _map(json)['text'];
  final text = _short(value is String ? value : null);
  if (text == null) throw const FormatException('text');
  final known = notes.expand(numbersIn).toSet();
  if (!known.containsAll(numbersIn(text))) {
    throw const FormatException('a number that nobody calculated');
  }
  return text;
}

/// Every number in a sentence, written the same way whatever the language.
Iterable<String> numbersIn(String text) {
  final plain = text.replaceAllMapped(RegExp('[\u0660-\u0669\u066b]'), (m) {
    final code = m[0]!.codeUnitAt(0);
    return code == 0x66b ? '.' : '${code - 0x660}';
  });
  return RegExp(r'\d+(?:[.,]\d+)?')
      .allMatches(plain)
      .map((m) => m[0]!.replaceAll(',', '.'));
}

String? _short(String? text) {
  final trimmed = text?.trim() ?? '';
  if (trimmed.length > 600) throw const FormatException('too long');
  return trimmed.isEmpty ? null : trimmed;
}

Map<String, Object?> _map(Object? json) => json is Map<String, Object?>
    ? json
    : throw const FormatException('not an object');
