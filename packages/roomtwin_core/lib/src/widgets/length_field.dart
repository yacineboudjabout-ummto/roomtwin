import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../units/display_measure.dart';
import '../units/length_input.dart';
import 'measure_text.dart';

/// Text being typed as a length, and the length it means.
class LengthController {
  LengthController();

  /// Starts with [metres], shown the way the user reads lengths. The exact
  /// value is kept until the text changes.
  LengthController.of(double metres, MeasureFormat format) {
    _show(metres, format);
  }

  /// Changes the starting value, unless the user already typed something.
  void suggest(double metres, MeasureFormat format) {
    if (_original?.text == text.text) _show(metres, format);
  }

  void _show(double metres, MeasureFormat format) {
    text.text = displayLength(
      metres,
      0.001,
      unit: format.unit,
      locale: format.l10n.localeName,
    ).value;
    _original = (text: text.text, metres: metres);
  }

  final text = TextEditingController();
  ({String text, double metres})? _original;

  /// Null when the text is not a length.
  double? read(LengthUnit unit) {
    final original = _original;
    if (original != null && original.text == text.text) return original.metres;
    return parseLength(text.text, unit);
  }

  /// So that typing replaces the old number.
  void selectAll() => text.selection = TextSelection(
    baseOffset: 0,
    extentOffset: text.text.length,
  );

  void dispose() => text.dispose();
}

class LengthField extends ConsumerWidget {
  const LengthField({
    required this.controller,
    required this.label,
    super.key,
    this.help,
    this.showError = false,
    this.allowZero = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  final LengthController controller;
  final String label;
  final String? help;

  /// Complains about unreadable text. Off until the user tries to save.
  final bool showError;

  /// False for sizes, true for distances.
  final bool allowZero;
  final bool autofocus;
  final VoidCallback? onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unit = MeasureFormat.watch(context, ref).unit;
    final metres = controller.read(unit);
    final isWrong =
        showError && (metres == null || (metres == 0 && !allowZero));
    final (suffix, example, keyboard) = switch (unit) {
      LengthUnit.centimetres => (
        l10n.unitCm,
        l10n.typeCm,
        const TextInputType.numberWithOptions(decimal: true),
      ),
      // Feet marks and fractions need the full keyboard.
      LengthUnit.inches => (l10n.unitIn, l10n.typeIn, TextInputType.text),
    };
    return TextField(
      controller: controller.text,
      autofocus: autofocus,
      keyboardType: keyboard,
      textInputAction: TextInputAction.next,
      onChanged: (_) => onChanged?.call(),
      onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        helperText: help,
        helperMaxLines: 4,
        errorText: isWrong ? example : null,
        errorMaxLines: 4,
      ),
    );
  }
}
