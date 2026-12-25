import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/message_view.dart';

/// Shown instead of the app when the engine or database cannot be opened.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp(this.error, {super.key});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: roomTwinLocalizations,
    theme: roomTwinTheme(RoomTwinTokens.light, Brightness.light),
    darkTheme: roomTwinTheme(RoomTwinTokens.dark, Brightness.dark),
    home: Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          body: MessageView(
            title: l10n.startupFailedTitle,
            body: '${l10n.startupFailedBody}\n\n$error',
          ),
        );
      },
    ),
  );
}
