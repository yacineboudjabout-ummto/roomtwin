import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

/// Runs a save. On failure tells the user and logs the cause.
/// Returns null when it failed.
Future<T?> runAndReport<T>(
  BuildContext context,
  Future<T> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).saveFailed;
  try {
    return await action();
  } on Exception catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'roomtwin_core',
        context: ErrorDescription('while saving a change'),
      ),
    );
    messenger.showSnackBar(SnackBar(content: Text(message)));
    return null;
  }
}
