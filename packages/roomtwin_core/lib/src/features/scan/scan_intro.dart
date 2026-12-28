import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';

/// Explains a scan before the camera opens. Names Google, because ARCore's
/// terms ask for it.
class ScanIntro extends StatelessWidget {
  const ScanIntro({
    required this.onStart,
    required this.onDraw,
    required this.onPrivacyPolicy,
    super.key,
  });

  final VoidCallback onStart;
  final VoidCallback onDraw;
  final VoidCallback onPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final steps = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.scanIntroTitle, style: text.headlineSmall),
        const SizedBox(height: Gap.xl),
        for (final (icon, step) in [
          (Icons.directions_walk, l10n.scanStep1),
          (Icons.add_location_alt_outlined, l10n.scanStep2),
          (Icons.height, l10n.scanStep3),
          (Icons.weekend_outlined, l10n.tipEdges),
          (Icons.straighten, l10n.scanAccuracy),
          (Icons.lock_outline, l10n.scanPrivacy),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.l),
            child: MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SignPatch(icon),
                  const SizedBox(width: Gap.l),
                  Expanded(child: Text(step, style: text.bodyLarge)),
                ],
              ),
            ),
          ),
        const SizedBox(height: Gap.s),
        Text(l10n.arNotice, style: text.bodySmall),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: onPrivacyPolicy,
            child: Text(l10n.googlePrivacyPolicy),
          ),
        ),
      ],
    );
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.s, Gap.xl, Gap.l),
              child: steps,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.s, Gap.xl, Gap.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ActionButton(
                  icon: Icons.view_in_ar,
                  label: l10n.startScan,
                  isMain: true,
                  onPressed: onStart,
                ),
                TextButton(onPressed: onDraw, child: Text(l10n.drawRoom)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
