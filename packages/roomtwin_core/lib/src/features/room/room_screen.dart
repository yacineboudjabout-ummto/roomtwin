import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/preferences_repository.dart';
import '../../data/providers.dart';
import '../../editor/room_editor.dart';
import '../../engine/furniture_engine.dart';
import '../../engine/light_engine.dart';
import '../../engine/room_engine.dart';
import '../../engine/scan_engine.dart';
import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../light/compass.dart';
import '../../light/lamps.dart';
import '../../light/room_day.dart';
import '../../light/strip_place.dart';
import '../../model/design.dart';
import '../../model/item.dart';
import '../../model/room.dart';
import '../../plan/plan_target.dart';
import '../../plan/plan_view.dart';
import '../../routing/router.dart';
import '../../scene/room_scene_view.dart';
import '../../theme/tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/action_grid.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/measure_text.dart';
import '../../widgets/message_view.dart';
import '../../widgets/mode_bar.dart';
import '../../widgets/problem_text.dart';
import '../../widgets/run_and_report.dart';
import '../export/view_picture_sheet.dart';
import '../light/direction_sheet.dart';
import '../light/lamp_sheet.dart';
import '../light/light_panel.dart';
import '../light/place_sheet.dart';
import 'catalog_sheet.dart';
import 'item_panel.dart';
import 'item_sheet.dart';
import 'room_list.dart';
import 'sheets.dart';

enum _RoomMode { plan, scene, list }

enum _MenuAction { layouts, export, rename, delete }

/// One room as a plan, in 3D, and as a list. All three edit the same room.
class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({required this.projectId, super.key});

  final int projectId;

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen>
    implements ItemDragHandler {
  var _mode = _RoomMode.plan;

  /// The 3D engine starts the first time it is needed, then stays ready.
  bool _sceneOpened = false;
  final _scene = GlobalKey<RoomSceneViewState>();
  bool _dragging = false;
  PlanTarget? _selected;

  /// The time shown in 3D. Null until a room is loaded.
  ValueNotifier<RoomMoment>? _moment;
  RoomDay? _day;
  ({Design design, RoomDay day, List<EngineGlare> found})? _glare;

  /// The furniture while a finger moves it. Saved when the finger lifts.
  ({Design start, Design now, int index, bool snapped, bool overlaps})? _held;

  RoomEditor get _editor =>
      ref.read(roomEditorProvider(widget.projectId).notifier);

  /// Applies an edit. Returns what to tell the user when it was refused.
  Future<String?> _apply(Room Function(Room room) change) =>
      _applyDesign((d) => d.copyWith(room: change(d.room)));

  Future<String?> _applyDesign(Design Function(Design design) change) async {
    final l10n = AppLocalizations.of(context);
    try {
      await _editor.editDesign(change);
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
  Future<bool> _applyAndTell(Room Function(Room room) change) =>
      _applyDesignAndTell((d) => d.copyWith(room: change(d.room)));

  Future<bool> _applyDesignAndTell(
    Design Function(Design design) change,
  ) async {
    final problem = await _applyDesign(change);
    if (problem != null) _tell(problem);
    return problem == null;
  }

  void _tell(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // Furniture

  @override
  void start(int index) {
    final design = ref.read(roomEditorProvider(widget.projectId)).value?.design;
    if (design == null) return;
    setState(() {
      _selected = ItemTarget(index);
      _held = (
        start: design,
        now: design,
        index: index,
        snapped: true,
        overlaps: false,
      );
    });
  }

  @override
  void moveTo(double x, double z, {required double tolerance}) {
    final held = _held;
    if (held == null) return;
    // From where it started, so clicking onto things never adds up.
    final placed = placeItem(
      held.start,
      held.index,
      x,
      z,
      tolerance: math.min(tolerance, 0.15),
    );
    final overlaps = isInConflict(checkFit(placed.design, held.index));
    if (overlaps && !held.overlaps) {
      unawaited(HapticFeedback.mediumImpact());
    } else if (placed.snapped && !held.snapped) {
      unawaited(HapticFeedback.selectionClick());
    }
    setState(() {
      _held = (
        start: held.start,
        now: placed.design,
        index: held.index,
        snapped: placed.snapped,
        overlaps: overlaps,
      );
    });
  }

  @override
  void end() {
    final held = _held;
    if (held == null) return;
    unawaited(_applyDesignAndTell((_) => held.now));
    setState(() => _held = null);
  }

  Future<String?> _add(Item item) async {
    final l10n = AppLocalizations.of(context);
    var found = true;
    final problem = await _applyDesign((design) {
      final added = addItem(design, item);
      found = added.found;
      return added.design;
    });
    if (problem != null || !mounted) return problem;
    final items = ref
        .read(roomEditorProvider(widget.projectId))
        .value!
        .design
        .items;
    setState(() => _selected = ItemTarget(items.length - 1));
    if (!found) _tell(l10n.noPlace(itemName(l10n, item)));
    return null;
  }

  Future<void> _chooseItem() async {
    final choice = await showCatalogSheet(context);
    if (choice == null || !mounted) return;
    final entry = choice.entry;
    if (entry == null) {
      await showNewItemSheet(context, onSave: _add);
      return;
    }
    final problem = await _add(entry.toItem());
    if (problem != null) _tell(problem);
  }

  Future<void> _changeItem(int index, Item Function(Item item) change) =>
      _applyDesignAndTell(
        (d) =>
            d.copyWith(items: [...d.items]..[index] = change(d.items[index])),
      );

  Design _resized(Design design, int index, Item changed) {
    final resized = resizeItem(design, index, changed.size);
    final hangs = (entryOf(changed.catalogId)?.raisedBy ?? 0) > 0;
    return resized.copyWith(
      items: [...resized.items]
        ..[index] = resized.items[index].copyWith(
          customName: changed.customName,
          y: hangs ? changed.y : null,
        ),
    );
  }

  ItemActions _itemActions(Design design, int index) => ItemActions(
    editSize: () => showItemSizeSheet(
      context,
      item: design.items[index],
      onSave: (changed) => _applyDesign((d) => _resized(d, index, changed)),
    ),
    // Clockwise, the way people turn things on a table.
    rotate: () => _applyDesignAndTell((d) => turnItem(d, index, -1)),
    move: (right, down) => _nudge(index, right, down),
    toggleLock: () =>
        _changeItem(index, (item) => item.copyWith(locked: !item.locked)),
    duplicate: () async {
      final problem = await _add(design.items[index].copyWith(locked: false));
      if (problem != null) _tell(problem);
    },
    remove: () async {
      setState(() => _selected = null);
      await _applyDesignAndTell((d) => removeItem(d, index));
    },
    changeLight: lightOf(design.items[index]) == null
        ? null
        : () => _changeLight(design, index),
  );

  /// Moves an item one step without dragging. Half a step is close enough to
  /// click onto something, so the next step always gets away from it.
  Future<void> _nudge(int index, int right, int down) {
    final unit =
        (ref.read(preferencesProvider).value ?? const Preferences()).unit;
    final step = moveStep(unit);
    final turns = _mode == _RoomMode.scene
        ? _scene.currentState?.quarterTurns ?? 0
        : 0;
    final (x, z) = switch (turns) {
      1 => (down, -right),
      2 => (-right, -down),
      3 => (-down, right),
      _ => (right, down),
    };
    return _applyDesignAndTell((design) {
      final item = design.items[index];
      return placeItem(
        design,
        index,
        item.x + x * step,
        item.z + z * step,
        tolerance: step * 0.49,
      ).design;
    });
  }

  /// The same panel as in the dock, for the list.
  Future<void> _openItem(int index) => showFormSheet(
    context,
    Consumer(
      builder: (context, ref, _) {
        final design = ref
            .watch(roomEditorProvider(widget.projectId))
            .value
            ?.design;
        if (design == null || index >= design.items.length) {
          return const SizedBox.shrink();
        }
        final actions = _itemActions(design, index);
        Future<void> closeAnd(Future<void> Function() action) {
          Navigator.pop(context);
          return action();
        }

        return ItemPanel(
          design: design,
          index: index,
          fit: checkFit(design, index),
          onMeasureWall: _measureWall,
          glare: _glareWords(design, index),
          actions: ItemActions(
            editSize: actions.editSize,
            rotate: actions.rotate,
            move: actions.move,
            toggleLock: actions.toggleLock,
            duplicate: () => closeAnd(actions.duplicate),
            remove: () => closeAnd(actions.remove),
            changeLight: actions.changeLight,
          ),
        );
      },
    ),
  );

  Future<void> _step(Future<void> Function() step) async {
    setState(() => _selected = null);
    await runAndReport(context, step);
  }

  static bool _isScanned(Room room) => room.scanTier != ScanTier.drawn;

  /// A scan that no tape measure has corrected yet.
  static bool _needsTape(Room room) =>
      _isScanned(room) && room.typedWalls.isEmpty;

  /// Shows which wall is meant while its length is typed.
  Future<void> _measureLongestWall(Room room, OutlineReport report) {
    final guessed = room.guessedWalls;
    final count = room.corners.length;
    // A guess, or a wall that ends at one, says nothing about the scale.
    bool isKnown(int wall) => ![
      wall,
      wall + 1,
      wall + count - 1,
    ].any((other) => guessed.contains(other % count));
    final known = [
      for (var wall = 0; wall < count; wall++)
        if (isKnown(wall)) wall,
    ];
    final walls = known.isEmpty ? [for (var i = 0; i < count; i++) i] : known;
    var longest = walls.first;
    for (final wall in walls) {
      if (report.walls[wall].value > report.walls[longest].value + 0.01) {
        longest = wall;
      }
    }
    setState(() => _selected = WallTarget(longest));
    return _measureWall(longest);
  }

  /// Asks for a length read from a tape. The field is empty, so the scanned
  /// number does not lead anyone to agree with it.
  Future<void> _measureWall(int wall) => _editWall(null, wall);

  Future<void> _editWall(OutlineReport? report, int wall) {
    final l10n = AppLocalizations.of(context);
    final room = ref.read(roomEditorProvider(widget.projectId)).value?.room;
    if (room == null) return Future.value();
    final scanned = measureRoom(room).walls[wall].value;
    double? confirmed;
    return showWallSheet(
      context,
      wall: wall,
      metres: report?.walls[wall].value,
      suggested: !_isScanned(room)
          ? null
          : _needsTape(room)
          ? WallChange.wholeRoom
          : WallChange.onlyThisWall,
      onSave: (metres, change) async {
        if (change == WallChange.onlyThisWall) {
          return _apply((room) => setWallLength(room, wall, metres));
        }
        final away = (metres / scanned - 1).abs();
        if (away > 0.1 && confirmed != metres) {
          confirmed = metres;
          return l10n.calibrationFar((away * 100).round(), wall + 1);
        }
        return _apply((room) => calibrateRoom(room, wall, metres));
      },
    );
  }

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

  Future<void> _editOpening(Room room, int index) => showOpeningSheet(
    context,
    opening: room.openings[index],
    onSave: (opening) => _apply(
      (room) => _checked(
        room.copyWith(openings: [...room.openings]..[index] = opening),
      ),
    ),
  );

  Future<void> _removeOpening(int index) async {
    setState(() => _selected = null);
    await _applyAndTell(
      (room) => room.copyWith(openings: [...room.openings]..removeAt(index)),
    );
  }

  // Light

  /// The shown day in this room. Worked out again only when something changed.
  RoomDay? _dayOf(Room room) {
    final moment = _moment ??= ValueNotifier(nowIn(room))
      ..addListener(_onMoment);
    final known = _day;
    if (known != null &&
        known.day == moment.value.day &&
        known.room.heading == room.heading &&
        known.room.latitude == room.latitude &&
        known.room.longitude == room.longitude &&
        known.room.cityId == room.cityId) {
      return known;
    }
    return _day = RoomDay.of(room, moment.value.day);
  }

  /// The slider only concerns the 3D view, but another day concerns everything.
  void _onMoment() {
    if (_day?.day != _moment?.value.day) setState(() {});
  }

  List<EngineGlare> _glareIn(Design design, RoomDay? day) {
    if (day == null) return const [];
    final known = _glare;
    if (known != null && known.design == design && known.day == day) {
      return known.found;
    }
    final found = day.glare(design);
    _glare = (design: design, day: day, found: found);
    return found;
  }

  List<String> _glareWords(Design design, int item) {
    final day = _dayOf(design.room);
    if (day == null) return const [];
    final l10n = AppLocalizations.of(context);
    final times = <EngineGlareKind, List<String>>{};
    for (final glare in _glareIn(design, day)) {
      if (glare.item != item) continue;
      (times[glare.kind] ??= []).add(glareTimes(context, day, glare));
    }
    return [
      for (final MapEntry(key: kind, value: times) in times.entries)
        kind == EngineGlareKind.directSun
            ? l10n.glareSunHere(times.join(', '))
            : l10n.glareReflectionHere(times.join(', ')),
    ];
  }

  Future<void> _setPlace(Room room) => showPlaceSheet(
    context,
    room: room,
    onSave: (place) async {
      // Asks the engine first, so a place that does not exist is never saved.
      final problem = await _apply((room) {
        skyAt(
          unixSeconds: 0,
          latitude: place.latitude,
          longitude: place.longitude,
          heading: 0,
        );
        return room.copyWith(place: place);
      });
      if (problem == null && mounted) {
        final now = nowIn(room.copyWith(place: place));
        _moment?.value = now;
      }
      return problem;
    },
  );

  Future<void> _setDirection(Room room) => showDirectionSheet(
    context,
    room: room,
    onSave: (heading) => _apply((room) => room.copyWith(heading: heading)),
  );

  Future<void> _changeLight(Design design, int index) {
    final l10n = AppLocalizations.of(context);
    return showLampSheet(
      context,
      name: itemName(l10n, design.items[index]),
      item: design.items[index],
      onChanged: (light) => _applyDesign(
        (d) => d.copyWith(
          items: [...d.items]..[index] = d.items[index].copyWith(light: light),
        ),
      ),
      onPlaced: (place) async {
        var found = true;
        final problem = await _applyDesign((d) {
          final placed = placeStrip(d, index, place);
          found = placed != null;
          return placed ?? d;
        });
        return found ? problem : l10n.noDeskOrScreen;
      },
    );
  }

  @override
  void dispose() {
    _moment?.dispose();
    super.dispose();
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
                _MenuAction.layouts => Future.sync(_openLayouts),
                _MenuAction.export => Future.sync(_openExport),
                _MenuAction.rename => _rename(name),
                _MenuAction.delete => _confirmDelete(name),
              }),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _MenuAction.layouts,
                  child: _MenuLine(Icons.auto_awesome, l10n.layouts),
                ),
                PopupMenuItem(
                  value: _MenuAction.export,
                  child: _MenuLine(Icons.ios_share, l10n.export),
                ),
                // The sample is named by the app, in every language.
                if (project?.isSample == false)
                  PopupMenuItem(
                    value: _MenuAction.rename,
                    child: _MenuLine(Icons.edit_outlined, l10n.rename),
                  ),
                PopupMenuItem(
                  value: _MenuAction.delete,
                  child: _MenuLine(Icons.delete_outline, l10n.deleteRoom),
                ),
              ],
            ),
          ],
        ],
      ),
      body: switch (editor) {
        AsyncData(value: final state?) => _body(
          _held?.now ?? state.design,
          name,
        ),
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

  Widget _body(Design design, String name) {
    final l10n = AppLocalizations.of(context);
    final room = design.room;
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
    final fits = [
      for (var i = 0; i < design.items.length; i++) checkFit(design, i),
    ];
    final selectedItem = switch (_selected) {
      ItemTarget(:final index) when index < design.items.length => index,
      _ => null,
    };
    final format = MeasureFormat.watch(context, ref);
    final day = _dayOf(room);
    final screen = MediaQuery.sizeOf(context);
    // Below the plan, the buttons would leave nothing of it on a phone held
    // sideways.
    final isBeside = screen.width > screen.height;
    return Flex(
      direction: isBeside ? Axis.horizontal : Axis.vertical,
      crossAxisAlignment: isBeside
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      children: [
        Expanded(
          child: IndexedStack(
            index: _mode.index,
            sizing: StackFit.expand,
            children: [
              PlanView(
                design: design,
                fits: fits,
                itemDrag: this,
                selected: _selected,
                onSelect: (target) => setState(() => _selected = target),
                onDragging: (dragging) => setState(() => _dragging = dragging),
                onCornerMoved: (corner, to) => unawaited(
                  _applyAndTell((room) => moveCorner(room, corner, to)),
                ),
              ),
              if (_sceneOpened)
                RoomSceneView(
                  key: _scene,
                  design: design,
                  day: day,
                  moment: _moment!,
                  active: _mode == _RoomMode.scene,
                  selectedItem: selectedItem,
                  hasConflict:
                      selectedItem != null && isInConflict(fits[selectedItem]),
                  onSelectItem: (index) => setState(
                    () => _selected = index == null ? null : ItemTarget(index),
                  ),
                  itemDrag: this,
                )
              else
                const SizedBox.expand(),
              RoomList(
                room: room,
                report: report,
                onEditWall: (wall) => unawaited(_editWall(report, wall)),
                onEditOpening: (index) => unawaited(_editOpening(room, index)),
                onEditCeiling: () => unawaited(_editCeiling(room)),
                items: [
                  for (final (index, item) in design.items.indexed)
                    (
                      itemName(l10n, item),
                      ItemAnswer.of(l10n, format, design, fits[index]),
                    ),
                ],
                onOpenItem: (index) => unawaited(_openItem(index)),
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
            child: _dock(design, report, fits, name, isBeside: isBeside),
          ),
        ),
      ],
    );
  }

  Widget _dock(
    Design design,
    OutlineReport report,
    List<EngineFit> fits,
    String name, {
    required bool isBeside,
  }) {
    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    return ConstrainedBox(
      constraints: isBeside
          ? BoxConstraints.tightFor(width: math.min(screen.width * 0.45, 380))
          : BoxConstraints(maxHeight: screen.height * 0.45),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: RoomTwinTokens.of(context).sheet,
          borderRadius: isBeside
              ? const BorderRadiusDirectional.only(
                  topStart: Radius.circular(28),
                )
              : const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.xl, Gap.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _dockContent(design, report, fits, name),
                const SizedBox(height: Gap.l),
                ModeBar(
                  selected: _mode,
                  onSelected: (mode) => setState(() {
                    _mode = mode;
                    // Furniture stays selected from the plan to 3D and back.
                    if (_selected is! ItemTarget || mode == _RoomMode.list) {
                      _selected = null;
                    }
                    _sceneOpened |= mode == _RoomMode.scene;
                  }),
                  options: {
                    _RoomMode.plan: (Icons.architecture, l10n.viewPlan),
                    _RoomMode.scene: (Icons.view_in_ar, l10n.view3d),
                    _RoomMode.list: (Icons.format_list_bulleted, l10n.viewList),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dockContent(
    Design design,
    OutlineReport report,
    List<EngineFit> fits,
    String name,
  ) {
    final l10n = AppLocalizations.of(context);
    final room = design.room;
    // An undo or a change in the list can remove what was selected.
    final selected = switch (_selected) {
      OpeningTarget(:final index) when index >= room.openings.length => null,
      ItemTarget(:final index) when index >= design.items.length => null,
      WallTarget(:final index) ||
      CornerTarget(:final index) when index >= room.corners.length => null,
      final target => target,
    };
    switch (selected) {
      case null when _mode == _RoomMode.scene:
        return _sceneDock(design, name);
      case null:
        return _DockPart(
          label: l10n.floorArea,
          measure: MeasureText.area(
            report.area.value,
            report.area.uncertainty,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          hint: switch (_mode) {
            _RoomMode.plan when room.guessedWalls.isNotEmpty =>
              l10n.guessedWallsHint,
            _ when _needsTape(room) => l10n.measureOneWallHint,
            _RoomMode.plan => l10n.planHint,
            _RoomMode.scene || _RoomMode.list => null,
          },
          actions: [
            if (_needsTape(room))
              (
                Icons.straighten,
                l10n.measureOneWall,
                () => _measureLongestWall(room, report),
              ),
            (Icons.add, l10n.addItem, _chooseItem),
            if (design.items.isNotEmpty)
              (
                Icons.auto_awesome,
                l10n.suggestLayouts,
                () async => _openLayouts(),
              ),
          ],
        );
      case ItemTarget(:final index):
        return ItemPanel(
          design: design,
          index: index,
          fit: fits[index],
          onMeasureWall: _measureWall,
          glare: _glareWords(design, index),
          actions: _itemActions(design, index),
          isDragging: _held != null,
          isIn3d: _mode == _RoomMode.scene,
        );
      case WallTarget(index: final wall):
        final length = report.walls[wall];
        final isGuess = room.guessedWalls.contains(wall);
        return _DockPart(
          label: l10n.wallNumber(wall + 1),
          measure: MeasureText.length(
            length.value,
            length.uncertainty,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          hint: isGuess ? l10n.guessedWall : null,
          actions: [
            if (isGuess)
              (
                Icons.check,
                l10n.wallIsRight,
                () => _applyAndTell(
                  (room) => room.copyWith(
                    guessedWalls: {...room.guessedWalls}..remove(wall),
                  ),
                ),
              ),
            (Icons.straighten, l10n.typeLength, () => _editWall(report, wall)),
            (
              Icons.sensor_door_outlined,
              l10n.addOpening,
              () => _addOpening(report, wall),
            ),
            (
              Icons.polyline_outlined,
              l10n.addCorner,
              () => _addCorner(report, wall),
            ),
          ],
        );
      case CornerTarget(index: final corner):
        return _DockPart(
          label: l10n.cornerNumber(corner + 1),
          actions: [
            (
              Icons.delete_outline,
              l10n.removeCorner,
              () => _removeCorner(corner),
            ),
          ],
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
          actions: [
            (Icons.edit_outlined, l10n.change, () => _editOpening(room, index)),
            (Icons.delete_outline, l10n.remove, () => _removeOpening(index)),
          ],
        );
    }
  }

  Widget _sceneDock(Design design, String name) {
    final l10n = AppLocalizations.of(context);
    final day = _dayOf(design.room);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LightPanel(
          design: design,
          day: day,
          glare: _glareIn(design, day),
          moment: _moment!,
          onPlace: () => unawaited(_setPlace(design.room)),
          onDirection: () => unawaited(_setDirection(design.room)),
        ),
        if (day == null) ...[
          const SizedBox(height: Gap.s),
          Text(l10n.sceneHint, style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: Gap.s),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              ActionButton(
                icon: Icons.add,
                label: l10n.addItem,
                onPressed: () => unawaited(_chooseItem()),
              ),
              ActionButton(
                icon: Icons.photo_camera_outlined,
                label: l10n.saveView,
                onPressed: () => unawaited(_saveView(name)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Suggestions, and layouts kept earlier.
  void _openLayouts() {
    setState(() => _selected = null);
    context.go(Routes.layouts(widget.projectId));
  }

  void _openExport() {
    setState(() => _selected = null);
    context.go(Routes.export(widget.projectId));
  }

  /// Takes a picture of the 3D view as it is now.
  Future<void> _saveView(String name) async {
    final l10n = AppLocalizations.of(context);
    try {
      final image = await _scene.currentState?.capture();
      if (image == null) return _tell(l10n.exportFailed);
      if (!mounted) return image.dispose();
      await showViewPictureSheet(context, image: image, room: name);
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'roomtwin_core',
          context: ErrorDescription('while taking a picture of the 3D view'),
        ),
      );
      _tell(l10n.exportFailed);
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

class _MenuLine extends StatelessWidget {
  const _MenuLine(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 21, color: RoomTwinTokens.of(context).action),
      const SizedBox(width: Gap.m),
      Flexible(child: Text(label)),
    ],
  );
}

/// What is selected, its size, and what can be done with it.
class _DockPart extends StatelessWidget {
  const _DockPart({
    required this.label,
    this.measure,
    this.hint,
    this.actions = const [],
  });

  final String label;
  final Widget? measure;
  final String? hint;
  final List<GridAction> actions;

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
            child: ActionGrid(actions),
          ),
      ],
    );
  }
}
