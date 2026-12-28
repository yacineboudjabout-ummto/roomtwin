import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'choice_row.dart';

/// Switches between views of the same thing. Always in the same place.
class ModeBar<T> extends StatelessWidget {
  const ModeBar({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Map<T, (IconData, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    // Large words need rows of their own.
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return ChoiceRow(
        selected: selected,
        onSelected: onSelected,
        options: {
          for (final MapEntry(:key, value: (_, name)) in options.entries)
            key: name,
        },
      );
    }
    final tokens = RoomTwinTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Gap.xs),
      decoration: BoxDecoration(
        color: tokens.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          for (final MapEntry(key: value, value: (icon, name))
              in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: Material(
                  color: value == selected ? tokens.action : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelected(value),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: 21,
                            color: value == selected
                                ? tokens.onAction
                                : tokens.pencil,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              name,
                              textAlign: TextAlign.center,
                              style: text.labelMedium!.copyWith(
                                color: value == selected
                                    ? tokens.onAction
                                    : tokens.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
