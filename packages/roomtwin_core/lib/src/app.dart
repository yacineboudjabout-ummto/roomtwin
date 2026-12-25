import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/preferences_repository.dart';
import 'data/providers.dart';
import 'l10n/generated/app_localizations.dart';
import 'routing/router.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';

const roomTwinLocalizations = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The app. Needs a [ProviderScope] that sets [databaseProvider].
class RoomTwinApp extends ConsumerWidget {
  const RoomTwinApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    // Nothing is drawn until the saved language and theme are known, so the
    // app never flashes in the wrong one. A failed read uses the defaults.
    if (preferences.isLoading && !preferences.hasValue) {
      return const SizedBox.expand();
    }
    final chosen = preferences.value ?? const Preferences();
    final language = chosen.languageCode;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      routerConfig: ref.watch(routerProvider),
      locale: language == null ? null : Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: roomTwinLocalizations,
      theme: roomTwinTheme(RoomTwinTokens.light, Brightness.light),
      darkTheme: roomTwinTheme(RoomTwinTokens.dark, Brightness.dark),
      themeMode: switch (chosen.theme) {
        ThemeChoice.system => ThemeMode.system,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
      },
    );
  }
}
