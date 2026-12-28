import 'dart:ui' show Rect;

import 'package:roomtwin_core/roomtwin_core.dart';

/// Keeps what would go to the phone.
class FakeOutlet implements FileOutlet {
  final saved = <RoomFile>[];
  final shared = <RoomFile>[];

  /// The user closes the window of the phone without choosing a place.
  bool isCancelled = false;
  bool isBroken = false;

  @override
  Future<bool> save(RoomFile file) async {
    if (isBroken) throw Exception('disk full');
    if (!isCancelled) saved.add(file);
    return !isCancelled;
  }

  @override
  Future<void> share(RoomFile file, {required Rect from}) async {
    if (isBroken) throw Exception('nothing to share with');
    shared.add(file);
  }
}
