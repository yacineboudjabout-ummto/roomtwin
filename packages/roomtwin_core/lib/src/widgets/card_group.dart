import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Rows that belong together on one white card, under a title.
class CardGroup extends StatelessWidget {
  const CardGroup({
    required this.title,
    required this.icon,
    required this.children,
    super.key,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: Gap.xs,
              bottom: Gap.s,
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: tokens.action),
                const SizedBox(width: Gap.s),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: tokens.sheet,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, child) in children.indexed) ...[
                  if (index > 0)
                    Divider(
                      height: 1,
                      indent: Gap.l,
                      endIndent: Gap.l,
                      color: tokens.pencil.withValues(alpha: 0.18),
                    ),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
