import 'package:material_ui/material_ui.dart';

import '../../engine/scan_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/problem_line.dart';
import 'scan_controller.dart';
import 'scan_overlay.dart';
import 'scan_texts.dart';

/// What to do now, what is being measured, and the button to mark it.
class ScanPanel extends StatelessWidget {
  const ScanPanel({
    required this.view,
    required this.isHot,
    required this.problem,
    required this.onMark,
    required this.onUndo,
    required this.onTypeCeiling,
    required this.onFinish,
    super.key,
  });

  /// Null until the first camera image.
  final ScanView? view;
  final bool isHot;
  final ScanProblem? problem;
  final VoidCallback onMark;
  final VoidCallback onUndo;
  final VoidCallback onTypeCeiling;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = RoomTwinTokens.of(context);
    final view = this.view;
    final isFinished = view?.hint == ScanHint.finished;
    final isClosed = view?.closed ?? false;
    final corners = view?.corners.length ?? 0;
    return _PanelFrame(
      words: _words(context, l10n, tokens),
      buttons: [
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: isFinished ? onFinish : onMark,
                child: Text(
                  isFinished
                      ? l10n.createRoom
                      : isClosed
                      ? l10n.markCeiling
                      : (view?.aim?.closes ?? false)
                      ? l10n.closeRoom
                      : l10n.markCorner,
                ),
              ),
            ),
            const SizedBox(width: Gap.s),
            IconButton(
              tooltip: l10n.undo,
              icon: const Icon(Icons.undo),
              onPressed: corners == 0 ? null : onUndo,
            ),
          ],
        ),
        if (isClosed && !isFinished)
          TextButton(onPressed: onTypeCeiling, child: Text(l10n.typeHeight)),
      ],
    );
  }

  Widget _words(
    BuildContext context,
    AppLocalizations l10n,
    RoomTwinTokens tokens,
  ) {
    final text = Theme.of(context).textTheme;
    final view = this.view;
    final problem = this.problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (problem != null)
          ProblemLine(scanProblemText(l10n, problem))
        else
          Semantics(
            liveRegion: true,
            child: Text(
              hintText(l10n, view?.hint ?? ScanHint.moveSlowly),
              style: text.titleMedium,
            ),
          ),
        if (isHot)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Text(l10n.scanHot, style: text.bodyMedium),
          ),
        const SizedBox(height: Gap.m),
        Row(
          children: [
            Expanded(child: _measure(l10n, text)),
            if (view != null)
              Semantics(
                label: l10n.scanMap,
                child: CustomPaint(
                  size: const Size(88, 72),
                  painter: ScanMapPainter(view: view, tokens: tokens),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _measure(AppLocalizations l10n, TextTheme text) {
    final view = this.view;
    final count = view?.corners.length ?? 0;
    final wall = view?.aim?.wall;
    final (label, value, margin) = switch (view) {
      ScanView(:final ceiling?) => (
        l10n.ceilingHeight,
        ceiling.height,
        ceiling.uncertainty,
      ),
      ScanView(:final aim?) when wall != null => (
        l10n.wallNumber(count),
        wall,
        aim.wallUncertainty,
      ),
      _ => (l10n.cornersMarked(count), null, 0.0),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodyMedium),
        if (value != null)
          MeasureText.length(value, margin, style: text.headlineSmall),
      ],
    );
  }
}

/// What the phone has found by itself, and the button to use it.
class AutoScanPanel extends StatelessWidget {
  const AutoScanPanel({
    required this.view,
    required this.found,
    required this.isDepthMissing,
    required this.isTooLow,
    required this.isHot,
    required this.problem,
    required this.onFinish,
    required this.onMarkCorners,
    super.key,
  });

  final ScanView? view;
  final FoundRoom? found;
  final bool isDepthMissing;
  final bool isTooLow;
  final bool isHot;
  final ScanProblem? problem;
  final VoidCallback onFinish;
  final VoidCallback onMarkCorners;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = RoomTwinTokens.of(context);
    final text = Theme.of(context).textTheme;
    final view = this.view;
    final found = this.found;
    final problem = this.problem;
    return _PanelFrame(
      words: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (problem != null)
            ProblemLine(scanProblemText(l10n, problem))
          else
            Semantics(
              liveRegion: true,
              child: Text(
                autoHintText(
                  l10n,
                  view?.hint,
                  found,
                  isDepthMissing: isDepthMissing,
                  isTooLow: isTooLow,
                ),
                style: text.titleMedium,
              ),
            ),
          if (isHot)
            Padding(
              padding: const EdgeInsets.only(top: Gap.xs),
              child: Text(l10n.scanHot, style: text.bodyMedium),
            ),
          const SizedBox(height: Gap.m),
          if (view != null && found != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                label: l10n.scanMap,
                child: CustomPaint(
                  size: const Size(110, 84),
                  painter: ScanMapPainter(
                    view: view,
                    found: found,
                    tokens: tokens,
                  ),
                ),
              ),
            )
          else
            Text(l10n.lookingForRoom, style: text.bodyMedium),
        ],
      ),
      buttons: [
        FilledButton(
          onPressed: found == null ? null : onFinish,
          child: Text(l10n.useThisRoom),
        ),
        TextButton(
          onPressed: onMarkCorners,
          child: Text(l10n.markCornersInstead),
        ),
      ],
    );
  }
}

/// Keeps the point the phone aims at visible, and the buttons in reach.
class _PanelFrame extends StatelessWidget {
  const _PanelFrame({required this.words, required this.buttons});

  final Widget words;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.42,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: RoomTwinTokens.of(context).sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, Gap.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Large text scrolls. The buttons never move out of reach,
              // because nobody can scroll while aiming.
              Flexible(child: SingleChildScrollView(child: words)),
              const SizedBox(height: Gap.m),
              // Larger buttons would cover what the phone aims at.
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: buttons,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
