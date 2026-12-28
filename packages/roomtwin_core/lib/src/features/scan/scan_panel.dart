import 'package:material_ui/material_ui.dart';

import '../../engine/scan_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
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
    this.isLostForLong = false,
    this.onStartOver,
    this.onSearch,
    super.key,
  });

  /// Null until the first camera image.
  final ScanView? view;
  final bool isHot;
  final ScanProblem? problem;
  final VoidCallback onMark;
  final VoidCallback onUndo;
  final VoidCallback onTypeCeiling;

  /// Waiting longer will hardly help.
  final bool isLostForLong;
  final VoidCallback? onStartOver;

  /// Lets the phone try by itself. Null when it cannot.
  final VoidCallback? onSearch;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = RoomTwinTokens.of(context);
    final view = this.view;
    final isFinished = view?.hint == ScanHint.finished;
    final isClosed = view?.closed ?? false;
    final corners = view?.corners.length ?? 0;
    // No mark can count now, so the button must not offer one.
    final mustType = !isFinished && (view?.isElsewhere ?? false);
    return _PanelFrame(
      words: _words(context, l10n, tokens),
      buttons: [
        Row(
          children: [
            Expanded(
              child: ActionButton(
                icon: isLostForLong
                    ? Icons.restart_alt
                    : isFinished
                    ? Icons.check
                    : mustType
                    ? Icons.edit_outlined
                    : Icons.add_location_alt_outlined,
                label: isLostForLong
                    ? l10n.startOver
                    : isFinished
                    ? l10n.createRoom
                    : mustType
                    ? l10n.typeHeight
                    : isClosed
                    ? l10n.markCeiling
                    : (view?.aim?.closes ?? false)
                    ? l10n.closeRoom
                    : l10n.markCorner,
                isMain: true,
                onPressed: isLostForLong
                    ? onStartOver
                    : isFinished
                    ? onFinish
                    : mustType
                    ? onTypeCeiling
                    : onMark,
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
        if (isClosed && !isFinished && !mustType)
          TextButton(onPressed: onTypeCeiling, child: Text(l10n.typeHeight)),
        if (onSearch != null)
          TextButton(onPressed: onSearch, child: Text(l10n.tryAutomatic)),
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
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (problem != null)
          ProblemLine(scanProblemText(l10n, problem))
        else
          Semantics(
            liveRegion: true,
            child: Text(
              isLostForLong
                  ? l10n.hintNewStart
                  : (view?.isElsewhere ?? false) &&
                        (view?.hint == ScanHint.pointAtCeiling ||
                            view?.hint == ScanHint.aimAboveCorner)
                  ? l10n.hintRoomIsSafe
                  : hintText(l10n, view?.hint ?? ScanHint.moveSlowly),
              style: text.titleMedium,
            ),
          ),
        if (isHot)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Text(l10n.scanHot, style: text.bodyMedium),
          ),
        const SizedBox(height: Gap.m),
        _measure(l10n, text),
      ],
    );
    return _BesideMap(
      words: column,
      map: view == null ? null : ScanMapPainter(view: view, tokens: tokens),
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
      words: _BesideMap(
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
            if (view == null || found == null) ...[
              const SizedBox(height: Gap.s),
              Text(l10n.tipEdges, style: text.bodyMedium),
            ],
          ],
        ),
        map: view == null || found == null
            ? null
            : ScanMapPainter(view: view, found: found, tokens: tokens),
      ),
      buttons: [
        ActionButton(
          icon: Icons.check,
          label: l10n.useThisRoom,
          isMain: true,
          onPressed: found == null ? null : onFinish,
        ),
        TextButton(
          onPressed: onMarkCorners,
          child: Text(l10n.markCornersInstead),
        ),
      ],
    );
  }
}

/// What to do, with the room so far next to it.
class _BesideMap extends StatelessWidget {
  const _BesideMap({required this.words, required this.map});

  final Widget words;

  /// Null while there is nothing to show.
  final CustomPainter? map;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: words),
      if (map != null) ...[
        const SizedBox(width: Gap.m),
        Semantics(
          label: AppLocalizations.of(context).scanMap,
          child: CustomPaint(size: const Size(104, 92), painter: map),
        ),
      ],
    ],
  );
}

/// Below the camera picture. The buttons stay in reach.
class _PanelFrame extends StatelessWidget {
  const _PanelFrame({required this.words, required this.buttons});

  final Widget words;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: RoomTwinTokens.of(context).sheet,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, Gap.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Large text scrolls. The buttons never move out of reach, because
            // nobody can scroll while aiming.
            Expanded(child: SingleChildScrollView(child: words)),
            const SizedBox(height: Gap.s),
            // Larger buttons would leave nothing for the words.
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
  );
}
