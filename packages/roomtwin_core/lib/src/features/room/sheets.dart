import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../model/room.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
import '../../widgets/choice_row.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/length_field.dart';
import '../../widgets/measure_text.dart';

/// Asks for one length. Stays open until it is saved or dismissed.
Future<void> showLengthSheet(
  BuildContext context, {
  required String title,
  required TrySave<double> onSave,
  double? metres,
}) => showFormSheet(
  context,
  _LengthSheet(title: title, metres: metres, onSave: onSave),
);

/// What a measured wall corrects.
enum WallChange {
  /// Every wall, by the same share.
  wholeRoom,
  onlyThisWall,
}

/// Asks for the real length of a wall. With [suggested], the user also chooses
/// what it corrects; without, only the wall changes.
Future<void> showWallSheet(
  BuildContext context, {
  required int wall,
  required Future<String?> Function(double metres, WallChange change) onSave,
  double? metres,
  WallChange? suggested,
}) => showFormSheet(
  context,
  _WallSheet(wall: wall, metres: metres, suggested: suggested, onSave: onSave),
);

Future<void> showNameSheet(
  BuildContext context, {
  required String name,
  required TrySave<String> onSave,
}) => showFormSheet(context, _NameSheet(name: name, onSave: onSave));

/// Asks for a door, window or passage in the wall of [opening].
Future<void> showOpeningSheet(
  BuildContext context, {
  required Opening opening,
  required TrySave<Opening> onSave,
}) => showFormSheet(context, _OpeningSheet(opening: opening, onSave: onSave));

class _LengthSheet extends ConsumerStatefulWidget {
  const _LengthSheet({
    required this.title,
    required this.metres,
    required this.onSave,
  });

  final String title;

  /// Null to start empty.
  final double? metres;
  final TrySave<double> onSave;

  @override
  ConsumerState<_LengthSheet> createState() => _LengthSheetState();
}

class _LengthSheetState extends ConsumerState<_LengthSheet> with SheetSaving {
  LengthController? _length;

  @override
  void dispose() {
    _length?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final format = MeasureFormat.watch(context, ref);
    final metres = widget.metres;
    final length = _length ??= metres == null
        ? LengthController()
        : (LengthController.of(metres, format)..selectAll());
    void submit() {
      final metres = length.read(format.unit);
      unawaited(save(metres == null ? null : () => widget.onSave(metres)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LengthField(
          controller: length,
          label: widget.title,
          autofocus: true,
          showError: tried,
          onChanged: () => setState(() => problem = null),
          onSubmitted: submit,
        ),
        saveButton(submit),
      ],
    );
  }
}

class _WallSheet extends ConsumerStatefulWidget {
  const _WallSheet({
    required this.wall,
    required this.metres,
    required this.suggested,
    required this.onSave,
  });

  final int wall;
  final double? metres;
  final WallChange? suggested;
  final Future<String?> Function(double metres, WallChange change) onSave;

  @override
  ConsumerState<_WallSheet> createState() => _WallSheetState();
}

class _WallSheetState extends ConsumerState<_WallSheet> with SheetSaving {
  LengthController? _length;
  late WallChange _change = widget.suggested ?? WallChange.onlyThisWall;

  @override
  void dispose() {
    _length?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = MeasureFormat.watch(context, ref);
    final metres = widget.metres;
    final length = _length ??= metres == null
        ? LengthController()
        : (LengthController.of(metres, format)..selectAll());
    void submit() {
      final metres = length.read(format.unit);
      unawaited(
        save(metres == null ? null : () => widget.onSave(metres, _change)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LengthField(
          controller: length,
          label: l10n.wallLength(widget.wall + 1),
          autofocus: true,
          showError: tried,
          onChanged: () => setState(() => problem = null),
          onSubmitted: submit,
        ),
        if (widget.suggested != null) ...[
          const SizedBox(height: Gap.l),
          ChoiceRow(
            label: l10n.wallChange,
            selected: _change,
            onSelected: (change) => setState(() {
              _change = change;
              problem = null;
            }),
            options: {
              WallChange.wholeRoom: l10n.wholeRoom,
              WallChange.onlyThisWall: l10n.onlyThisWall,
            },
          ),
        ],
        saveButton(submit),
      ],
    );
  }
}

class _NameSheet extends ConsumerStatefulWidget {
  const _NameSheet({required this.name, required this.onSave});

  final String name;
  final TrySave<String> onSave;

  @override
  ConsumerState<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends ConsumerState<_NameSheet> with SheetSaving {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void submit() {
      final name = _name.text.trim();
      unawaited(save(name.isEmpty ? null : () => widget.onSave(name)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => submit(),
          decoration: InputDecoration(
            labelText: AppLocalizations.of(context).roomName,
          ),
        ),
        saveButton(_name.text.trim().isEmpty ? null : submit),
      ],
    );
  }
}

class _OpeningSheet extends ConsumerStatefulWidget {
  const _OpeningSheet({required this.opening, required this.onSave});

  final Opening opening;
  final TrySave<Opening> onSave;

  @override
  ConsumerState<_OpeningSheet> createState() => _OpeningSheetState();
}

class _OpeningSheetState extends ConsumerState<_OpeningSheet> with SheetSaving {
  late OpeningKind _kind = widget.opening.kind;
  late HingeSide _hinge = widget.opening.hinge ?? HingeSide.left;
  late DoorSwing _swing = widget.opening.swing ?? DoorSwing.inward;
  _OpeningFields? _fields;

  @override
  void dispose() {
    _fields?.dispose();
    super.dispose();
  }

  Opening? _read(_OpeningFields fields, LengthUnit unit) {
    final offset = fields.offset.read(unit);
    final width = fields.width.read(unit);
    final height = fields.height.read(unit);
    // Only windows start above the floor.
    final sill = _kind == OpeningKind.window ? fields.sill.read(unit) : 0.0;
    if (offset == null || width == null || height == null || sill == null) {
      return null;
    }
    if (width == 0 || height == 0) return null;
    final isDoor = _kind == OpeningKind.door;
    return Opening(
      kind: _kind,
      wallIndex: widget.opening.wallIndex,
      offset: offset,
      width: width,
      height: height,
      sillHeight: sill,
      hinge: isDoor ? _hinge : null,
      swing: isDoor ? _swing : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = MeasureFormat.watch(context, ref);
    final fields = _fields ??= _OpeningFields(widget.opening, format);

    Widget field(
      LengthController controller,
      String label, {
      String? help,
      bool allowZero = false,
    }) => Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: LengthField(
        controller: controller,
        label: label,
        help: help,
        allowZero: allowZero,
        showError: tried,
        onChanged: () => setState(() => problem = null),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle(l10n.wallNumber(widget.opening.wallIndex + 1)),
        ChoiceRow(
          selected: _kind,
          onSelected: (kind) => setState(() {
            _kind = kind;
            // Common sizes, for the user to correct. The kind that is already
            // saved keeps its own.
            final saved = widget.opening;
            final isWindow = kind == OpeningKind.window;
            final (height, sill) = kind == saved.kind
                ? (saved.height, saved.sillHeight)
                : (isWindow ? 1.2 : 2.05, isWindow ? 0.9 : 0.0);
            fields.height.suggest(height, format);
            fields.sill.suggest(sill, format);
          }),
          options: {
            for (final kind in OpeningKind.values)
              kind: openingName(l10n, kind),
          },
        ),
        field(
          fields.offset,
          l10n.openingOffset,
          help: l10n.openingOffsetHelp,
          allowZero: true,
        ),
        field(fields.width, l10n.openingWidth),
        field(fields.height, l10n.openingHeight),
        if (_kind == OpeningKind.window)
          field(fields.sill, l10n.openingSill, allowZero: true),
        if (_kind == OpeningKind.door) ...[
          const SizedBox(height: Gap.l),
          ChoiceRow(
            label: l10n.hinge,
            selected: _hinge,
            onSelected: (hinge) => setState(() => _hinge = hinge),
            options: {
              HingeSide.left: l10n.hingeLeft,
              HingeSide.right: l10n.hingeRight,
            },
          ),
          const SizedBox(height: Gap.l),
          ChoiceRow(
            label: l10n.opens,
            selected: _swing,
            onSelected: (swing) => setState(() => _swing = swing),
            options: {
              DoorSwing.inward: l10n.opensInward,
              DoorSwing.outward: l10n.opensOutward,
            },
          ),
        ],
        saveButton(() {
          final opening = _read(fields, format.unit);
          unawaited(
            save(opening == null ? null : () => widget.onSave(opening)),
          );
        }),
      ],
    );
  }
}

class _OpeningFields {
  _OpeningFields(Opening o, MeasureFormat format)
    : offset = LengthController.of(o.offset, format),
      width = LengthController.of(o.width, format),
      height = LengthController.of(o.height, format),
      sill = LengthController.of(o.sillHeight, format);

  final LengthController offset;
  final LengthController width;
  final LengthController height;
  final LengthController sill;

  void dispose() {
    for (final field in [offset, width, height, sill]) {
      field.dispose();
    }
  }
}

String openingName(AppLocalizations l10n, OpeningKind kind) => switch (kind) {
  OpeningKind.door => l10n.door,
  OpeningKind.window => l10n.window,
  OpeningKind.passage => l10n.passage,
};
