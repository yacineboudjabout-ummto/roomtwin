import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/preferences_repository.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
import '../../widgets/action_button.dart';
import '../../widgets/card_group.dart';
import '../../widgets/run_and_report.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(preferencesProvider).value ?? const Preferences();

    void save({
      String? Function()? language,
      ThemeChoice? theme,
      LengthUnit? unit,
    }) {
      final next = Preferences(
        languageCode: language == null ? now.languageCode : language(),
        theme: theme ?? now.theme,
        unit: unit ?? now.unit,
      );
      unawaited(
        runAndReport(
          context,
          () => ref.read(preferencesRepositoryProvider).save(next),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: Gap.xxl),
          children: [
            _Choices<String?>(
              title: l10n.language,
              icon: Icons.translate,
              selected: now.languageCode,
              onSelected: (code) => save(language: () => code),
              options: {
                null: l10n.sameAsPhone,
                // Each language is written in itself, so its readers find it.
                'en': 'English',
                'fr': 'Français',
                'ar': 'العربية',
              },
            ),
            _Choices<LengthUnit>(
              title: l10n.units,
              icon: Icons.straighten,
              selected: now.unit,
              onSelected: (unit) => save(unit: unit),
              options: {
                LengthUnit.centimetres: l10n.centimetres,
                LengthUnit.inches: l10n.inches,
              },
            ),
            _Choices<ThemeChoice>(
              title: l10n.appearance,
              icon: Icons.palette_outlined,
              selected: now.theme,
              onSelected: (theme) => save(theme: theme),
              options: {
                ThemeChoice.system: l10n.sameAsPhone,
                ThemeChoice.light: l10n.light,
                ThemeChoice.dark: l10n.dark,
              },
            ),
            const SizedBox(height: Gap.xl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.l),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ActionButton(
                  icon: Icons.description_outlined,
                  label: l10n.licences,
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: l10n.appTitle,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onSelected,
    required this.options,
  });

  final String title;
  final IconData icon;
  final T selected;
  final ValueChanged<T> onSelected;
  final Map<T, String> options;

  @override
  Widget build(BuildContext context) {
    return RadioGroup<T>(
      groupValue: selected,
      onChanged: (value) => onSelected(value as T),
      child: CardGroup(
        title: title,
        icon: icon,
        children: [
          for (final MapEntry(key: value, value: label) in options.entries)
            RadioListTile<T>(value: value, title: Text(label)),
        ],
      ),
    );
  }
}
