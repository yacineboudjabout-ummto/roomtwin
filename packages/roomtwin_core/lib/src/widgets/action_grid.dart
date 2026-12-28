import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'action_button.dart';

/// A sign, its words, and what happens.
typedef GridAction = (IconData, String, Future<void> Function());

/// Everything that can be done now, in equal tiles. The first is the most
/// likely one.
class ActionGrid extends StatelessWidget {
  const ActionGrid(this.actions, {super.key});

  final List<GridAction> actions;

  @override
  Widget build(BuildContext context) {
    // Large words need the full width.
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Wrap(
        spacing: Gap.s,
        runSpacing: Gap.s,
        children: [
          for (final (index, (icon, label, action)) in actions.indexed)
            ActionButton(
              icon: icon,
              label: label,
              isMain: index == 0,
              onPressed: () => unawaited(action()),
            ),
        ],
      );
    }
    final columns = actions.length == 4 ? 2 : 3;
    return Column(
      spacing: Gap.s,
      children: [
        for (var row = 0; row * columns < actions.length; row++)
          IntrinsicHeight(
            child: Row(
              spacing: Gap.s,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, action)
                    in actions.indexed.skip(row * columns).take(columns))
                  Expanded(
                    child: _Tile(
                      action,
                      isMain: index == 0,
                      // Two in a row have room for words beside the sign.
                      isWide:
                          columns == 2 || actions.length - row * columns < 3,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.action, {required this.isMain, required this.isWide});

  final GridAction action;
  final bool isMain;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final (icon, label, run) = action;
    final words = Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 14, height: 1.25),
    );
    final child = isWide
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 21),
              const SizedBox(width: Gap.s),
              Flexible(child: words),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 23),
              const SizedBox(height: Gap.xs),
              words,
            ],
          );
    const padding = EdgeInsets.symmetric(horizontal: 6, vertical: 10);
    void press() => unawaited(run());
    return isMain
        ? FilledButton(
            style: FilledButton.styleFrom(padding: padding),
            onPressed: press,
            child: child,
          )
        : OutlinedButton(
            style: OutlinedButton.styleFrom(padding: padding),
            onPressed: press,
            child: child,
          );
  }
}
