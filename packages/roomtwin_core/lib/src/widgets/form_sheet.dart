import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/tokens.dart';
import 'problem_line.dart';

/// Tries to save. Returns what went wrong, or null when it worked.
typedef TrySave<T> = Future<String?> Function(T value);

/// Opens a sheet that stays above the keyboard.
Future<void> showFormSheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        // Keeps the fields above the keyboard.
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Gap.xl),
          child: child,
        ),
      ),
    );

/// Saving, closing and showing problems, shared by all sheets.
mixin SheetSaving<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  String? problem;
  bool tried = false;
  bool _busy = false;

  Future<void> save(Future<String?> Function()? action) async {
    if (_busy) return;
    setState(() {
      tried = true;
      problem = null;
    });
    if (action == null) return;
    _busy = true;
    final result = await action();
    _busy = false;
    if (!mounted) return;
    if (result == null) {
      Navigator.pop(context);
    } else {
      setState(() => problem = result);
    }
  }

  Widget saveButton(VoidCallback? onPressed, {String? label}) {
    final problem = this.problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (problem != null) ProblemLine(problem),
        const SizedBox(height: Gap.l),
        FilledButton(
          onPressed: onPressed,
          child: Text(label ?? AppLocalizations.of(context).save),
        ),
      ],
    );
  }

  Widget sheetTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: Gap.l),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}
