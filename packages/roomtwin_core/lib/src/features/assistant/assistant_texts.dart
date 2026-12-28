import '../../assistant/assistant.dart';
import '../../engine/layout_engine.dart';
import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/item.dart';

/// What went wrong, and what to do about it.
String assistantProblemText(AppLocalizations l10n, AssistantProblem problem) =>
    switch (problem) {
      AssistantProblem.offline => l10n.assistantOffline,
      AssistantProblem.wrongCode => l10n.assistantWrongCode,
      AssistantProblem.notSetUp => l10n.assistantNotSetUp,
      AssistantProblem.busy => l10n.assistantBusy,
      AssistantProblem.tooMany => l10n.assistantTooMany,
      AssistantProblem.refused => l10n.assistantRefused,
      AssistantProblem.unusable => l10n.assistantUnusable,
    };

/// One wish in words.
String wishText(AppLocalizations l10n, List<Item> items, EngineWish wish) {
  String name(int index) => itemName(l10n, items[index]);
  final item = name(wish.item);
  return switch ((wish.kind, wish.spot)) {
    (EngineWishKind.stay, _) => l10n.wishStay(item),
    (EngineWishKind.near, _) => l10n.wishNear(item, name(wish.partner!)),
    (EngineWishKind.apart, _) => l10n.wishApart(item, name(wish.partner!)),
    (EngineWishKind.at, EngineSpot.window) => l10n.wishAtWindow(item),
    (EngineWishKind.at, EngineSpot.corner) => l10n.wishAtCorner(item),
    (EngineWishKind.at, EngineSpot.wall) => l10n.wishAtWall(item),
    (EngineWishKind.at, EngineSpot.middle) => l10n.wishAtMiddle(item),
    (EngineWishKind.notAt, EngineSpot.window) => l10n.wishNotWindow(item),
    (EngineWishKind.notAt, EngineSpot.corner) => l10n.wishNotCorner(item),
    (EngineWishKind.notAt, EngineSpot.wall) => l10n.wishNotWall(item),
    (EngineWishKind.notAt, EngineSpot.middle) => l10n.wishNotMiddle(item),
    (EngineWishKind.at || EngineWishKind.notAt, null) =>
      throw ArgumentError.value(wish, 'wish', 'has no spot'),
  };
}

/// What counts more and less than usual, each as one line.
List<String> weightTexts(AppLocalizations l10n, EngineWeights weights) {
  final all = [
    (l10n.scoreErgonomics, weights.ergonomics),
    (l10n.scoreMovement, weights.movement),
    (l10n.scoreLight, weights.light),
    (l10n.scoreAirflow, weights.airflow),
    (l10n.scoreAppearance, weights.appearance),
  ];
  String names(bool Function(double weight) test) => [
    for (final (name, weight) in all)
      if (test(weight)) name,
  ].join(l10n.localeName == 'ar' ? '، ' : ', ');
  final (more, less) = (names((w) => w > 1), names((w) => w < 1));
  return [
    if (more.isNotEmpty) l10n.countsMore(more),
    if (less.isNotEmpty) l10n.countsLess(less),
  ];
}
