import 'package:flutter/foundation.dart';

/// Outer size in metres.
@immutable
class ItemSize {
  const ItemSize({
    required this.width,
    required this.depth,
    required this.height,
  });

  final double width;
  final double depth;
  final double height;

  @override
  bool operator ==(Object other) =>
      other is ItemSize &&
      other.width == width &&
      other.depth == depth &&
      other.height == height;

  @override
  int get hashCode => Object.hash(width, depth, height);

  @override
  String toString() => '$width x $depth x $height';
}

/// A piece of furniture. [x], [y] and [z] are the middle of its footprint, at
/// the height it stands on.
@immutable
class Item {
  const Item({
    required this.size,
    this.catalogId,
    this.customName,
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.rotation = 0,
    this.locked = false,
  });

  /// Null for something the user described.
  final String? catalogId;

  /// The user's own name for it.
  final String? customName;
  final ItemSize size;
  final double x;
  final double y;
  final double z;

  /// Radians, counter-clockwise seen from above.
  final double rotation;

  /// The user does not want it moved.
  final bool locked;

  Item copyWith({
    String? customName,
    ItemSize? size,
    double? x,
    double? y,
    double? z,
    double? rotation,
    bool? locked,
  }) => Item(
    catalogId: catalogId,
    customName: customName ?? this.customName,
    size: size ?? this.size,
    x: x ?? this.x,
    y: y ?? this.y,
    z: z ?? this.z,
    rotation: rotation ?? this.rotation,
    locked: locked ?? this.locked,
  );

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.catalogId == catalogId &&
      other.customName == customName &&
      other.size == size &&
      other.x == x &&
      other.y == y &&
      other.z == z &&
      other.rotation == rotation &&
      other.locked == locked;

  @override
  int get hashCode =>
      Object.hash(catalogId, customName, size, x, y, z, rotation, locked);
}
