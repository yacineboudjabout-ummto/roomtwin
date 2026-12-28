import 'package:material_ui/material_ui.dart';

import '../../engine/light_engine.dart';
import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../light/cities.dart';
import '../../light/compass.dart';
import '../../light/room_day.dart';
import '../../model/design.dart';
import '../../theme/tokens.dart';
import '../../units/digits.dart';
import '../../widgets/action_button.dart';
import 'light_texts.dart';

/// Moves through the day in 3D, or asks where the room is.
class LightPanel extends StatelessWidget {
  const LightPanel({
    required this.design,
    required this.day,
    required this.glare,
    required this.moment,
    required this.onPlace,
    required this.onDirection,
    super.key,
  });

  final Design design;

  /// Null until the room has a place and a direction.
  final RoomDay? day;

  /// Of this day, for all screens.
  final List<EngineGlare> glare;
  final ValueNotifier<RoomMoment> moment;
  final VoidCallback onPlace;
  final VoidCallback onDirection;

  static final _link = TextButton.styleFrom(padding: EdgeInsets.zero);

  Future<void> _pickDay(BuildContext context) async {
    final now = moment.value;
    final day = await showDatePicker(
      context: context,
      initialDate: now.day,
      firstDate: DateTime.utc(now.day.year - 1),
      lastDate: DateTime.utc(now.day.year + 2, 12, 31),
    );
    if (day == null) return;
    moment.value = RoomMoment(
      DateTime.utc(day.year, day.month, day.day),
      moment.value.minutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final day = this.day;
    final room = design.room;
    if (day == null) {
      final hasPlace = room.latitude != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SignPatch(Icons.wb_sunny_outlined),
              const SizedBox(width: Gap.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.lightUnknownTitle, style: text.titleMedium),
                    Text(l10n.lightUnknownBody, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.m),
          ActionButton(
            icon: hasPlace ? Icons.explore_outlined : Icons.place_outlined,
            label: hasPlace ? l10n.setDirection : l10n.setPlace,
            isMain: true,
            onPressed: hasPlace ? onDirection : onPlace,
          ),
        ],
      );
    }
    final facing = degrees(room.heading!);
    final city = cityOf(room.cityId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder(
          valueListenable: moment,
          builder: (context, now, _) => _Clock(
            day: day,
            minutes: now.minutes.clamp(0, day.length - 1),
            onChanged: (minutes) => moment.value = RoomMoment(now.day, minutes),
          ),
        ),
        for (final (:screen, :kind, :times) in _disturbed(context, day))
          _GlareLine(
            kind == EngineGlareKind.directSun
                ? l10n.glareSun(screen, times)
                : l10n.glareReflection(screen, times),
          ),
        const SizedBox(height: Gap.xs),
        Wrap(
          spacing: Gap.l,
          children: [
            TextButton(
              style: _link,
              onPressed: () => _pickDay(context),
              child: Text(
                withSameDigits(
                  MaterialLocalizations.of(context).formatMediumDate(day.day),
                ),
              ),
            ),
            TextButton(
              style: _link,
              onPressed: onPlace,
              child: Text(city?.name(l10n) ?? l10n.ownPlace),
            ),
            TextButton(
              style: _link,
              onPressed: onDirection,
              child: Text(l10n.planTopFaces(directionName(l10n, facing))),
            ),
          ],
        ),
      ],
    );
  }

  /// One line for each screen and cause, with all its times.
  Iterable<({String screen, EngineGlareKind kind, String times})> _disturbed(
    BuildContext context,
    RoomDay day,
  ) sync* {
    final l10n = AppLocalizations.of(context);
    final groups = <(int, EngineGlareKind), List<String>>{};
    for (final g in glare) {
      (groups[(g.item, g.kind)] ??= []).add(glareTimes(context, day, g));
    }
    for (final MapEntry(key: (item, kind), value: times) in groups.entries) {
      yield (
        screen: itemName(l10n, design.items[item]),
        kind: kind,
        times: times.join(', '),
      );
    }
  }
}

/// Such as "8:10 to 9:30".
String glareTimes(BuildContext context, RoomDay day, EngineGlare glare) =>
    AppLocalizations.of(context).fromTo(
      clockText(context, day, glare.from),
      clockText(context, day, glare.to),
    );

class _GlareLine extends StatelessWidget {
  const _GlareLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Gap.s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.wb_sunny_outlined,
          size: 20,
          color: RoomTwinTokens.of(context).redline,
        ),
        const SizedBox(width: Gap.s),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}

/// The time, where the sun is, the slider and the quick buttons.
class _Clock extends StatelessWidget {
  const _Clock({
    required this.day,
    required this.minutes,
    required this.onChanged,
  });

  final RoomDay day;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final time = clockText(context, day, minutes);
    final sky = day.skyOf(minutes);
    final height = degrees(sky.elevation).round();
    final where = height > 0
        ? l10n.sunAt(height, directionName(l10n, degrees(sky.azimuth)))
        : height > -6
        ? l10n.twilight
        : l10n.sunIsDown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Gap.m,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(time, style: text.headlineSmall),
            Text(where, style: text.bodyMedium),
          ],
        ),
        Slider(
          value: minutes.toDouble(),
          max: day.length - 1,
          semanticFormatterCallback: (value) =>
              clockText(context, day, value.round()),
          onChanged: (value) => onChanged(value.round()),
        ),
        Wrap(
          spacing: 6,
          runSpacing: Gap.xs,
          children: [
            for (final (icon, name, at) in [
              (Icons.wb_twilight, l10n.morning, day.morning),
              (Icons.wb_sunny_outlined, l10n.noon, day.noon),
              (Icons.nights_stay_outlined, l10n.evening, day.evening),
              (Icons.dark_mode_outlined, l10n.night, day.night),
            ])
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  // Four fit beside each other on most phones.
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: () => onChanged(at),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 6),
                    Icon(icon, size: 20),
                    Text(name),
                    const SizedBox(height: Gap.xs),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
