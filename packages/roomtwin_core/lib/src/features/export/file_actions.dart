import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../export/room_file.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/problem_line.dart';

/// Makes a file when asked, then saves or shares it.
class FileActions extends ConsumerStatefulWidget {
  const FileActions({required this.make, super.key});

  final Future<RoomFile> Function() make;

  @override
  ConsumerState<FileActions> createState() => _FileActionsState();
}

class _FileActionsState extends ConsumerState<FileActions> {
  bool _busy = false;

  /// What happened last, and whether it went wrong.
  ({String text, bool isProblem})? _result;

  Future<void> _run(
    Future<String?> Function(FileOutlet outlet, RoomFile file) hand,
  ) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final outlet = ref.read(fileOutletProvider);
    setState(() {
      _busy = true;
      _result = null;
    });
    ({String text, bool isProblem})? result;
    try {
      final done = await hand(outlet, await widget.make());
      if (done != null) result = (text: done, isProblem: false);
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'roomtwin_core',
          context: ErrorDescription('while making or handing over a file'),
        ),
      );
      result = (text: l10n.exportFailed, isProblem: true);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  Future<void> _save() {
    final l10n = AppLocalizations.of(context);
    return _run(
      (outlet, file) async =>
          await outlet.save(file) ? l10n.fileSaved(file.name) : null,
    );
  }

  Future<void> _share() {
    final box = context.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(Offset.zero) & box.size;
    return _run((outlet, file) async {
      await outlet.share(file, from: from);
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final result = _result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.exportPrivacy, style: text.bodySmall),
        const SizedBox(height: Gap.l),
        Wrap(
          spacing: Gap.s,
          runSpacing: Gap.s,
          children: [
            ActionButton(
              icon: Icons.download,
              label: l10n.saveToPhone,
              isMain: true,
              onPressed: _busy ? null : () => unawaited(_save()),
            ),
            ActionButton(
              icon: Icons.ios_share,
              label: l10n.share,
              onPressed: _busy ? null : () => unawaited(_share()),
            ),
          ],
        ),
        if (_busy)
          Padding(
            padding: const EdgeInsets.only(top: Gap.m),
            child: Semantics(
              liveRegion: true,
              child: Text(l10n.makingFile, style: text.bodyMedium),
            ),
          ),
        if (result != null)
          result.isProblem
              ? ProblemLine(result.text)
              : Padding(
                  padding: const EdgeInsets.only(top: Gap.m),
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check, size: 22),
                        const SizedBox(width: Gap.s),
                        Expanded(child: Text(result.text)),
                      ],
                    ),
                  ),
                ),
      ],
    );
  }
}
