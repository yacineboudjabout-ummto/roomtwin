import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/preferences_repository.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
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
              selected: now.unit,
              onSelected: (unit) => save(unit: unit),
              options: {
                LengthUnit.centimetres: l10n.centimetres,
                LengthUnit.inches: l10n.inches,
              },
            ),
            _Choices<ThemeChoice>(
              title: l10n.appearance,
              selected: now.theme,
              onSelected: (theme) => save(theme: theme),
              options: {
                ThemeChoice.system: l10n.sameAsPhone,
                ThemeChoice.light: l10n.light,
                ThemeChoice.dark: l10n.dark,
              },
            ),
            const SizedBox(height: Gap.l),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              title: Text(l10n.licences),
              onTap: () => showLicensePage(
                context: context,
                applicationName: l10n.appTitle,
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
    required this.selected,
    required this.onSelected,
    required this.options,
  });

  final String title;
  final T selected;
  final ValueChanged<T> onSelected;
  final Map<T, String> options;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xl, Gap.xl, Gap.xs),
          child: Text(title, style: text.titleMedium),
        ),
        RadioGroup<T>(
          groupValue: selected,
          onChanged: (value) => onSelected(value as T),
          child: Column(
            children: [
              for (final MapEntry(key: value, value: label) in options.entries)
                RadioListTile<T>(
                  value: value,
                  contentPadding: const EdgeInsets.symmetric(horizontal: Gap.m),
                  title: Text(label),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
