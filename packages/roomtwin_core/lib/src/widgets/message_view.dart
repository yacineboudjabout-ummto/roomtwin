import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'action_button.dart';

/// Fills a screen that has nothing to show yet, with one way forward.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.title,
    super.key,
    this.icon = Icons.meeting_room_outlined,
    this.body,
    this.actionLabel,
    this.onAction,
    this.secondLabel,
    this.onSecond,
    this.thirdLabel,
    this.onThird,
  });

  final String title;
  final IconData icon;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondLabel;
  final VoidCallback? onSecond;
  final String? thirdLabel;
  final VoidCallback? onThird;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final body = this.body;
    final actionLabel = this.actionLabel;
    final secondLabel = this.secondLabel;
    final thirdLabel = this.thirdLabel;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: Gap.xl),
            SignPatch(icon, size: 76),
            const SizedBox(height: Gap.xl),
            Text(title, style: text.headlineSmall),
            if (body != null) ...[
              const SizedBox(height: Gap.s),
              Text(
                body,
                style: text.bodyLarge!.copyWith(
                  color: RoomTwinTokens.of(context).pencil,
                ),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: Gap.xl),
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
            if (secondLabel != null) ...[
              const SizedBox(height: Gap.s),
              TextButton(onPressed: onSecond, child: Text(secondLabel)),
            ],
            if (thirdLabel != null)
              TextButton(onPressed: onThird, child: Text(thirdLabel)),
          ],
        ),
      ),
    );
  }
}
