import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/preferences_repository.dart';
import '../data/providers.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import '../units/display_measure.dart';

enum _Quantity { length, area }

/// A measured number followed by its margin on a yellow tag.
class MeasureText extends ConsumerWidget {
  const MeasureText.length(
    this.value,
    this.uncertainty, {
    super.key,
    this.style,
  }) : _quantity = _Quantity.length;

  const MeasureText.area(this.value, this.uncertainty, {super.key, this.style})
    : _quantity = _Quantity.area;

  /// Metres or square metres.
  final double value;
  final double uncertainty;
  final TextStyle? style;
  final _Quantity _quantity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = RoomTwinTokens.of(context);
    final text = Theme.of(context).textTheme;
    final unit =
        (ref.watch(preferencesProvider).value ?? const Preferences()).unit;
    final round = switch (_quantity) {
      _Quantity.length => displayLength,
      _Quantity.area => displayArea,
    };
    final shown = round(
      value,
      uncertainty,
      unit: unit,
      locale: l10n.localeName,
    );
    final (addUnit, addUnitToMargin) = switch ((_quantity, unit)) {
      (_Quantity.length, LengthUnit.centimetres) => (
        l10n.lengthCm,
        l10n.marginCm,
      ),
      (_Quantity.length, LengthUnit.inches) => (l10n.lengthIn, l10n.marginIn),
      (_Quantity.area, LengthUnit.centimetres) => (l10n.areaM2, l10n.marginM2),
      (_Quantity.area, LengthUnit.inches) => (l10n.areaFt2, l10n.marginFt2),
    };
    return MergeSemantics(
      child: Wrap(
        spacing: Gap.s,
        runSpacing: Gap.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(addUnit(shown.value), style: style ?? text.labelLarge),
          DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.tape,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                addUnitToMargin(shown.margin),
                style: text.labelMedium!.copyWith(color: tokens.onTape),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
