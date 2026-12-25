import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/preferences_repository.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import '../units/display_measure.dart';

/// Writes measurements in the user's language and units.
@immutable
class MeasureFormat {
  const MeasureFormat(this.l10n, this.unit);

  factory MeasureFormat.watch(BuildContext context, WidgetRef ref) =>
      MeasureFormat(
        AppLocalizations.of(context),
        (ref.watch(preferencesProvider).value ?? const Preferences()).unit,
      );

  final AppLocalizations l10n;
  final LengthUnit unit;

  /// Metres, as text with units.
  DisplayMeasure length(double metres, double uncertainty) {
    final shown = displayLength(
      metres,
      uncertainty,
      unit: unit,
      locale: l10n.localeName,
    );
    return switch (unit) {
      LengthUnit.centimetres => DisplayMeasure(
        l10n.lengthCm(shown.value),
        l10n.marginCm(shown.margin),
      ),
      LengthUnit.inches => DisplayMeasure(
        l10n.lengthIn(shown.value),
        l10n.marginIn(shown.margin),
      ),
    };
  }

  /// Square metres, as text with units.
  DisplayMeasure area(double squareMetres, double uncertainty) {
    final shown = displayArea(
      squareMetres,
      uncertainty,
      unit: unit,
      locale: l10n.localeName,
    );
    return switch (unit) {
      LengthUnit.centimetres => DisplayMeasure(
        l10n.areaM2(shown.value),
        l10n.marginM2(shown.margin),
      ),
      LengthUnit.inches => DisplayMeasure(
        l10n.areaFt2(shown.value),
        l10n.marginFt2(shown.margin),
      ),
    };
  }

  /// Plan labels grow with the system text size, but only so far: beyond that
  /// they would cover the drawing. The list shows the same numbers in full.
  TextStyle planLabelStyle(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium!;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    return style.copyWith(fontSize: scaler.scale(style.fontSize!));
  }
}

/// A measured number followed by its margin on a yellow tag.
class MeasureText extends ConsumerWidget {
  const MeasureText.length(
    this.value,
    this.uncertainty, {
    super.key,
    this.style,
  }) : _isArea = false;

  const MeasureText.area(this.value, this.uncertainty, {super.key, this.style})
    : _isArea = true;

  /// Metres or square metres.
  final double value;
  final double uncertainty;
  final TextStyle? style;
  final bool _isArea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final format = MeasureFormat.watch(context, ref);
    final shown = _isArea
        ? format.area(value, uncertainty)
        : format.length(value, uncertainty);
    return MergeSemantics(
      child: Wrap(
        spacing: Gap.s,
        runSpacing: Gap.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(shown.value, style: style ?? text.labelLarge),
          MarginTag(shown.margin),
        ],
      ),
    );
  }
}

/// How far a number may be off. The only use of tape yellow.
class MarginTag extends StatelessWidget {
  const MarginTag(this.margin, {super.key});

  /// Text such as "±2 cm".
  final String margin;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.tape,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          margin,
          style: Theme.of(context).textTheme.labelMedium!
              .copyWith(color: tokens.onTape),
        ),
      ),
    );
  }
}
