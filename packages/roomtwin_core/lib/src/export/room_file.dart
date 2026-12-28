import 'dart:convert';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

/// A finished file, not stored anywhere yet.
@immutable
class RoomFile {
  const RoomFile({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;
}

/// Hands files over to the phone. Nothing leaves the app without the user
/// choosing where it goes.
abstract interface class FileOutlet {
  /// Lets the user pick a place. False when they changed their mind.
  Future<bool> save(RoomFile file);

  /// Opens the share sheet of the phone. Large screens show it next to [from].
  Future<void> share(RoomFile file, {required Rect from});
}

/// The name of a room as a file name that every system accepts.
String fileNameFor(String room, String extension) {
  final clean = room
      .replaceAll(RegExp(r'[\x00-\x1F\x7F/\\:*?"<>|]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      // A dot in front hides a file, and one at the end confuses Windows.
      .replaceAll(RegExp(r'^[. ]+|[. ]+$'), '');
  final short = StringBuffer();
  var bytes = 0;
  for (final rune in clean.runes) {
    final letter = String.fromCharCode(rune);
    bytes += utf8.encode(letter).length;
    // Systems allow 255, and add some of their own.
    if (bytes > 120) break;
    short.write(letter);
  }
  final name = '$short'.trim();
  return '${name.isEmpty ? 'RoomTwin' : name}.$extension';
}
