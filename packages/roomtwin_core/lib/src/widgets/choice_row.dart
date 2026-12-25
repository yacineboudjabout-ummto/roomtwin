import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Two or three choices side by side, stacked when the text is large.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
    this.label,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    final text = Theme.of(context).textTheme;
    final label = this.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.xs),
            child: Text(label, style: text.bodySmall),
          ),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            for (final MapEntry(key: value, value: name) in options.entries)
              Semantics(
                selected: value == selected,
                child: OutlinedButton(
                  onPressed: () => onSelected(value),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: value == selected ? tokens.action : null,
                    foregroundColor: value == selected
                        ? tokens.onAction
                        : tokens.ink,
                    side: BorderSide(
                      color: value == selected ? tokens.action : tokens.pencil,
                      width: 1.5,
                    ),
                  ),
                  child: Text(name),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
