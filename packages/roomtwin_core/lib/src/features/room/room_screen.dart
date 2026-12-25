import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../editor/room_editor.dart';
import '../../engine/room_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/room.dart';
import '../../plan/plan_target.dart';
import '../../plan/plan_view.dart';
import '../../routing/router.dart';
import '../../scene/room_scene_view.dart';
import '../../theme/tokens.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/message_view.dart';
import '../../widgets/problem_text.dart';
import '../../widgets/run_and_report.dart';
import 'room_list.dart';
import 'sheets.dart';

enum _RoomMode { plan, scene, list }

enum _MenuAction { rename, delete }

/// One room as a plan, in 3D, and as a list. All three edit the same room.
class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({required this.projectId, super.key});

  final int projectId;

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  var _mode = _RoomMode.plan;

  /// The 3D engine starts the first time it is needed, then stays ready.
  bool _sceneOpened = false;
  bool _dragging = false;
  PlanTarget? _selected;

  RoomEditor get _editor =>
      ref.read(roomEditorProvider(widget.projectId).notifier);

  /// Applies an edit. Returns what to tell the user when it was refused.
  Future<String?> _apply(Room Function(Room room) change) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _editor.edit(change);
      return null;
    } on EngineFailure catch (failure) {
      return problemText(l10n, failure.problem);
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'roomtwin_core',
          context: ErrorDescription('while saving a room'),
        ),
      );
      return l10n.saveFailed;
    }
  }

  /// Like [_apply], for edits made outside a sheet.
  Future<bool> _applyAndTell(Room Function(Room room) change) async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = await _apply(change);
    if (problem == null) return true;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(problem)));
    return false;
  }

  Future<void> _step(Future<void> Function() step) async {
    setState(() => _selected = null);
    await runAndReport(context, step);
  }

  Future<void> _editWall(OutlineReport report, int wall) => showLengthSheet(
    context,
    title: AppLocalizations.of(context).wallLength(wall + 1),
    metres: report.walls[wall].value,
    onSave: (metres) => _apply((room) => setWallLength(room, wall, metres)),
  );

  Future<void> _editCeiling(Room room) => showLengthSheet(
    context,
    title: AppLocalizations.of(context).ceilingHeight,
    metres: room.ceilingHeight.value,
    onSave: (metres) => _apply((room) {
      final next = room.copyWith(
        ceilingHeight: Measurement(
          metres,
          uncertainty: typedUncertainty,
          source: MeasurementSource.typed,
        ),
      );
      checkRoom(next);
      return next;
    }),
  );

  Future<void> _addCorner(OutlineReport report, int wall) async {
    final middle = report.walls[wall].value / 2;
    if (await _applyAndTell((room) => addCorner(room, wall, middle)) &&
        mounted) {
      setState(() => _selected = CornerTarget(wall + 1));
    }
  }

  Future<void> _removeCorner(int corner) async {
    if (await _applyAndTell((room) => removeCorner(room, corner)) && mounted) {
      setState(() => _selected = null);
    }
  }

  Future<void> _addOpening(OutlineReport report, int wall) {
    final length = report.walls[wall].value;
    // A common door, in the middle of the wall, for the user to correct.
    final width = math.min(0.9, length);
    return showOpeningSheet(
      context,
      opening: Opening(
        kind: OpeningKind.door,
        wallIndex: wall,
        offset: (length - width) / 2,
        width: width,
        height: 2.05,
        sillHeight: 0,
        hinge: HingeSide.left,
        swing: DoorSwing.inward,
      ),
      onSave: (opening) => _apply(
        (room) =>
            _checked(room.copyWith(openings: [...room.openings, opening])),
      ),
    );
  }

  Future<void> _editOpening(Room room, int index) {
    final before = room.openings[index];
    // Switching a door to a window suggests a usual window height.
    final suggested = before.kind == OpeningKind.window
        ? before
        : Opening(
            kind: before.kind,
            wallIndex: before.wallIndex,
            offset: before.offset,
            width: before.width,
            height: before.height,
            sillHeight: 0.9,
            hinge: before.hinge,
            swing: before.swing,
          );
    return showOpeningSheet(
      context,
      opening: suggested,
      onSave: (opening) => _apply(
        (room) => _checked(
          room.copyWith(openings: [...room.openings]..[index] = opening),
        ),
      ),
    );
  }

  Future<void> _removeOpening(int index) async {
    setState(() => _selected = null);
    await _applyAndTell(
      (room) => room.copyWith(openings: [...room.openings]..removeAt(index)),
    );
  }

  static Room _checked(Room room) {
    checkRoom(room);
    return room;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final project = ref.watch(projectProvider(widget.projectId)).value;
    final editor = ref.watch(roomEditorProvider(widget.projectId));
    // The sample follows the language of the app; other names are the user's.
    final name = project == null
        ? ''
        : project.isSample
        ? l10n.sampleRoomName
        : project.name;
    final state = editor.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          if (state != null) ...[
            IconButton(
              tooltip: l10n.undo,
              icon: const Icon(Icons.undo),
              onPressed: state.canUndo ? () => _step(_editor.undo) : null,
            ),
            IconButton(
              tooltip: l10n.redo,
              icon: const Icon(Icons.redo),
              onPressed: state.canRedo ? () => _step(_editor.redo) : null,
            ),
            PopupMenuButton<_MenuAction>(
              tooltip: l10n.more,
              onSelected: (action) => unawaited(switch (action) {
                _MenuAction.rename => _rename(name),
                _MenuAction.delete => _confirmDelete(name),
              }),
              itemBuilder: (_) => [
                // The sample is named by the app, in every language.
                if (project?.isSample == false)
                  PopupMenuItem(
                    value: _MenuAction.rename,
                    child: Text(l10n.rename),
                  ),
                PopupMenuItem(
                  value: _MenuAction.delete,
                  child: Text(l10n.deleteRoom),
                ),
              ],
            ),
          ],
        ],
      ),
      body: switch (editor) {
        AsyncData(value: final state?) => _body(state.room),
        AsyncData() => MessageView(
          title: l10n.roomMissing,
          actionLabel: l10n.backToRooms,
          onAction: () => context.go(Routes.rooms),
        ),
        AsyncError() => MessageView(
          title: l10n.loadFailed,
          actionLabel: l10n.tryAgain,
          onAction: () => ref.invalidate(roomEditorProvider(widget.projectId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(Room room) {
    final l10n = AppLocalizations.of(context);
    final OutlineReport report;
    try {
      checkRoom(room);
      report = measureRoom(room);
    } on EngineFailure catch (failure) {
      return MessageView(
        title: problemText(l10n, failure.problem),
        actionLabel: l10n.backToRooms,
        onAction: () => context.go(Routes.rooms),
      );
    }
    return Column(
      children: [
        Expanded(
          child: IndexedStack(
            index: _mode.index,
            sizing: StackFit.expand,
            children: [
              PlanView(
                room: room,
                selected: _selected,
                onSelect: (target) => setState(() => _selected = target),
                onDragging: (dragging) => setState(() => _dragging = dragging),
                onCornerMoved: (corner, to) => unawaited(
                  _applyAndTell((room) => moveCorner(room, corner, to)),
                ),
              ),
              if (_sceneOpened)
                RoomSceneView(room: room, active: _mode == _RoomMode.scene)
              else
                const SizedBox.expand(),
              RoomList(
                room: room,
                report: report,
                onEditWall: (wall) => unawaited(_editWall(report, wall)),
                onEditOpening: (index) => unawaited(_editOpening(room, index)),
                onEditCeiling: () => unawaited(_editCeiling(room)),
              ),
            ],
          ),
        ),
        // Out of the way while dragging, without moving the drawing.
        IgnorePointer(
          ignoring: _dragging,
          child: AnimatedOpacity(
            opacity: _dragging ? 0 : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 150),
            child: _dock(room, report),
          ),
        ),
      ],
    );
  }

  Widget _dock(Room room, OutlineReport report) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: RoomTwinTokens.of(context).sheet,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, Gap.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _dockContent(room, report),
                const SizedBox(height: Gap.l),
                ChoiceRow(
                  selected: _mode,
                  onSelected: (mode) => setState(() {
                    _mode = mode;
                    _selected = null;
                    _sceneOpened |= mode == _RoomMode.scene;
                  }),
                  options: {
                    _RoomMode.plan: l10n.viewPlan,
                    _RoomMode.scene: l10n.view3d,
                    _RoomMode.list: l10n.viewList,
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dockContent(Room room, OutlineReport report) {
    final l10n = AppLocalizations.of(context);
    // An undo or a change in the list can remove what was selected.
    final selected = switch (_selected) {
      OpeningTarget(:final index) when index >= room.openings.length => null,
      WallTarget(:final index) ||
      CornerTarget(:final index) when index >= room.corners.length => null,
      final target => target,
    };
    switch (selected) {
      case null:
        return _DockPart(
          label: l10n.floorArea,
          measure: MeasureText.area(
            report.area.value,
            report.area.uncertainty,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          hint: switch (_mode) {
            _RoomMode.plan => l10n.planHint,
            _RoomMode.scene => l10n.sceneHint,
            _RoomMode.list => null,
          },
        );
      case WallTarget(index: final wall):
        final length = report.walls[wall];
        return _DockPart(
          label: l10n.wallNumber(wall + 1),
          measure: MeasureText.length(
            length.value,
            length.uncertainty,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          actions: {
            l10n.typeLength: () => _editWall(report, wall),
            l10n.addOpening: () => _addOpening(report, wall),
            l10n.addCorner: () => _addCorner(report, wall),
          },
        );
      case CornerTarget(index: final corner):
        return _DockPart(
          label: l10n.cornerNumber(corner + 1),
          actions: {l10n.removeCorner: () => _removeCorner(corner)},
        );
      case OpeningTarget(:final index):
        final opening = room.openings[index];
        return _DockPart(
          label: openingName(l10n, opening.kind),
          measure: MeasureText.length(
            opening.width,
            typedUncertainty,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          actions: {
            l10n.change: () => _editOpening(room, index),
            l10n.remove: () => _removeOpening(index),
          },
        );
    }
  }

  Future<void> _rename(String name) => showNameSheet(
    context,
    name: name,
    onSave: (name) async {
      final l10n = AppLocalizations.of(context);
      final saved = await runAndReport(context, () async {
        await ref
            .read(projectRepositoryProvider)
            .rename(widget.projectId, name);
        return true;
      });
      return saved == null ? l10n.saveFailed : null;
    },
  );

  Future<void> _confirmDelete(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.deleteRoomQuestion(name)),
          content: Text(l10n.deleteRoomBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.keepRoom),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: RoomTwinTokens.of(context).redline,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.deleteRoom),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    final deleted = await runAndReport(context, () async {
      await ref.read(projectRepositoryProvider).delete(widget.projectId);
      return true;
    });
    if (deleted != null && mounted) context.go(Routes.rooms);
  }
}

/// What is selected, its size, and what can be done with it.
class _DockPart extends StatelessWidget {
  const _DockPart({
    required this.label,
    this.measure,
    this.hint,
    this.actions = const {},
  });

  final String label;
  final Widget? measure;
  final String? hint;
  final Map<String, Future<void> Function()> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hint = this.hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: measure == null ? text.titleMedium : text.bodySmall),
        ?measure,
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Text(hint, style: text.bodySmall),
          ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Gap.m),
            child: Wrap(
              spacing: Gap.s,
              runSpacing: Gap.s,
              children: [
                for (final (index, MapEntry(key: name, value: action))
                    in actions.entries.indexed)
                  if (index == 0)
                    FilledButton(
                      onPressed: () => unawaited(action()),
                      child: Text(name),
                    )
                  else
                    OutlinedButton(
                      onPressed: () => unawaited(action()),
                      child: Text(name),
                    ),
              ],
            ),
          ),
      ],
    );
  }
}
