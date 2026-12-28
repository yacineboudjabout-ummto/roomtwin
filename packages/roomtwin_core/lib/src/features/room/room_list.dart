import 'package:material_ui/material_ui.dart';

import '../../engine/room_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/room.dart';
import '../../theme/tokens.dart';
import '../../widgets/card_group.dart';
import '../../widgets/measure_text.dart';
import 'item_panel.dart';
import 'sheets.dart';

/// Every measurement as text. Everything the plan can edit by touch can be
/// edited here too, with a screen reader or very large text.
class RoomList extends StatelessWidget {
  const RoomList({
    required this.room,
    required this.report,
    required this.onEditWall,
    required this.onEditOpening,
    required this.onEditCeiling,
    required this.items,
    required this.onOpenItem,
    super.key,
  });

  final Room room;
  final OutlineReport report;
  final ValueChanged<int> onEditWall;
  final ValueChanged<int> onEditOpening;
  final VoidCallback onEditCeiling;

  /// Name and answer of each piece of furniture.
  final List<(String, ItemAnswer)> items;
  final ValueChanged<int> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: Gap.xl),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          child: Text(l10n.marginMeaning, style: text.bodySmall),
        ),
        CardGroup(
          title: l10n.walls,
          icon: Icons.straighten,
          children: [
            for (final (index, wall) in report.walls.indexed)
              _Row(
                label: room.guessedWalls.contains(index)
                    ? '${l10n.wallNumber(index + 1)} (${l10n.guessedMark})'
                    : l10n.wallNumber(index + 1),
                measure: MeasureText.length(wall.value, wall.uncertainty),
                onTap: () => onEditWall(index),
              ),
            _Row(
              label: l10n.ceilingHeight,
              measure: MeasureText.length(
                room.ceilingHeight.value,
                room.ceilingHeight.uncertainty,
              ),
              onTap: onEditCeiling,
            ),
          ],
        ),
        if (room.openings.isNotEmpty)
          CardGroup(
            title: l10n.openings,
            icon: Icons.sensor_door_outlined,
            children: [
              for (final (index, opening) in room.openings.indexed)
                _Row(
                  label:
                      '${openingName(l10n, opening.kind)}, '
                      '${l10n.wallNumber(opening.wallIndex + 1)}',
                  measure: MeasureText.length(opening.width, typedUncertainty),
                  onTap: () => onEditOpening(index),
                ),
            ],
          ),
        if (items.isNotEmpty)
          CardGroup(
            title: l10n.furniture,
            icon: Icons.chair_outlined,
            children: [
              for (final (index, (name, answer)) in items.indexed)
                _Row(
                  label: name,
                  measure: AnswerLine(answer, style: text.bodyMedium),
                  onTap: () => onOpenItem(index),
                ),
            ],
          ),
      ],
    );
  }
}

/// Label and number side by side, or stacked when the text is large.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.measure, required this.onTap});

  final String label;
  final Widget measure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.m),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Gap.l,
            children: [Text(label), measure],
          ),
        ),
      ),
    ),
  );
}
