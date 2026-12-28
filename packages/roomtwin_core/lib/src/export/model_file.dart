import 'dart:typed_data';

import 'package:flutter/painting.dart';

import '../engine/furniture_engine.dart';
import '../engine/generated/api/export.dart' as rust;
import '../engine/room_engine.dart';
import '../model/design.dart';
import '../rendering/linear_color.dart';
import '../theme/tokens.dart';

/// The room in 3D as a GLB file, with one name per item. Always in light
/// colours: they are the ones that look like a room elsewhere. Throws
/// EngineFailure when the room is impossible.
Future<Uint8List> buildModelFile(Design design, List<String> names) {
  const tokens = RoomTwinTokens.light;
  return rust.roomGlb(
    room: toEngineRoom(design.room),
    items: [
      for (final (index, item) in toEngineItems(design.items).indexed)
        rust.EngineNamedItem(item: item, name: names[index]),
    ],
    palette: rust.EnginePalette(
      floor: _material(tokens.sceneFloor),
      walls: _material(tokens.sceneWall),
      base: _material(tokens.ink),
      frame: _material(tokens.itemFrame),
      surface: _material(tokens.itemSurface),
      soft: _material(tokens.itemSoft),
      screen: _material(tokens.itemScreen, roughness: 0.25),
      leaf: _material(tokens.itemLeaf),
      glow: _material(tokens.itemGlow),
    ),
  );
}

rust.EngineMaterial _material(Color color, {double roughness = 0.85}) {
  final (:red, :green, :blue) = color.linear;
  return rust.EngineMaterial(
    red: red,
    green: green,
    blue: blue,
    roughness: roughness,
  );
}
