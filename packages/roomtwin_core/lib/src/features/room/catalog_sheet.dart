import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../furniture/catalog.dart';
import '../../furniture/category_look.dart';
import '../../furniture/item_thumbnail.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/item.dart';
import '../../theme/tokens.dart';
import '../../units/display_measure.dart';
import '../../widgets/action_button.dart';
import '../../widgets/measure_text.dart';

/// What the user chose. A null entry means their own size.
typedef CatalogChoice = ({CatalogEntry? entry});

/// Lets the user pick something to add. Null when they changed their mind.
Future<CatalogChoice?> showCatalogSheet(BuildContext context) =>
    showModalBottomSheet<CatalogChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.92,
        child: _CatalogSheet(),
      ),
    );

class _CatalogSheet extends StatefulWidget {
  const _CatalogSheet();

  @override
  State<_CatalogSheet> createState() => _CatalogSheetState();
}

class _CatalogSheetState extends State<_CatalogSheet> {
  var _category = CatalogCategory.work;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final tokens = RoomTwinTokens.of(context);
    final entries = catalog.where((e) => e.category == _category).toList();
    // One column when the text is large, so names are not squeezed.
    final columns = MediaQuery.textScalerOf(context).scale(16) > 22 ? 1 : 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xl, Gap.xl, Gap.m),
          child: Text(l10n.addItem, style: text.titleLarge),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          child: Row(
            spacing: Gap.s,
            children: [
              for (final category in CatalogCategory.values)
                Semantics(
                  selected: category == _category,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _category = category),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: category == _category
                          ? tokens.action
                          : category.tint(tokens),
                      foregroundColor: category == _category
                          ? tokens.onAction
                          : tokens.ink,
                    ),
                    child: Row(
                      children: [
                        Icon(category.icon, size: 21),
                        const SizedBox(width: Gap.s),
                        Text(categoryName(l10n, category)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width =
                  (constraints.maxWidth - 2 * Gap.xl - (columns - 1) * Gap.m) /
                  columns;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  Gap.xl,
                  Gap.l,
                  Gap.xl,
                  Gap.xxl,
                ),
                child: Wrap(
                  spacing: Gap.m,
                  runSpacing: Gap.m,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: _Tile(
                        title: l10n.customItem,
                        body: l10n.customItemHint,
                        onTap: () => Navigator.pop(context, (entry: null)),
                      ),
                    ),
                    for (final entry in entries)
                      SizedBox(
                        width: width,
                        child: _EntryTile(
                          entry,
                          onTap: () => Navigator.pop(context, (entry: entry)),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile(this.entry, {required this.onTap});

  final CatalogEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Tile(
    picture: ItemThumbnail(entry.toItem()),
    pictureColor: entry.category.tint(RoomTwinTokens.of(context)),
    title: catalogName(AppLocalizations.of(context), entry.id),
    body: sizeText(MeasureFormat.watch(context, ref), entry.size),
    onTap: onTap,
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.body,
    required this.onTap,
    this.picture,
    this.pictureColor,
  });

  final String title;
  final String body;
  final VoidCallback onTap;
  final Widget? picture;
  final Color? pictureColor;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    final text = Theme.of(context).textTheme;
    final picture = this.picture;
    return Material(
      color: tokens.sheet,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (picture != null)
              Container(
                height: 108,
                color: pictureColor,
                padding: const EdgeInsets.all(Gap.m),
                child: picture,
              ),
            Padding(
              padding: const EdgeInsets.all(Gap.m),
              child: Row(
                children: [
                  if (picture == null) ...[
                    const SignPatch(Icons.edit_outlined),
                    const SizedBox(width: Gap.m),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.labelLarge),
                        Text(body, style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "140 × 70 × 74 cm"
String sizeText(MeasureFormat format, ItemSize size) {
  String number(double metres) => displayLength(
    metres,
    0.001,
    unit: format.unit,
    locale: format.l10n.localeName,
  ).value;
  return format.l10n.sizeOf(
    number(size.width),
    number(size.depth),
    format.length(size.height, 0.001).value,
  );
}
