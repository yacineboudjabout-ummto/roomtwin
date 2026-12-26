import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../light/room_day.dart';
import '../../model/room.dart';
import '../../theme/tokens.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/form_sheet.dart';
import 'light_texts.dart';

/// Asks which way the room faces, by looking straight at one wall. The compass
/// can help, but the user has the last word: indoors it is often wrong.
Future<void> showDirectionSheet(
  BuildContext context, {
  required Room room,
  required TrySave<double> onSave,
}) => showFormSheet(context, _DirectionSheet(room: room, onSave: onSave));

class _DirectionSheet extends ConsumerStatefulWidget {
  const _DirectionSheet({required this.room, required this.onSave});

  final Room room;
  final TrySave<double> onSave;

  @override
  ConsumerState<_DirectionSheet> createState() => _DirectionSheetState();
}

class _DirectionSheetState extends ConsumerState<_DirectionSheet>
    with SheetSaving {
  /// A wall with a window is the easiest to recognise.
  late int _wall =
      widget.room.openings
          .where((o) => o.kind == OpeningKind.window)
          .firstOrNull
          ?.wallIndex ??
      0;

  /// Compass direction of the wall, in degrees.
  late double _facing = widget.room.heading == null
      ? 0
      : degrees(wallFaces(widget.room, _wall));
  StreamSubscription<double>? _compass;
  bool _hasNoCompass = false;

  @override
  void dispose() {
    unawaited(_compass?.cancel());
    super.dispose();
  }

  void _stop() {
    unawaited(_compass?.cancel());
    _compass = null;
  }

  void _start() {
    var heard = false;
    setState(() {
      _hasNoCompass = false;
      _compass = ref
          .read(compassProvider)
          .readings(
            latitude: widget.room.latitude,
            longitude: widget.room.longitude,
          )
          .listen(
            (degrees) {
              heard = true;
              setState(() => _facing = degrees % 360);
            },
            onDone: () => setState(() {
              _compass = null;
              _hasNoCompass = !heard;
            }),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final room = widget.room;
    final isListening = _compass != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle(l10n.whichWay),
        ChoiceRow(
          label: l10n.lookAtWall,
          selected: _wall,
          onSelected: (wall) => setState(() {
            // The answer belongs to the wall, not to the number.
            if (room.heading != null) _facing = degrees(wallFaces(room, wall));
            _wall = wall;
          }),
          options: {
            for (var i = 0; i < room.corners.length; i++)
              i: l10n.wallNumber(i + 1),
          },
        ),
        const SizedBox(height: Gap.l),
        Semantics(
          liveRegion: !isListening,
          child: Text(
            '${directionName(l10n, _facing)}, ${_facing.round() % 360}°',
            style: text.headlineSmall,
          ),
        ),
        Slider(
          value: _facing.clamp(0, 359),
          max: 359,
          divisions: 359,
          semanticFormatterCallback: (value) =>
              '${directionName(l10n, value)}, ${value.round()}°',
          onChanged: (value) => setState(() {
            _stop();
            _facing = value;
          }),
        ),
        Text(
          _hasNoCompass
              ? l10n.noCompass
              : isListening
              ? l10n.compassHelp
              : l10n.directionHelp,
          style: text.bodySmall,
        ),
        const SizedBox(height: Gap.s),
        OutlinedButton(
          onPressed: isListening ? () => setState(_stop) : _start,
          child: Text(isListening ? l10n.holdDirection : l10n.useCompass),
        ),
        saveButton(() {
          _stop();
          final heading = headingFrom(room, _wall, _facing * math.pi / 180);
          unawaited(save(() => widget.onSave(heading)));
        }),
      ],
    );
  }
}
