import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/project_repository.dart';
import '../../data/providers.dart';
import '../../editor/room_editor.dart';
import '../../engine/furniture_engine.dart';
import '../../engine/layout_engine.dart';
import '../../engine/room_engine.dart';
import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../model/item.dart';
import '../../plan/plan_view.dart';
import '../../routing/router.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/message_view.dart';
import '../../widgets/problem_text.dart';
import '../../widgets/run_and_report.dart';
import '../assistant/friendly_words.dart';
import '../assistant/wish_part.dart';
import '../room/sheets.dart';
import 'layout_providers.dart';
import 'layout_texts.dart';
import 'score_scale.dart';

/// One of the plans in the strip.
@immutable
class _Choice {
  const _Choice(this.id, this.name, this.judged, {this.saved});

  /// Tells choices apart while the list changes.
  final String id;
  final String name;
  final JudgedLayout judged;
  final SavedLayout? saved;
}

/// Suggested and kept layouts, compared with the room as it is now.
class LayoutsScreen extends ConsumerStatefulWidget {
  const LayoutsScreen({required this.projectId, super.key});

  final int projectId;

  @override
  ConsumerState<LayoutsScreen> createState() => _LayoutsScreenState();
}

class _LayoutsScreenState extends ConsumerState<LayoutsScreen> {
  /// Null until the user picks one. Then the first suggestion is shown.
  String? _chosen;

  static const _now = 'now';

  LayoutSearcher get _searcher =>
      ref.read(layoutSearchProvider(widget.projectId).notifier);

  Future<void> _use(Design design, _Choice choice) async {
    final l10n = AppLocalizations.of(context);
    final (view, direction) = (View.of(context), Directionality.of(context));
    final editor = ref.read(roomEditorProvider(widget.projectId).notifier);
    final used = await runAndReport(context, () async {
      await editor.editDesign((d) => d.copyWith(items: choice.judged.items));
      return true;
    });
    if (used == null || !mounted) return;
    context.go(Routes.room(widget.projectId));
    // The plan shows the result and Undo lights up. A message would only cover
    // the button for 3D, so it is spoken to those who cannot see the plan.
    unawaited(
      SemanticsService.sendAnnouncement(view, l10n.layoutUsed, direction),
    );
  }

  Future<void> _keep(_Choice choice) {
    final l10n = AppLocalizations.of(context);
    return showNameSheet(
      context,
      name: choice.id == _now ? l10n.ownLayout : choice.name,
      onSave: (name) => _save(
        (repository) => repository.saveLayout(
          widget.projectId,
          name: name,
          items: choice.judged.items,
        ),
        done: l10n.layoutKept(name),
      ),
    );
  }

  Future<void> _rename(SavedLayout saved) => showNameSheet(
    context,
    name: saved.name,
    onSave: (name) => _save((r) => r.renameLayout(saved.id, name)),
  );

  Future<void> _delete(SavedLayout saved) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.deleteLayoutQuestion(saved.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.keepIt),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: RoomTwinTokens.of(context).redline,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.deleteLayout),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _chosen = _now);
    await _save((r) => r.deleteLayout(saved.id));
  }

  /// Returns what went wrong, or null.
  Future<String?> _save(
    Future<void> Function(ProjectRepository repository) change, {
    String? done,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await runAndReport(context, () async {
      await change(ref.read(projectRepositoryProvider));
      return true;
    });
    if (saved == null) return l10n.saveFailed;
    if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final editor = ref.watch(roomEditorProvider(widget.projectId));
    final judged = ref.watch(judgedLayoutsProvider(widget.projectId));
    final design = editor.value?.design;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.layouts)),
      body: switch ((editor, judged)) {
        (AsyncData(value: null), _) => MessageView(
          title: l10n.roomMissing,
          actionLabel: l10n.backToRooms,
          onAction: () => context.go(Routes.rooms),
        ),
        (AsyncError(), _) || (_, AsyncError()) => MessageView(
          title: _problem(judged.error ?? editor.error),
          actionLabel: l10n.tryAgain,
          onAction: () {
            ref
              ..invalidate(roomEditorProvider(widget.projectId))
              ..invalidate(savedLayoutsProvider(widget.projectId));
          },
        ),
        (_, AsyncValue(value: [final now, ...final kept]))
            when design != null =>
          _body(design, now, kept),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  String _problem(Object? error) {
    final l10n = AppLocalizations.of(context);
    return error is EngineFailure
        ? problemText(l10n, error.problem)
        : l10n.loadFailed;
  }

  Widget _body(Design design, JudgedLayout now, List<JudgedLayout> kept) {
    final l10n = AppLocalizations.of(context);
    final search = ref.watch(layoutSearchProvider(widget.projectId));
    final saved =
        ref.watch(savedLayoutsProvider(widget.projectId)).value ?? const [];
    final suggested = search.isLoading
        ? const <JudgedLayout>[]
        : search.value?.layouts ?? const [];
    final choices = [
      _Choice(_now, l10n.layoutNow, now),
      for (final (index, layout) in suggested.indexed)
        _Choice(
          'suggested $index',
          focusName(l10n, layout.report.focus!),
          layout,
        ),
      // Both lists come from one table, but for a moment one may be newer.
      for (var i = 0; i < math.min(saved.length, kept.length); i++)
        _Choice(
          'saved ${saved[i].id}',
          saved[i].name,
          kept[i],
          saved: saved[i],
        ),
    ];
    final wanted = _chosen ?? (suggested.isEmpty ? _now : 'suggested 0');
    final chosen = choices.firstWhere(
      (c) => c.id == wanted,
      orElse: () => choices.first,
    );
    final shown = Design(room: design.room, items: chosen.judged.items);
    final fits = _fitsOf(shown);
    final height = MediaQuery.sizeOf(context).height;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: Gap.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: (height * 0.4).clamp(180.0, 420.0),
              child: ExcludeSemantics(
                child: PlanDrawing.sketch(
                  room: shown.room,
                  items: shown.items,
                  fits: fits,
                  showNames: true,
                ),
              ),
            ),
            _strip(design, choices, chosen),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WishPart(
                    projectId: widget.projectId,
                    design: design,
                    spots: now.report.spots,
                    granted: suggested.contains(chosen.judged)
                        ? chosen.judged.report.granted
                        : null,
                    onWishes: _follow,
                  ),
                  _searchPart(design, search),
                  const SizedBox(height: Gap.m),
                  _actions(design, chosen),
                  _Reasons(now: design, layout: chosen.judged, before: now),
                  _tight(shown, fits),
                  _scores(chosen, now),
                  _notes(design, now),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _follow(EngineWishes? wishes) {
    setState(() => _chosen = null);
    _searcher.searchFor(wishes);
  }

  static List<EngineFit> _fitsOf(Design design) => [
    for (var i = 0; i < design.items.length; i++) checkFit(design, i),
  ];

  Widget _strip(Design design, List<_Choice> choices, _Choice chosen) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Gap.l),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final choice in choices)
              _Thumbnail(
                name: choice.name,
                isChosen: choice.id == chosen.id,
                onTap: () => setState(() => _chosen = choice.id),
                child: PlanDrawing.sketch(
                  room: design.room,
                  items: choice.judged.items,
                  fits: _fitsOf(design.copyWith(items: choice.judged.items)),
                ),
              ),
          ],
        ),
      );

  /// What the search is doing, or why it found less than hoped.
  Widget _searchPart(Design design, AsyncValue<LayoutAnswer?> search) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    if (search.isLoading) {
      return _SearchProgress(
        progress: () => _searcher.progress,
        onStop: () => _searcher.stop(),
      );
    }
    void again() {
      setState(() => _chosen = null);
      _searcher.searchAgain();
    }

    final answer = search.value;
    final (title, body, action) = switch (answer) {
      null => (l10n.noLayoutTitle, _problem(search.error), l10n.tryAgain),
      LayoutAnswer(isStopped: true) => (
        null,
        l10n.searchStopped,
        l10n.tryAgain,
      ),
      LayoutAnswer(:final obstacle?) => (
        l10n.noLayoutTitle,
        obstacleText(l10n, design.items, obstacle),
        l10n.tryAgain,
      ),
      LayoutAnswer(layouts: []) => (
        l10n.noLayoutTitle,
        l10n.nothingToMove,
        null,
      ),
      LayoutAnswer(:final layouts) => (
        null,
        layouts.length < 3 ? l10n.fewLayouts : null,
        l10n.tryOthers,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(top: Gap.m),
              child: Text(title, style: text.titleMedium),
            ),
          if (body != null)
            Padding(
              padding: const EdgeInsets.only(top: Gap.xs),
              child: Text(body, style: text.bodyMedium),
            ),
          if (action != null)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: again,
              child: Text(action),
            ),
        ],
      ),
    );
  }

  Widget _actions(Design design, _Choice chosen) {
    final l10n = AppLocalizations.of(context);
    final saved = chosen.saved;
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        if (chosen.id != _now)
          ActionButton(
            icon: Icons.check,
            label: l10n.useLayout,
            isMain: true,
            onPressed: () => unawaited(_use(design, chosen)),
          ),
        if (saved == null)
          ActionButton(
            icon: Icons.bookmark_add_outlined,
            label: l10n.keepLayout,
            onPressed: () => unawaited(_keep(chosen)),
          )
        else ...[
          ActionButton(
            icon: Icons.edit_outlined,
            label: l10n.rename,
            onPressed: () => unawaited(_rename(saved)),
          ),
          ActionButton(
            icon: Icons.delete_outline,
            label: l10n.deleteLayout,
            onPressed: () => unawaited(_delete(saved)),
          ),
        ],
      ],
    );
  }

  /// Names what a small measuring mistake would make too big.
  Widget _tight(Design shown, List<EngineFit> fits) {
    final l10n = AppLocalizations.of(context);
    final names = {
      for (final (index, item) in shown.items.indexed)
        if (item.y < 0.05 && fits[index].verdict == EngineVerdict.tight)
          itemName(l10n, item),
    };
    if (names.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Text(
        l10n.measureBeforeMoving(names.join(', ')),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  Widget _scores(_Choice chosen, JudgedLayout now) {
    final l10n = AppLocalizations.of(context);
    final (shown, before) = (chosen.judged.report.scores, now.report.scores);
    final isNow = chosen.id == _now;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (name, value, old) in [
            (l10n.scoreErgonomics, shown.ergonomics, before.ergonomics),
            (l10n.scoreMovement, shown.movement, before.movement),
            (l10n.scoreLight, shown.light, before.light),
            (l10n.scoreAirflow, shown.airflow, before.airflow),
            (l10n.scoreAppearance, shown.appearance, before.appearance),
          ])
            if (value != null)
              ScoreScale(name: name, value: value, now: isNow ? null : old),
          if (!isNow)
            Padding(
              padding: const EdgeInsets.only(top: Gap.m),
              child: Text(
                l10n.scoreLegend,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _notes(Design design, JudgedLayout now) {
    final l10n = AppLocalizations.of(context);
    final room = design.room;
    // Without a desk or window there is no light to judge.
    if (now.report.scores.light == null) return const SizedBox.shrink();
    final isPlaced = room.latitude != null && room.heading != null;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.s),
      child: Text(
        isPlaced ? l10n.glareAveraged : l10n.glareNotCounted,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

/// A small plan with its name. The chosen one has a thick frame.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.name,
    required this.isChosen,
    required this.onTap,
    required this.child,
  });

  final String name;
  final bool isChosen;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    final text = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return Semantics(
      button: true,
      selected: isChosen,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(Gap.xs),
          child: SizedBox(
            width: 92 * scale.clamp(1.0, 1.7),
            child: Column(
              children: [
                DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isChosen ? tokens.action : tokens.pencil,
                      width: isChosen ? 3 : 1,
                    ),
                  ),
                  child: Container(
                    height: 80,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: tokens.actionSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: child,
                  ),
                ),
                const SizedBox(height: Gap.xs),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: isChosen
                      ? text.labelMedium!.copyWith(
                          color: tokens.action,
                          fontWeight: FontWeight.w700,
                        )
                      : text.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchProgress extends StatefulWidget {
  const _SearchProgress({required this.progress, required this.onStop});

  final double Function() progress;
  final VoidCallback onStop;

  @override
  State<_SearchProgress> createState() => _SearchProgressState();
}

class _SearchProgressState extends State<_SearchProgress> {
  late final Timer _timer;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => setState(() => _progress = widget.progress()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.searchingLayouts,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: Gap.s),
          LinearProgressIndicator(
            value: _progress,
            semanticsLabel: l10n.searchingLayouts,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: widget.onStop,
              child: Text(l10n.stopSearch),
            ),
          ),
        ],
      ),
    );
  }
}

/// What is better, what is worse, and which rules are broken.
class _Reasons extends ConsumerWidget {
  const _Reasons({
    required this.now,
    required this.layout,
    required this.before,
  });

  final Design now;
  final JudgedLayout layout;
  final JudgedLayout before;

  /// The strongest come first, and the scores cover the rest.
  static const _mostLines = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final format = MeasureFormat.watch(context, ref);
    final l10n = format.l10n;
    final report = layout.report;
    final tokens = RoomTwinTokens.of(context);
    final solved = before.report.broken.length - report.broken.length;
    (List<String>, List<String>) tell(Design now, List<Item> items) {
      final told = reasons(
        format,
        now,
        items: items,
        changes: report.changes,
        spots: report.spots,
      );
      final better = [
        if (solved > 0) l10n.solvedProblems(solved),
        for (final reason in told)
          if (reason.isBetter) reason.text,
      ];
      final worse = [
        for (final reason in told)
          if (!reason.isBetter) reason.text,
      ];
      return (
        better.take(_mostLines).toList(),
        worse.take(_mostLines).toList(),
      );
    }

    final (better, worse) = tell(now, layout.items);
    List<Item> nameless(List<Item> items) => [
      for (final item in items) item.withoutName(),
    ];
    final (betterSent, worseSent) = tell(
      now.copyWith(items: nameless(now.items)),
      nameless(layout.items),
    );
    final problems = [
      for (final broken in report.broken)
        brokenText(l10n, layout.items, broken),
    ];
    final isKeptAsNow = layout != before && listEquals(layout.items, now.items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isKeptAsNow)
          Padding(
            padding: const EdgeInsets.only(top: Gap.l),
            child: Text(l10n.sameAsNow),
          ),
        _group(
          context,
          l10n.problems,
          problems,
          Icons.error_outline,
          tokens.redline,
        ),
        FriendlyWords(better: betterSent, worse: worseSent),
        _group(context, l10n.better, better, Icons.add, tokens.action),
        _group(context, l10n.worse, worse, Icons.remove, tokens.pencil),
      ],
    );
  }

  Widget _group(
    BuildContext context,
    String title,
    List<String> lines,
    IconData icon,
    Color color,
  ) {
    if (lines.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: text.titleMedium),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(top: Gap.s),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: Gap.s),
                  Expanded(child: Text(line, style: text.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
