import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'catalog.dart';

/// Every kind of furniture has a sign and a colour, the same in the catalog, on
/// the plan and in 3D. Names and shapes say the same, so nobody needs to tell
/// the colours apart.
extension CategoryLook on CatalogCategory {
  IconData get icon => switch (this) {
    CatalogCategory.work => Icons.desk,
    CatalogCategory.seating => Icons.chair,
    CatalogCategory.tables => Icons.table_restaurant,
    CatalogCategory.screens => Icons.desktop_windows,
    CatalogCategory.bedroom => Icons.bed,
    CatalogCategory.storage => Icons.shelves,
    CatalogCategory.decor => Icons.local_florist,
  };

  Color get color => switch (this) {
    CatalogCategory.work => const Color(0xFFF0A04B),
    CatalogCategory.seating => const Color(0xFFF4785E),
    CatalogCategory.tables => const Color(0xFFD9A441),
    CatalogCategory.screens => const Color(0xFF5B8DEF),
    CatalogCategory.bedroom => const Color(0xFFA184F0),
    CatalogCategory.storage => const Color(0xFF2FB3A6),
    CatalogCategory.decor => const Color(0xFF5CB85F),
  };

  /// Calm enough to write on.
  Color tint(RoomTwinTokens tokens) => Color.lerp(tokens.sheet, color, 0.28)!;
}

/// Null for things the user described.
CatalogCategory? categoryOf(String? catalogId) => entryOf(catalogId)?.category;
