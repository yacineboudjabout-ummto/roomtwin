import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../engine/layout_engine.dart';
import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/design.dart';
import '../../model/item.dart';
import '../../widgets/measure_text.dart';

/// Why a layout is better or worse than the room as it is now.
@immutable
class Reason {
  const Reason(this.text, {required this.isBetter});

  final String text;
  final bool isBetter;
}

String focusName(AppLocalizations l10n, EngineFocus focus) => switch (focus) {
  EngineFocus.balanced => l10n.focusBalanced,
  EngineFocus.work => l10n.focusWork,
  EngineFocus.open => l10n.focusOpen,
  EngineFocus.calm => l10n.focusCalm,
};

/// Ways are searched in squares of 10 cm, so a width may be off by half a one.
const _wayUncertainty = 0.05;

/// Glare is looked for every quarter of an hour, so it is told in quarters.
const _glareStep = 15;

/// One sentence for each change that is large enough to be seen in it.
List<Reason> reasons(
  MeasureFormat format,
  Design now, {
  required List<Item> items,
  required List<EngineChange> changes,
  required List<EngineSpot> spots,
}) {
  final l10n = format.l10n;
  final desk = deskOf(items);
  final before = deskOf(now.items);
  // Said once, with the first thing that follows from it.
  var movedDesk =
      desk != null &&
          before != null &&
          _hasMoved(now.items[before], items[desk])
      ? desk
      : null;
  final found = <Reason>[];
  for (final change in changes) {
    var text = _sentence(format, now, change);
    if (text == null) continue;
    if (movedDesk case final index? when _isAboutDesk(change.aspect)) {
      text = _withSpot(l10n, itemName(l10n, items[index]), spots[index], text);
      movedDesk = null;
    }
    found.add(
      Reason(
        text[0].toUpperCase() + text.substring(1),
        isBetter: change.points > 0,
      ),
    );
  }
  return found;
}

bool _hasMoved(Item from, Item to) {
  final far = math.Point(from.x, from.z).distanceTo(math.Point(to.x, to.z));
  return far > 0.3 || math.cos(from.rotation - to.rotation) < 0.9;
}

bool _isAboutDesk(EngineAspect aspect) => switch (aspect) {
  EngineAspect.glare ||
  EngineAspect.windowAngle ||
  EngineAspect.chairSpace ||
  EngineAspect.daylight => true,
  EngineAspect.screenDistance ||
  EngineAspect.walkway ||
  EngineAspect.openFloor ||
  EngineAspect.airflow ||
  EngineAspect.view => false,
};

String _withSpot(
  AppLocalizations l10n,
  String item,
  EngineSpot spot,
  String change,
) => switch (spot) {
  EngineSpot.window => l10n.spotWindow(item, change),
  EngineSpot.corner => l10n.spotCorner(item, change),
  EngineSpot.wall => l10n.spotWall(item, change),
  EngineSpot.middle => l10n.spotMiddle(item, change),
};

/// Starts with a small letter. Null when both numbers look the same.
String? _sentence(MeasureFormat format, Design now, EngineChange change) {
  final l10n = format.l10n;
  final EngineChange(:before, :after) = change;
  final grows = after > before;

  String? lengths(
    String Function(String before, String after) tell, {
    double? uncertainty,
  }) {
    final room = now.room;
    String text(double metres) => format
        .length(
          metres,
          uncertainty ??
              math.sqrt(
                math.pow(room.cornerUncertainty, 2) +
                    math.pow(room.scaleUncertainty * metres, 2),
              ),
        )
        .value;
    final (a, b) = (text(before), text(after));
    return a == b ? null : tell(a, b);
  }

  String? shares(String Function(int before, int after) tell) {
    // In steps of 5%.
    int percent(double share) => (share * 20).round() * 5;
    final (a, b) = (percent(before), percent(after));
    return a == b ? null : tell(a, b);
  }

  switch (change.aspect) {
    case EngineAspect.glare:
      final (a, b) = (_minutes(before), _minutes(after));
      if (a == b) return null;
      final texts = (_duration(l10n, a), _duration(l10n, b));
      return grows
          ? l10n.glareMore(texts.$1, texts.$2)
          : l10n.glareLess(texts.$1, texts.$2);
    case EngineAspect.windowAngle:
      return grows ? l10n.sideLightMore : l10n.sideLightLess;
    case EngineAspect.chairSpace:
      return lengths(grows ? l10n.chairSpaceMore : l10n.chairSpaceLess);
    case EngineAspect.screenDistance:
      return lengths(l10n.eyesToScreen, uncertainty: _wayUncertainty);
    case EngineAspect.walkway:
      // Without any way, a broken rule says so.
      if (before == 0 || after == 0) return null;
      return lengths(
        grows ? l10n.walkwayMore : l10n.walkwayLess,
        uncertainty: _wayUncertainty,
      );
    case EngineAspect.openFloor:
      return shares(grows ? l10n.openFloorMore : l10n.openFloorLess);
    case EngineAspect.daylight:
      return grows ? l10n.daylightMore : l10n.daylightLess;
    case EngineAspect.airflow:
      return grows ? l10n.airMore : l10n.airLess;
    case EngineAspect.view:
      return grows ? l10n.viewMore : l10n.viewLess;
  }
}

int _minutes(double minutes) => (minutes / _glareStep).round() * _glareStep;

String _duration(AppLocalizations l10n, int minutes) {
  final (hours, rest) = (minutes ~/ 60, minutes % 60);
  if (hours == 0) return l10n.minutesOnly(rest);
  return rest == 0 ? l10n.hoursOnly(hours) : l10n.hoursAndMinutes(hours, rest);
}

/// A rule that is broken where something stands.
String brokenText(AppLocalizations l10n, List<Item> items, EngineBroken it) {
  final item = itemName(l10n, items[it.item]);
  return switch (it.rule) {
    EngineRule.overlap => l10n.brokenOverlap(item),
    EngineRule.outsideRoom => l10n.brokenOutside(item),
    EngineRule.blocksDoor => l10n.brokenDoor(item),
    EngineRule.coversWindow => l10n.brokenWindow(item),
    EngineRule.noWay => l10n.brokenWay(item),
    EngineRule.tooTall => l10n.brokenTall(item),
  };
}

/// Why no layout was found.
String obstacleText(AppLocalizations l10n, List<Item> items, EngineBroken it) {
  final item = itemName(l10n, items[it.item]);
  return switch (it.rule) {
    EngineRule.overlap => l10n.obstacleOverlap(item),
    EngineRule.outsideRoom => l10n.obstacleOutside(item),
    EngineRule.blocksDoor => l10n.obstacleDoor(item),
    EngineRule.coversWindow => l10n.obstacleWindow(item),
    EngineRule.noWay => l10n.obstacleWay(item),
    EngineRule.tooTall => l10n.obstacleTall(item),
  };
}
