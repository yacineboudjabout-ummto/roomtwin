import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/furniture_engine.dart';
import '../engine/room_engine.dart';
import '../furniture/catalog.dart';
import '../l10n/generated/app_localizations.dart';
import '../model/design.dart';
import '../model/item.dart';
import '../model/room.dart';
import '../theme/tokens.dart';
import '../widgets/measure_text.dart';
import 'plan_painter.dart';
import 'plan_target.dart';
import 'plan_viewport.dart';

/// Moves furniture. Shared by the plan and the 3D view, so both behave the
/// same and one drag is one step to undo.
abstract interface class ItemDragHandler {
  void start(int index);

  /// Where the middle of the item would be, in metres.
  void moveTo(double x, double z, {required double tolerance});
  void end();
}

/// How close furniture must come to click onto something, in pixels.
const snapReach = 12.0;

/// Space around the room for its dimension lines.
const _padding = 64.0;

/// For a drawing without them. Walls are drawn outside the room.
const _sketchPadding = 10.0;
const _namedSketchPadding = 24.0;

/// The room from above. Drag a corner or furniture to move it, or the floor to
/// look around.
class PlanView extends ConsumerStatefulWidget {
  const PlanView({
    required this.design,
    required this.fits,
    required this.selected,
    required this.onSelect,
    required this.onCornerMoved,
    required this.onDragging,
    required this.itemDrag,
    super.key,
  });

  final Design design;

  /// One per item.
  final List<EngineFit> fits;
  final PlanTarget? selected;
  final ValueChanged<PlanTarget?> onSelect;

  /// Called once, when the finger lifts.
  final void Function(int corner, Corner to) onCornerMoved;

  /// True while a corner is being dragged.
  final ValueChanged<bool> onDragging;
  final ItemDragHandler itemDrag;

  Room get room => design.room;

  @override
  ConsumerState<PlanView> createState() => PlanViewState();
}

@visibleForTesting
class PlanViewState extends ConsumerState<PlanView> {
  Size _size = Size.zero;

  /// Set once the user zooms or pans. Until then the plan always fits.
  PlanViewport? _chosen;
  ({int corner, Room room, bool aligned})? _drag;
  bool _touching = false;

  /// Where the finger holds an item, from its middle, in metres.
  Corner? _grip;
  late PlanViewport _gestureStart;
  late Offset _focalStart;

  /// Where the finger touched. A drag is only recognised after it has moved a
  /// little, which would be too late to know what it meant to grab.
  Offset _down = Offset.zero;

  /// Stays put during a drag, even if the space around the plan changes.
  PlanViewport get viewport => _drag != null || _grip != null
      ? _gestureStart
      : _chosen ??
            PlanViewport.fit(widget.room.corners, _size, padding: _padding);

  void _start(ScaleStartDetails details) {
    _gestureStart = viewport;
    _touching = true;
    _focalStart = details.localFocalPoint;
    if (details.pointerCount != 1) return;
    final target = findTarget(
      widget.room,
      viewport,
      _down,
      items: widget.design.items,
    );
    if (target case ItemTarget(:final index)) {
      final item = widget.design.items[index];
      if (item.locked) return;
      final finger = viewport.toRoom(_down);
      setState(() => _grip = Corner(finger.x - item.x, finger.z - item.z));
      widget.itemDrag.start(index);
      return;
    }
    if (target is! CornerTarget) return;
    setState(() {
      _drag = (corner: target.index, room: widget.room, aligned: false);
    });
    widget.onSelect(null);
    widget.onDragging(true);
  }

  void _update(ScaleUpdateDetails details) {
    final grip = _grip;
    if (grip != null) {
      final finger = viewport.toRoom(details.localFocalPoint);
      widget.itemDrag.moveTo(
        finger.x - grip.x,
        finger.z - grip.z,
        tolerance: snapReach / viewport.scale,
      );
      return;
    }
    final drag = _drag;
    if (drag == null) {
      setState(() {
        _chosen = _gestureStart
            .moved(details.localFocalPoint - _focalStart)
            .zoomed(details.scale, details.localFocalPoint);
      });
      return;
    }
    final view = viewport;
    try {
      final snap = snapCorner(
        widget.room,
        drag.corner,
        view.toRoom(details.localFocalPoint),
        tolerance: 12 / view.scale,
      );
      final room = moveCorner(widget.room, drag.corner, snap.position);
      if (snap.aligned && !drag.aligned) {
        unawaited(HapticFeedback.selectionClick());
      }
      setState(() {
        _drag = (corner: drag.corner, room: room, aligned: snap.aligned);
      });
    } on EngineFailure {
      // The finger is somewhere a corner cannot go. The drawing stays at the
      // last place that works, which is what the user sees and what is saved.
    }
  }

  void _end(ScaleEndDetails _) {
    final drag = _drag;
    final heldItem = _grip != null;
    setState(() {
      _touching = false;
      _drag = null;
      _grip = null;
    });
    if (heldItem) widget.itemDrag.end();
    if (drag == null) return;
    widget.onDragging(false);
    widget.onCornerMoved(drag.corner, drag.room.corners[drag.corner]);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _size = constraints.biggest;
      return Semantics(
        label: AppLocalizations.of(context).planDescription,
        child: Listener(
          onPointerDown: (event) => _down = event.localPosition,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (details) => widget.onSelect(
              findTarget(
                widget.room,
                viewport,
                details.localPosition,
                items: widget.design.items,
              ),
            ),
            onScaleStart: _start,
            onScaleUpdate: _update,
            onScaleEnd: _end,
            child: TweenAnimationBuilder(
              tween: _ViewportTween(end: viewport),
              // Follows the fingers at once, and glides when the plan refits.
              duration: _touching || MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              builder: (context, view, _) => PlanDrawing(
                room: _drag?.room ?? widget.room,
                items: widget.design.items,
                fits: widget.fits,
                view: view,
                selected: _drag == null
                    ? widget.selected
                    : CornerTarget(_drag!.corner),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ViewportTween extends Tween<PlanViewport> {
  _ViewportTween({super.end});

  @override
  PlanViewport lerp(double t) => PlanViewport(
    scale: lerpDouble(begin!.scale, end!.scale, t)!,
    origin: Offset.lerp(begin!.origin, end!.origin, t)!,
  );
}

/// The drawing alone, without gestures.
class PlanDrawing extends ConsumerWidget {
  const PlanDrawing({
    required this.room,
    super.key,
    this.items = const [],
    this.fits = const [],
    this.view,
    this.selected,
    this.showHandles = true,
  }) : _isSketch = false,
       hasGrid = true,
       showNames = true;

  /// Walls and furniture without measurements, for small sizes.
  const PlanDrawing.sketch({
    required this.room,
    required this.items,
    required this.fits,
    super.key,
    this.showNames = false,
    this.hasGrid = true,
  }) : view = null,
       selected = null,
       showHandles = false,
       _isSketch = true;

  final Room room;
  final List<Item> items;
  final List<EngineFit> fits;

  /// Fits the room when null.
  final PlanViewport? view;
  final PlanTarget? selected;
  final bool showHandles;

  /// Of the furniture.
  final bool showNames;
  final bool hasGrid;
  final bool _isSketch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final format = MeasureFormat.watch(context, ref);
    final walls = measureRoom(room).walls;
    final chosen = switch (selected) {
      ItemTarget(:final index) when index < fits.length => fits[index],
      _ => null,
    };
    return LayoutBuilder(
      builder: (context, constraints) => CustomPaint(
        size: constraints.biggest,
        painter: PlanPainter(
          room: room,
          view:
              view ??
              PlanViewport.fit(
                room.corners,
                constraints.biggest,
                padding: !_isSketch
                    ? _padding
                    : showNames
                    ? _namedSketchPadding
                    : _sketchPadding,
              ),
          tokens: RoomTwinTokens.of(context),
          wallLabels: [
            for (final wall in walls)
              format.length(wall.value, wall.uncertainty).value,
          ],
          labelStyle: format.planLabelStyle(context),
          textDirection: Directionality.of(context),
          selected: selected,
          showHandles: showHandles,
          showDimensions: !_isSketch,
          showNames: showNames,
          hasGrid: hasGrid,
          items: [
            for (final (index, item) in items.indexed)
              PlanItem(item, itemName(format.l10n, item), fits[index]),
          ],
          gapLabels: [
            if (chosen != null)
              for (final gap in chosen.gaps)
                format.length(gap.distance.abs(), chosen.uncertainty).value,
          ],
        ),
      ),
    );
  }
}
