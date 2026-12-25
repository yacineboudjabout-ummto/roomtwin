import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../engine/furniture_engine.dart';
import '../l10n/generated/app_localizations.dart';
import '../model/item.dart';

enum CatalogCategory { work, seating, tables, screens, bedroom, storage, decor }

/// Something the user can add. Sizes are common ones to start from, not any
/// real product. Design assumption.
@immutable
class CatalogEntry {
  CatalogEntry(
    this.id,
    this.kind,
    this.category, {
    required double width,
    required double depth,
    required double height,
    this.raisedBy = 0,
  }) : size = ItemSize(width: width, depth: depth, height: height),
       screen = null;

  /// A monitor, described the way shops do: [diagonal] in inches.
  CatalogEntry.screen(
    this.id,
    this.kind, {
    required double diagonal,
    required double across,
    required double up,
  }) : category = CatalogCategory.screens,
       raisedBy = 0,
       screen = ScreenShape(across, up),
       size = ScreenShape(
         across,
         up,
       ).sizeFor(diagonal, const ItemSize(width: 0, depth: 0.2, height: 0));

  /// Stored with each item. Never change one.
  final String id;
  final EngineItemKind kind;
  final CatalogCategory category;
  final ItemSize size;

  /// Height above the floor for things that hang on a wall.
  final double raisedBy;

  /// Set for monitors, whose size follows from their diagonal.
  final ScreenShape? screen;

  Item toItem() => Item(catalogId: id, size: size, y: raisedBy);
}

/// The proportions of a screen, such as 16 to 9.
@immutable
class ScreenShape {
  const ScreenShape(this.across, this.up);

  final double across;
  final double up;

  static const _metresPerInch = 0.0254;

  /// Free height under the panel. The engine draws the stand to match.
  static const _stand = 0.12;

  /// The size of the monitor with its stand. Keeps the depth of [before].
  ItemSize sizeFor(double diagonal, ItemSize before) {
    final (width, height) = monitorPanel(
      diagonal: diagonal * _metresPerInch,
      across: across,
      up: up,
    );
    return ItemSize(width: width, depth: before.depth, height: height + _stand);
  }

  /// Inches, worked back from the width.
  double diagonalOf(ItemSize size) =>
      size.width *
      math.sqrt(across * across + up * up) /
      across /
      _metresPerInch;
}

final List<CatalogEntry> catalog = List.unmodifiable([
  CatalogEntry(
    'desk',
    EngineItemKind.desk,
    CatalogCategory.work,
    width: 1.4,
    depth: 0.7,
    height: 0.74,
  ),
  CatalogEntry(
    'desk-small',
    EngineItemKind.desk,
    CatalogCategory.work,
    width: 1.0,
    depth: 0.5,
    height: 0.74,
  ),
  CatalogEntry(
    'desk-standing',
    EngineItemKind.standingDesk,
    CatalogCategory.work,
    width: 1.6,
    depth: 0.8,
    height: 0.74,
  ),
  CatalogEntry(
    'desk-corner-left',
    EngineItemKind.cornerDesk,
    CatalogCategory.work,
    width: 1.6,
    depth: 1.4,
    height: 0.74,
  ),
  CatalogEntry(
    'desk-corner-right',
    EngineItemKind.cornerDeskRight,
    CatalogCategory.work,
    width: 1.6,
    depth: 1.4,
    height: 0.74,
  ),
  CatalogEntry(
    'chair-office',
    EngineItemKind.officeChair,
    CatalogCategory.seating,
    width: 0.65,
    depth: 0.65,
    height: 1.1,
  ),
  CatalogEntry(
    'chair-dining',
    EngineItemKind.diningChair,
    CatalogCategory.seating,
    width: 0.45,
    depth: 0.52,
    height: 0.85,
  ),
  CatalogEntry(
    'stool',
    EngineItemKind.stool,
    CatalogCategory.seating,
    width: 0.38,
    depth: 0.38,
    height: 0.46,
  ),
  CatalogEntry(
    'armchair',
    EngineItemKind.armchair,
    CatalogCategory.seating,
    width: 0.85,
    depth: 0.85,
    height: 0.8,
  ),
  CatalogEntry(
    'sofa-2',
    EngineItemKind.sofa,
    CatalogCategory.seating,
    width: 1.6,
    depth: 0.9,
    height: 0.82,
  ),
  CatalogEntry(
    'sofa-3',
    EngineItemKind.sofa,
    CatalogCategory.seating,
    width: 2.2,
    depth: 0.95,
    height: 0.82,
  ),
  CatalogEntry(
    'table-dining',
    EngineItemKind.table,
    CatalogCategory.tables,
    width: 1.6,
    depth: 0.9,
    height: 0.75,
  ),
  CatalogEntry(
    'table-round',
    EngineItemKind.roundTable,
    CatalogCategory.tables,
    width: 1.1,
    depth: 1.1,
    height: 0.75,
  ),
  CatalogEntry(
    'table-coffee',
    EngineItemKind.coffeeTable,
    CatalogCategory.tables,
    width: 1.1,
    depth: 0.6,
    height: 0.42,
  ),
  CatalogEntry.screen(
    'monitor-24',
    EngineItemKind.monitor,
    diagonal: 24,
    across: 16,
    up: 9,
  ),
  CatalogEntry.screen(
    'monitor-27',
    EngineItemKind.monitor,
    diagonal: 27,
    across: 16,
    up: 9,
  ),
  CatalogEntry.screen(
    'monitor-32',
    EngineItemKind.monitor,
    diagonal: 32,
    across: 16,
    up: 9,
  ),
  CatalogEntry.screen(
    'monitor-34-wide',
    EngineItemKind.monitor,
    diagonal: 34,
    across: 21,
    up: 9,
  ),
  CatalogEntry.screen(
    'monitor-49-wide',
    EngineItemKind.monitor,
    diagonal: 49,
    across: 32,
    up: 9,
  ),
  CatalogEntry.screen(
    'monitor-27-arm',
    EngineItemKind.monitorArm,
    diagonal: 27,
    across: 16,
    up: 9,
  ),
  CatalogEntry(
    'pc-tower',
    EngineItemKind.pcTower,
    CatalogCategory.screens,
    width: 0.22,
    depth: 0.45,
    height: 0.47,
  ),
  CatalogEntry(
    'laptop',
    EngineItemKind.laptop,
    CatalogCategory.screens,
    width: 0.36,
    depth: 0.25,
    height: 0.24,
  ),
  CatalogEntry(
    'speaker',
    EngineItemKind.speaker,
    CatalogCategory.screens,
    width: 0.17,
    depth: 0.21,
    height: 0.29,
  ),
  CatalogEntry(
    'bed-single',
    EngineItemKind.bed,
    CatalogCategory.bedroom,
    width: 0.95,
    depth: 2.05,
    height: 0.95,
  ),
  CatalogEntry(
    'bed-double',
    EngineItemKind.bed,
    CatalogCategory.bedroom,
    width: 1.65,
    depth: 2.05,
    height: 1.0,
  ),
  CatalogEntry(
    'wardrobe',
    EngineItemKind.wardrobe,
    CatalogCategory.storage,
    width: 1.5,
    depth: 0.6,
    height: 2.0,
  ),
  CatalogEntry(
    'bookcase',
    EngineItemKind.bookcase,
    CatalogCategory.storage,
    width: 0.8,
    depth: 0.3,
    height: 2.0,
  ),
  CatalogEntry(
    'shelf-wall',
    EngineItemKind.wallShelf,
    CatalogCategory.storage,
    width: 0.8,
    depth: 0.22,
    height: 0.03,
    raisedBy: 1.5,
  ),
  CatalogEntry(
    'drawers',
    EngineItemKind.drawers,
    CatalogCategory.storage,
    width: 0.42,
    depth: 0.5,
    height: 0.58,
  ),
  CatalogEntry(
    'tv-stand',
    EngineItemKind.tvStand,
    CatalogCategory.storage,
    width: 1.6,
    depth: 0.4,
    height: 0.45,
  ),
  CatalogEntry(
    'rug',
    EngineItemKind.rug,
    CatalogCategory.decor,
    width: 2.0,
    depth: 1.4,
    height: 0.01,
  ),
  CatalogEntry(
    'plant-floor',
    EngineItemKind.floorPlant,
    CatalogCategory.decor,
    width: 0.5,
    depth: 0.5,
    height: 1.3,
  ),
  CatalogEntry(
    'plant-small',
    EngineItemKind.smallPlant,
    CatalogCategory.decor,
    width: 0.18,
    depth: 0.18,
    height: 0.3,
  ),
  CatalogEntry(
    'lamp-floor',
    EngineItemKind.floorLamp,
    CatalogCategory.decor,
    width: 0.38,
    depth: 0.38,
    height: 1.6,
  ),
  CatalogEntry(
    'lamp-desk',
    EngineItemKind.deskLamp,
    CatalogCategory.decor,
    width: 0.22,
    depth: 0.22,
    height: 0.45,
  ),
  CatalogEntry(
    'led-strip',
    EngineItemKind.ledStrip,
    CatalogCategory.decor,
    width: 1.0,
    depth: 0.01,
    height: 0.01,
  ),
]);

final _byId = {for (final entry in catalog) entry.id: entry};

/// Null for the user's own items, and for ids from a newer version.
CatalogEntry? entryOf(String? catalogId) => _byId[catalogId];

EngineItemKind kindOf(String? catalogId) =>
    entryOf(catalogId)?.kind ?? EngineItemKind.custom;

/// The user's name for an item, or the catalog's.
String itemName(AppLocalizations l10n, Item item) =>
    item.customName ?? catalogName(l10n, item.catalogId);

String catalogName(AppLocalizations l10n, String? catalogId) =>
    switch (catalogId) {
      'desk' => l10n.itemDesk,
      'desk-small' => l10n.itemDeskSmall,
      'desk-standing' => l10n.itemDeskStanding,
      'desk-corner-left' => l10n.itemDeskCornerLeft,
      'desk-corner-right' => l10n.itemDeskCornerRight,
      'chair-office' => l10n.itemChairOffice,
      'chair-dining' => l10n.itemChairDining,
      'stool' => l10n.itemStool,
      'armchair' => l10n.itemArmchair,
      'sofa-2' => l10n.itemSofa2,
      'sofa-3' => l10n.itemSofa3,
      'table-dining' => l10n.itemTableDining,
      'table-round' => l10n.itemTableRound,
      'table-coffee' => l10n.itemTableCoffee,
      'monitor-24' => l10n.itemMonitor24,
      'monitor-27' => l10n.itemMonitor27,
      'monitor-32' => l10n.itemMonitor32,
      'monitor-34-wide' => l10n.itemMonitor34Wide,
      'monitor-49-wide' => l10n.itemMonitor49Wide,
      'monitor-27-arm' => l10n.itemMonitor27Arm,
      'pc-tower' => l10n.itemPcTower,
      'laptop' => l10n.itemLaptop,
      'speaker' => l10n.itemSpeaker,
      'bed-single' => l10n.itemBedSingle,
      'bed-double' => l10n.itemBedDouble,
      'wardrobe' => l10n.itemWardrobe,
      'bookcase' => l10n.itemBookcase,
      'shelf-wall' => l10n.itemShelfWall,
      'drawers' => l10n.itemDrawers,
      'tv-stand' => l10n.itemTvStand,
      'rug' => l10n.itemRug,
      'plant-floor' => l10n.itemPlantFloor,
      'plant-small' => l10n.itemPlantSmall,
      'lamp-floor' => l10n.itemLampFloor,
      'lamp-desk' => l10n.itemLampDesk,
      'led-strip' => l10n.itemLedStrip,
      _ => l10n.itemCustom,
    };

String categoryName(AppLocalizations l10n, CatalogCategory category) =>
    switch (category) {
      CatalogCategory.work => l10n.categoryWork,
      CatalogCategory.seating => l10n.categorySeating,
      CatalogCategory.tables => l10n.categoryTables,
      CatalogCategory.screens => l10n.categoryScreens,
      CatalogCategory.bedroom => l10n.categoryBedroom,
      CatalogCategory.storage => l10n.categoryStorage,
      CatalogCategory.decor => l10n.categoryDecor,
    };
