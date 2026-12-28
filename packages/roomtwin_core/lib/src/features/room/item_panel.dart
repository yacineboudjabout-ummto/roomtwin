import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/furniture_engine.dart';
import '../../furniture/catalog.dart';
import '../../furniture/fit_text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../theme/tokens.dart';
import '../../widgets/measure_text.dart';

/// What can be done with an item.
class ItemActions {
  const ItemActions({
    required this.editSize,
    required this.rotate,
    required this.toggleLock,
    required this.duplicate,
    required this.remove,
    this.changeLight,
  });

  final Future<void> Function() editSize;
  final Future<void> Function() rotate;
  final Future<void> Function() toggleLock;
  final Future<void> Function() duplicate;
  final Future<void> Function() remove;

  /// Null for things that are no lamps.
  final Future<void> Function()? changeLight;
}

/// The headline about an item: an icon, words, and how sure they are.
@immutable
class ItemAnswer {
  const ItemAnswer(
    this.icon,
    this.title,
    this.margin, {
    this.isProblem = false,
  });

  /// Being in the wrong place comes first, unless no place would do.
  factory ItemAnswer.of(
    AppLocalizations l10n,
    MeasureFormat format,
    Design design,
    EngineFit fit,
  ) {
    final text = describeFit(
      margin: fit.margin,
      uncertainty: fit.uncertainty,
      axis: fit.axis,
      verdict: fit.verdict,
      format: format,
    );
    final overlap = fit.overlap;
    if (overlap != null && text.verdict != EngineVerdict.tooBig) {
      final by = format.length(overlap.by, fit.uncertainty).value;
      final other = overlap.item;
      return ItemAnswer(
        Icons.open_with,
        other == null
            ? l10n.overlapsWall(by)
            : l10n.overlapsItem(itemName(l10n, design.items[other]), by),
        null,
        isProblem: true,
      );
    }
    return switch (text.verdict) {
      EngineVerdict.fits => ItemAnswer(Icons.check, text.title, text.margin),
      EngineVerdict.tight => ItemAnswer(
        Icons.compress,
        text.title,
        text.margin,
      ),
      EngineVerdict.tooBig => ItemAnswer(
        Icons.close,
        text.title,
        text.margin,
        isProblem: true,
      ),
    };
  }

  final IconData icon;
  final String title;

  /// Null when the words are not about a measured space.
  final String? margin;
  final bool isProblem;
}

/// What else is wrong with where an item stands, in words.
List<String> itemWarnings(
  AppLocalizations l10n,
  MeasureFormat format,
  EngineFit fit,
) => [
  if (fit.blocksDoor != null) l10n.blocksDoor,
  if (fit.coversWindow case final window?)
    l10n.coversWindow(format.length(window.by, fit.uncertainty).value),
  if (fit.sticksOut case final sticksOut?)
    l10n.sticksOut(format.length(sticksOut, fit.uncertainty).value),
];

/// Everything about one item: does it fit, does it get in, and what to do.
class ItemPanel extends ConsumerWidget {
  const ItemPanel({
    required this.design,
    required this.index,
    required this.fit,
    required this.actions,
    required this.onMeasureWall,
    this.glare = const [],
    super.key,
    this.isDragging = false,
  });

  final Design design;
  final int index;
  final EngineFit fit;
  final ItemActions actions;
  final Future<void> Function(int wall) onMeasureWall;

  /// When light disturbs this screen, in words.
  final List<String> glare;

  /// Shows only the answer. The buttons keep their space, so nothing jumps.
  final bool isDragging;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final format = MeasureFormat.watch(context, ref);
    final text = Theme.of(context).textTheme;
    final tokens = RoomTwinTokens.of(context);
    final item = design.items[index];
    final answer = ItemAnswer.of(l10n, format, design, fit);
    final isTight = answer.icon == Icons.compress;
    final wall = isTight ? fit.settledBy : null;
    final warnings = [...itemWarnings(l10n, format, fit), ...glare];
    final changeLight = actions.changeLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(itemName(l10n, item), style: text.bodySmall),
        AnswerLine(answer),
        if (isTight)
          Text(
            wall == null ? l10n.fitTightHelp : l10n.fitTightWall(wall + 1),
            style: text.bodySmall,
          ),
        for (final warning in warnings)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: tokens.redline,
                ),
                const SizedBox(width: Gap.s),
                Expanded(child: Text(warning, style: text.bodyMedium)),
              ],
            ),
          ),
        if (needsDelivery(item))
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Text(_delivery(l10n, format), style: text.bodySmall),
          ),
        Padding(
          padding: const EdgeInsets.only(top: Gap.m),
          child: Visibility(
            visible: !isDragging,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: _buttons(
              l10n,
              isLocked: item.locked,
              wall: wall,
              changeLight: changeLight,
            ),
          ),
        ),
      ],
    );
  }

  String _delivery(AppLocalizations l10n, MeasureFormat format) {
    final report = checkDelivery(design, index);
    if (report == null) return l10n.deliveryNoDoor;
    final space = format.length(report.margin.abs(), report.uncertainty).value;
    final answer = switch (report.verdict) {
      EngineVerdict.fits when report.tilted => l10n.deliveryTilted(space),
      EngineVerdict.fits => l10n.deliveryYes(space),
      EngineVerdict.tight => l10n.deliveryTight,
      EngineVerdict.tooBig => l10n.deliveryNo(space),
    };
    return '$answer ${l10n.deliveryEstimate}';
  }

  Widget _buttons(
    AppLocalizations l10n, {
    required bool isLocked,
    required int? wall,
    required Future<void> Function()? changeLight,
  }) => Wrap(
    spacing: Gap.s,
    runSpacing: Gap.s,
    children: [
      if (wall != null)
        FilledButton(
          onPressed: () => unawaited(onMeasureWall(wall)),
          child: Text(l10n.measureWall(wall + 1)),
        )
      else
        FilledButton(
          onPressed: () => unawaited(actions.editSize()),
          child: Text(l10n.editSize),
        ),
      for (final (label, action) in [
        if (changeLight != null) (l10n.changeLight, changeLight),
        if (wall != null) (l10n.editSize, actions.editSize),
        if (!isLocked) (l10n.rotate, actions.rotate),
        (isLocked ? l10n.unlock : l10n.lock, actions.toggleLock),
        (l10n.duplicate, actions.duplicate),
        (l10n.remove, actions.remove),
      ])
        OutlinedButton(
          onPressed: () => unawaited(action()),
          child: Text(label),
        ),
    ],
  );
}

/// One answer: icon, words and the yellow margin tag.
class AnswerLine extends StatelessWidget {
  const AnswerLine(this.answer, {super.key, this.style});

  final ItemAnswer answer;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    final style = this.style ?? Theme.of(context).textTheme.titleMedium!;
    final color = answer.isProblem ? tokens.redline : tokens.ink;
    final margin = answer.margin;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(answer.icon, size: 22, color: color),
          ),
          const SizedBox(width: Gap.s),
          Expanded(
            child: Wrap(
              spacing: Gap.s,
              runSpacing: Gap.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(answer.title, style: style.copyWith(color: color)),
                if (margin != null) MarginTag(margin),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
