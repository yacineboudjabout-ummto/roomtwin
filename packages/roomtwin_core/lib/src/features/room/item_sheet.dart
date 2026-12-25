import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../furniture/catalog.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/item.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/length_field.dart';
import '../../widgets/measure_text.dart';

/// Asks for the size of the user's own item.
Future<void> showNewItemSheet(
  BuildContext context, {
  required TrySave<Item> onSave,
}) => showFormSheet(context, _ItemSheet(onSave: onSave));

/// Changes the size of [item]. Monitors are asked for their diagonal.
Future<void> showItemSizeSheet(
  BuildContext context, {
  required Item item,
  required TrySave<Item> onSave,
}) {
  final screen = entryOf(item.catalogId)?.screen;
  return showFormSheet(
    context,
    screen == null
        ? _ItemSheet(item: item, onSave: onSave)
        : _ScreenSheet(item: item, shape: screen, onSave: onSave),
  );
}

class _ItemSheet extends ConsumerStatefulWidget {
  const _ItemSheet({required this.onSave, this.item});

  /// Null for a new one.
  final Item? item;
  final TrySave<Item> onSave;

  @override
  ConsumerState<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends ConsumerState<_ItemSheet> with SheetSaving {
  late final _name = TextEditingController(text: widget.item?.customName);
  late final LengthController _width;
  late final LengthController _depth;
  late final LengthController _height;
  late final LengthController _raised;
  bool _ready = false;

  bool get _hangs => (entryOf(widget.item?.catalogId)?.raisedBy ?? 0) > 0;

  /// Catalog items keep their translated name.
  bool get _hasOwnName => widget.item?.catalogId == null;

  @override
  void dispose() {
    _name.dispose();
    if (_ready) {
      for (final field in [_width, _depth, _height, _raised]) {
        field.dispose();
      }
    }
    super.dispose();
  }

  Item? _read(LengthUnit unit) {
    final width = _width.read(unit);
    final depth = _depth.read(unit);
    final height = _height.read(unit);
    final raised = _hangs ? _raised.read(unit) : 0.0;
    if (width == null || depth == null || height == null || raised == null) {
      return null;
    }
    if (width == 0 || depth == 0 || height == 0) return null;
    final name = _name.text.trim();
    final item = widget.item;
    final size = ItemSize(width: width, depth: depth, height: height);
    return item == null
        ? Item(customName: name.isEmpty ? null : name, size: size)
        : item.copyWith(
            size: size,
            customName: name.isEmpty ? null : name,
            y: _hangs ? raised : null,
          );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = MeasureFormat.watch(context, ref);
    final item = widget.item;
    if (!_ready) {
      LengthController start(double? metres) => metres == null
          ? LengthController()
          : LengthController.of(metres, format);
      _width = start(item?.size.width);
      _depth = start(item?.size.depth);
      _height = start(item?.size.height);
      _raised = start(item?.y);
      _ready = true;
    }

    Widget field(
      LengthController controller,
      String label, {
      bool allowZero = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: Gap.l),
      child: LengthField(
        controller: controller,
        label: label,
        allowZero: allowZero,
        showError: tried,
        onChanged: () => setState(() => problem = null),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle(item == null ? l10n.customItem : itemName(l10n, item)),
        if (_hasOwnName)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.l),
            child: TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.roomName),
            ),
          ),
        field(_width, l10n.itemWidth),
        field(_depth, l10n.itemDepth),
        field(_height, l10n.itemHeight),
        if (_hangs) field(_raised, l10n.itemRaised, allowZero: true),
        saveButton(() {
          final read = _read(format.unit);
          unawaited(save(read == null ? null : () => widget.onSave(read)));
        }, label: item == null ? l10n.add : null),
      ],
    );
  }
}

class _ScreenSheet extends ConsumerStatefulWidget {
  const _ScreenSheet({
    required this.item,
    required this.shape,
    required this.onSave,
  });

  final Item item;
  final ScreenShape shape;
  final TrySave<Item> onSave;

  @override
  ConsumerState<_ScreenSheet> createState() => _ScreenSheetState();
}

class _ScreenSheetState extends ConsumerState<_ScreenSheet> with SheetSaving {
  late final _diagonal = TextEditingController(
    text: widget.shape
        .diagonalOf(widget.item.size)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), ''),
  );

  @override
  void dispose() {
    _diagonal.dispose();
    super.dispose();
  }

  /// Screens are sold in inches everywhere, whatever unit the room uses.
  double? get _inches {
    final value = double.tryParse(_diagonal.text.trim().replaceAll(',', '.'));
    return value != null && value > 0 && value.isFinite ? value : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inches = _inches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetTitle(itemName(l10n, widget.item)),
        TextField(
          controller: _diagonal,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [LengthLimitingTextInputFormatter(6)],
          onChanged: (_) => setState(() => problem = null),
          decoration: InputDecoration(
            labelText: l10n.screenDiagonal,
            suffixText: l10n.unitIn,
            errorText: tried && inches == null ? l10n.typeDiagonal : null,
            errorMaxLines: 4,
          ),
        ),
        saveButton(
          () => unawaited(
            save(
              inches == null
                  ? null
                  : () => widget.onSave(
                      widget.item.copyWith(
                        size: widget.shape.sizeFor(inches, widget.item.size),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
