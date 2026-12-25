import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../engine/room_engine.dart';
import '../l10n/generated/app_localizations.dart';
import '../model/room.dart';
import '../theme/tokens.dart';
import '../widgets/measure_text.dart';
import 'plan_painter.dart';
import 'plan_target.dart';
import 'plan_viewport.dart';

/// Space around the room for its dimension lines.
const _padding = 64.0;

/// The room from above. Drag a corner to move it, or the floor to look around.
class PlanView extends ConsumerStatefulWidget {
  const PlanView({
    required this.room,
    required this.selected,
    required this.onSelect,
    required this.onCornerMoved,
    required this.onDragging,
    super.key,
  });

  final Room room;
  final PlanTarget? selected;
  final ValueChanged<PlanTarget?> onSelect;

  /// Called once, when the finger lifts.
  final void Function(int corner, Corner to) onCornerMoved;

  /// True while a corner is being dragged.
  final ValueChanged<bool> onDragging;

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
  late PlanViewport _gestureStart;
  late Offset _focalStart;

  /// Stays put during a drag, even if the space around the plan changes.
  PlanViewport get viewport => _drag != null
      ? _gestureStart
      : _chosen ??
            PlanViewport.fit(widget.room.corners, _size, padding: _padding);

  void _start(ScaleStartDetails details) {
    _gestureStart = viewport;
    _touching = true;
    _focalStart = details.localFocalPoint;
    if (details.pointerCount != 1) return;
    final target = findTarget(widget.room, viewport, details.localFocalPoint);
    if (target is! CornerTarget) return;
    setState(() {
      _drag = (corner: target.index, room: widget.room, aligned: false);
    });
    widget.onSelect(null);
    widget.onDragging(true);
  }

  void _update(ScaleUpdateDetails details) {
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
    setState(() {
      _touching = false;
      _drag = null;
    });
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
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) => widget.onSelect(
            findTarget(widget.room, viewport, details.localPosition),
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
              view: view,
              selected: _drag == null
                  ? widget.selected
                  : CornerTarget(_drag!.corner),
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
    this.view,
    this.selected,
    this.showHandles = true,
  });

  final Room room;

  /// Fits the room when null.
  final PlanViewport? view;
  final PlanTarget? selected;
  final bool showHandles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final format = MeasureFormat.watch(context, ref);
    final walls = measureRoom(room).walls;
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
                padding: _padding,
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
        ),
      ),
    );
  }
}
