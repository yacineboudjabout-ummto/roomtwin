import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Something to do, with a sign that is quicker to find than its words.
class ActionButton extends StatelessWidget {
  const ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isMain = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// The most likely next step. One per screen.
  final bool isMain;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 21),
        const SizedBox(width: Gap.s),
        Flexible(child: Text(label)),
      ],
    );
    return isMain
        ? FilledButton(onPressed: onPressed, child: child)
        : OutlinedButton(onPressed: onPressed, child: child);
  }
}

/// A sign on a soft round patch.
class SignPatch extends StatelessWidget {
  const SignPatch(this.icon, {this.color, this.size = 44, super.key});

  final IconData icon;

  /// Of the patch.
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? tokens.actionSoft,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(
        icon,
        size: size * 0.54,
        color: color == null ? tokens.action : tokens.ink,
      ),
    );
  }
}
