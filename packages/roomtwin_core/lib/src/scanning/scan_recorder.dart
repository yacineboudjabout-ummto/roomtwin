import 'dart:io';

import 'package:flutter/foundation.dart';

import '../engine/scan_engine.dart';

/// Keeps what a scan was told, so a faulty scan can be run again on a computer:
/// positions, floors and marks, never pictures. Only test builds use it.
class ScanRecorder {
  ScanRecorder(Directory folder, {required DateTime startedAt})
    : _path = '${folder.path}/scan-${_stamp(startedAt)}';

  final String _path;
  late final File _file = File('$_path.jsonl');

  /// Depth images are kept beside it, by the engine.
  String get depthPath => '$_path.depth';

  /// Writes down which camera was used.
  void describe(String notes) {
    _written = _written.then((_) => _append(notes, '$_path.txt'));
  }

  var _frames = 0;
  bool _isBroken = false;

  /// Completes once everything handed over so far is on disk.
  Future<void> get written => _written;
  Future<void> _written = Future.value();

  /// Call after every camera image. Saves about once a second, so a crash loses
  /// little.
  void keep(RoomScan scan) {
    if (++_frames % 30 == 0) _save(scan);
  }

  /// Saves the rest. The scan may be disposed right after this call.
  Future<void> finish(RoomScan scan) {
    _save(scan);
    return written;
  }

  void _save(RoomScan scan) {
    final lines = scan.takeRecording();
    if (lines.isEmpty || _isBroken) return;
    _written = _written.then((_) => _append(lines, _file.path));
  }

  Future<void> _append(String lines, String path) async {
    if (_isBroken) return;
    try {
      final file = File(path);
      await file.create(recursive: true);
      await file.writeAsString(lines, mode: FileMode.append);
    } on FileSystemException catch (error, stack) {
      // A gap would make the recording useless, so this ends it. The scan goes
      // on without.
      _isBroken = true;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'roomtwin_core',
          context: ErrorDescription('while recording a scan'),
        ),
      );
    }
  }

  /// Such as 20261226-090507.
  static String _stamp(DateTime time) => time
      .toIso8601String()
      .substring(0, 19)
      .replaceAll(RegExp('[-:]'), '')
      .replaceAll('T', '-');
}
