import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../light/room_day.dart';
import '../../units/digits.dart';

double degrees(double radians) => radians * 180 / math.pi;

/// Such as "south-east".
String directionName(AppLocalizations l10n, double degrees) {
  final names = [
    l10n.north,
    l10n.northEast,
    l10n.east,
    l10n.southEast,
    l10n.south,
    l10n.southWest,
    l10n.west,
    l10n.northWest,
  ];
  return names[(degrees / 45).round() % 8];
}

/// The time on the clock of the room, the way the user writes times.
String clockText(BuildContext context, RoomDay day, int minutes) {
  final (:hour, :minute) = day.clock.shown(day.day, minutes);
  return withSameDigits(
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: hour, minute: minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    ),
  );
}
