import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Says why something was refused. Read aloud as soon as it appears.
class ProblemLine extends StatelessWidget {
  const ProblemLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = RoomTwinTokens.of(context).redline;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.s),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: color, size: 22),
            const SizedBox(width: Gap.s),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyMedium!
                    .copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
