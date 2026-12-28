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

/// How a lamp shines.
@immutable
class ItemLight {
  const ItemLight({
    required this.lumens,
    required this.kelvin,
    this.color,
    this.isOn = true,
  });

  final double lumens;

  /// Warm to cold white. Used unless there is a [color].
  final double kelvin;

  /// Coloured light, as 0xFFRRGGBB.
  final int? color;
  final bool isOn;

  /// Pass [color] as a function, so it can be set back to white.
  ItemLight copyWith({
    double? lumens,
    double? kelvin,
    int? Function()? color,
    bool? isOn,
  }) => ItemLight(
    lumens: lumens ?? this.lumens,
    kelvin: kelvin ?? this.kelvin,
    color: color == null ? this.color : color(),
    isOn: isOn ?? this.isOn,
  );

  @override
  bool operator ==(Object other) =>
      other is ItemLight &&
      other.lumens == lumens &&
      other.kelvin == kelvin &&
      other.color == color &&
      other.isOn == isOn;

  @override
  int get hashCode => Object.hash(lumens, kelvin, color, isOn);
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
    this.light,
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

  /// Set once the user has changed the light of a lamp.
  final ItemLight? light;

  /// The same without the name the user gave it.
  Item withoutName() => Item(
    catalogId: catalogId,
    size: size,
    x: x,
    y: y,
    z: z,
    rotation: rotation,
    locked: locked,
    light: light,
  );

  Item copyWith({
    String? customName,
    ItemSize? size,
    double? x,
    double? y,
    double? z,
    double? rotation,
    bool? locked,
    ItemLight? light,
  }) => Item(
    catalogId: catalogId,
    customName: customName ?? this.customName,
    size: size ?? this.size,
    x: x ?? this.x,
    y: y ?? this.y,
    z: z ?? this.z,
    rotation: rotation ?? this.rotation,
    locked: locked ?? this.locked,
    light: light ?? this.light,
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
      other.locked == locked &&
      other.light == light;

  @override
  int get hashCode => Object.hash(
    catalogId,
    customName,
    size,
    x,
    y,
    z,
    rotation,
    locked,
    light,
  );
}
