import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../light/cities.dart';
import '../../model/room.dart';
import '../../theme/tokens.dart';
import '../../widgets/form_sheet.dart';

/// Asks where the room is: a city, or coordinates. Never reads GPS.
Future<void> showPlaceSheet(
  BuildContext context, {
  required Room room,
  required TrySave<RoomPlace> onSave,
}) => showFormSheet(context, _PlaceSheet(room: room, onSave: onSave));

class _PlaceSheet extends ConsumerStatefulWidget {
  const _PlaceSheet({required this.room, required this.onSave});

  final Room room;
  final TrySave<RoomPlace> onSave;

  @override
  ConsumerState<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends ConsumerState<_PlaceSheet> with SheetSaving {
  final _search = TextEditingController();
  late final _latitude = TextEditingController(
    text: widget.room.latitude?.toString(),
  );
  late final _longitude = TextEditingController(
    text: widget.room.longitude?.toString(),
  );
  late bool _typed = widget.room.latitude != null && widget.room.cityId == null;

  @override
  void dispose() {
    _search.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  void _pick(City city) => unawaited(
    save(
      () => widget.onSave((
        latitude: city.latitude,
        longitude: city.longitude,
        cityId: city.id,
      )),
    ),
  );

  static double? _number(TextEditingController field) =>
      double.tryParse(field.text.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    if (_typed) {
      final latitude = _number(_latitude);
      final longitude = _number(_longitude);
      const digits = TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          sheetTitle(l10n.whereIsRoom),
          TextField(
            controller: _latitude,
            keyboardType: digits,
            onChanged: (_) => setState(() => problem = null),
            decoration: InputDecoration(labelText: l10n.latitude),
          ),
          const SizedBox(height: Gap.l),
          TextField(
            controller: _longitude,
            keyboardType: digits,
            onChanged: (_) => setState(() => problem = null),
            decoration: InputDecoration(labelText: l10n.longitude),
          ),
          const SizedBox(height: Gap.s),
          Text(l10n.coordinatesHelp, style: text.bodySmall),
          saveButton(
            latitude == null || longitude == null
                ? null
                : () => unawaited(
                    save(
                      () => widget.onSave((
                        latitude: latitude,
                        longitude: longitude,
                        cityId: null,
                      )),
                    ),
                  ),
          ),
          TextButton(
            onPressed: () => setState(() => _typed = false),
            child: Text(l10n.pickCity),
          ),
        ],
      );
    }
    final found = [
      for (final city in cities)
        if (city.matches(_search.text)) city,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle(l10n.whereIsRoom),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: l10n.searchCity),
        ),
        const SizedBox(height: Gap.s),
        Text(l10n.cityHelp, style: text.bodySmall),
        const SizedBox(height: Gap.s),
        SizedBox(
          height: 240,
          child: found.isEmpty
              ? Center(child: Text(l10n.noCity, style: text.bodyMedium))
              : ListView.builder(
                  itemCount: found.length,
                  itemBuilder: (context, index) => ListTile(
                    title: Text(found[index].name(l10n)),
                    selected: found[index].id == widget.room.cityId,
                    onTap: () => _pick(found[index]),
                  ),
                ),
        ),
        TextButton(
          onPressed: () => setState(() => _typed = true),
          child: Text(l10n.typeCoordinates),
        ),
      ],
    );
  }
}
