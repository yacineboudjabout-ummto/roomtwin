import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../light/lamps.dart';
import '../../light/strip_place.dart';
import '../../model/item.dart';
import '../../theme/tokens.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/problem_line.dart';

/// Colours to choose for a strip. Null is white.
const _colors = <int?>[
  null,
  0xFFFF3B30,
  0xFFFF9500,
  0xFF34C759,
  0xFF00B8D9,
  0xFF2F6BFF,
  0xFFAF52DE,
  0xFFFF4FA3,
];

/// Changes the light of a lamp. The room behind it changes at once; every
/// change can be undone.
Future<void> showLampSheet(
  BuildContext context, {
  required String name,
  required Item item,
  required Future<String?> Function(ItemLight light) onChanged,
  required Future<String?> Function(StripPlace place) onPlaced,
}) => showFormSheet(
  context,
  _LampSheet(name: name, item: item, onChanged: onChanged, onPlaced: onPlaced),
);

class _LampSheet extends ConsumerStatefulWidget {
  const _LampSheet({
    required this.name,
    required this.item,
    required this.onChanged,
    required this.onPlaced,
  });

  final String name;
  final Item item;
  final Future<String?> Function(ItemLight light) onChanged;
  final Future<String?> Function(StripPlace place) onPlaced;

  @override
  ConsumerState<_LampSheet> createState() => _LampSheetState();
}

class _LampSheetState extends ConsumerState<_LampSheet> {
  late ItemLight _light = lightOf(widget.item)!;
  String? _problem;

  void _show(ItemLight light) => setState(() => _light = light);

  Future<void> _tell(Future<String?> result) async {
    final problem = await result;
    if (mounted) setState(() => _problem = problem);
  }

  void _save(ItemLight light) {
    _show(light);
    unawaited(_tell(widget.onChanged(light)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final problem = _problem;
    // Eyes notice shares, not steps: from 50 to 100 is as much as 1000 to 2000.
    final least = math.log(lumensRange.least);
    final most = math.log(lumensRange.most);
    double lumensAt(double value) => (math.exp(value) / 10).round() * 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.name, style: text.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.lightOn),
          subtitle: Text(l10n.lightWhen),
          value: _light.isOn,
          onChanged: (isOn) => _save(_light.copyWith(isOn: isOn)),
        ),
        Text(l10n.brightness(_light.lumens.round()), style: text.bodyMedium),
        Slider(
          value: math.log(_light.lumens).clamp(least, most),
          min: least,
          max: most,
          semanticFormatterCallback: (value) =>
              l10n.brightness(lumensAt(value).round()),
          onChanged: (value) => _show(_light.copyWith(lumens: lumensAt(value))),
          onChangeEnd: (_) => _save(_light),
        ),
        if (isStrip(widget.item)) ...[
          Text(l10n.lightColor, style: text.bodyMedium),
          const SizedBox(height: Gap.s),
          Wrap(
            spacing: Gap.xs,
            runSpacing: Gap.xs,
            children: [
              for (final color in _colors)
                _ColorDot(
                  color: color == null ? Colors.white : Color(color),
                  name: _colorName(l10n, color),
                  isSelected: _light.color == color,
                  onTap: () => _save(_light.copyWith(color: () => color)),
                ),
            ],
          ),
          const SizedBox(height: Gap.m),
        ],
        if (_light.color == null) ...[
          Text(l10n.warmth(_light.kelvin.round()), style: text.bodyMedium),
          Slider(
            value: _light.kelvin.clamp(kelvinRange.least, kelvinRange.most),
            min: kelvinRange.least,
            max: kelvinRange.most,
            divisions: 43,
            semanticFormatterCallback: (value) => l10n.warmth(value.round()),
            onChanged: (value) => _show(_light.copyWith(kelvin: value)),
            onChangeEnd: (_) => _save(_light),
          ),
        ],
        if (isStrip(widget.item)) ...[
          Text(l10n.stripPlace, style: text.bodyMedium),
          const SizedBox(height: Gap.s),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              for (final (place, name) in [
                (StripPlace.desk, l10n.stripDesk),
                (StripPlace.screen, l10n.stripScreen),
                (StripPlace.ceiling, l10n.stripCeiling),
              ])
                OutlinedButton(
                  onPressed: () => unawaited(_tell(widget.onPlaced(place))),
                  child: Text(name),
                ),
            ],
          ),
        ],
        if (problem != null) ProblemLine(problem),
      ],
    );
  }
}

String _colorName(AppLocalizations l10n, int? color) =>
    switch (_colors.indexOf(color)) {
      1 => l10n.colorRed,
      2 => l10n.colorOrange,
      3 => l10n.colorGreen,
      4 => l10n.colorTurquoise,
      5 => l10n.colorBlue,
      6 => l10n.colorPurple,
      7 => l10n.colorPink,
      _ => l10n.colorWhite,
    };

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  final Color color;
  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    return Semantics(
      selected: isSelected,
      child: IconButton(
        tooltip: name,
        onPressed: onTap,
        icon: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? tokens.ink : tokens.pencil,
              width: isSelected ? 3 : 1,
            ),
          ),
          child: const SizedBox.square(dimension: 28),
        ),
      ),
    );
  }
}
