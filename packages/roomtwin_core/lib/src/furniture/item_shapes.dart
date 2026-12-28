import 'package:material_ui/material_ui.dart';

import '../engine/furniture_engine.dart';
import '../model/item.dart';
import '../theme/tokens.dart';
import 'catalog.dart';
import 'category_look.dart';

/// Shapes from the engine, remembered because they are drawn on every frame.
/// They depend only on the kind and size of an item.
abstract final class ItemShapes {
  static const _limit = 200;
  static final _plans = <_Key, List<EnginePlanShape>>{};
  static final _meshes = <_Key, List<EngineItemMesh>>{};
  static final _drawings = <_Key, List<EngineItemMesh>>{};

  static List<EnginePlanShape> plan(Item item) =>
      _remember(_plans, item, (kind) => itemPlan(kind, item.size));

  static List<EngineItemMesh> meshes(Item item) =>
      _remember(_meshes, item, (kind) => buildItemMeshes(kind, item.size));

  static List<EngineItemMesh> drawing(Item item) =>
      _remember(_drawings, item, (kind) => buildItemDrawing(kind, item.size));

  static T _remember<T>(
    Map<_Key, T> cache,
    Item item,
    T Function(EngineItemKind kind) build,
  ) {
    final key = (kindOf(item.catalogId), item.size);
    final known = cache[key];
    if (known != null) return known;
    // Typing sizes creates many shapes that are never needed again.
    if (cache.length >= _limit) cache.remove(cache.keys.first);
    return cache[key] = build(key.$1);
  }
}

typedef _Key = (EngineItemKind, ItemSize);

/// Fabric has the colour of its [category].
Color roleColor(
  EngineRole role,
  RoomTwinTokens tokens, [
  CatalogCategory? category,
]) => switch (role) {
  EngineRole.frame => tokens.itemFrame,
  EngineRole.surface => tokens.itemSurface,
  EngineRole.soft => category?.color ?? tokens.itemSoft,
  EngineRole.screen => tokens.itemScreen,
  EngineRole.leaf => tokens.itemLeaf,
  EngineRole.glow => tokens.itemGlow,
};
