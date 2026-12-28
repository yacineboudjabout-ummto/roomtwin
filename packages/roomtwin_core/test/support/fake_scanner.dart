import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/scan_engine.dart';
import 'package:roomtwin_core/src/scanning/camera_view.dart';
import 'package:roomtwin_core/src/scanning/room_scanner.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import 'simulated_phone.dart';

/// Stands in for the camera of a phone.
class FakeScanner implements RoomScanner {
  FakeScanner({
    this.support = ScannerSupport.ready,
    this.afterInstall = ScannerSupport.ready,
    this.access = const [CameraAccess.granted],
    this.startProblem,
    this.recordings,
    this.hasDepth = false,
  });

  final ScannerSupport support;
  final ScannerSupport afterInstall;

  /// One answer per request. The last one repeats.
  final List<CameraAccess> access;
  ScannerProblem? startProblem;
  final Directory? recordings;
  final bool hasDepth;

  final phone = SimulatedPhone();
  int installs = 0;
  int requests = 0;
  int openedSettings = 0;
  int openedPolicy = 0;
  FakeSession? session;

  @override
  Future<ScannerSupport> checkSupport() async => support;

  @override
  Future<ScannerSupport> install() async {
    installs++;
    return afterInstall;
  }

  @override
  Future<CameraAccess> requestCamera() async =>
      access[requests++ < access.length ? requests - 1 : access.length - 1];

  @override
  Future<void> openAppSettings() async => openedSettings++;

  @override
  Future<void> openPrivacyPolicy() async => openedPolicy++;

  @override
  Future<Directory?> recordingDirectory() async => recordings;

  @override
  Future<ScanSession> start() async {
    final problem = startProblem;
    if (problem != null) throw ScannerException(problem, 'refused by the test');
    return session = FakeSession(phone, hasDepth: hasDepth);
  }
}

class FakeSession implements ScanSession {
  FakeSession(this.phone, {this.hasDepth = false});

  final SimulatedPhone phone;
  @override
  final bool hasDepth;

  @override
  String get notes => 'a lens';

  /// The scan that would get the depth images.
  int? depthGoesTo;

  final _frames = StreamController<ScanFrame>();
  final _seen = ValueNotifier<ScanFrame?>(null);
  bool stopped = false;

  /// Shows the app what the camera sees.
  Future<void> play(WidgetTester tester, List<ScanFrame> frames) async {
    frames.forEach(_frames.add);
    _seen.value = frames.last;
    await tester.pump();
    await tester.pump();
  }

  void fail(ScannerProblem problem) =>
      _frames.addError(ScannerException(problem, 'broken by the test'));

  @override
  Stream<ScanFrame> get frames => _frames.stream;

  @override
  Widget buildPreview() => ValueListenableBuilder(
    key: const Key('camera'),
    valueListenable: _seen,
    builder: (_, frame, _) => CustomPaint(
      size: Size.infinite,
      painter: frame == null ? null : _RoomPicture(frame),
    ),
  );

  @override
  Future<void> sendDepthTo(int? scan) async => depthGoesTo = scan;

  @override
  Future<void> addAnchor(ScanAnchor anchor) async =>
      phone.anchors[anchor.id] = anchor;

  @override
  Future<void> removeAnchor(int id) async => phone.anchors.remove(id);

  @override
  Future<void> stop() async => stopped = true;
}

/// The edges of the real room, as the camera would see them. Marked walls must
/// lie exactly on top.
class _RoomPicture extends CustomPainter {
  const _RoomPicture(this.frame);

  final ScanFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF9B9488),
    );
    final view = CameraView(frame, size);
    final edge = Paint()
      ..color = const Color(0xFF6E675C)
      ..strokeWidth = 9;
    const corners = SimulatedPhone.bedroom;
    for (final (i, (x, z)) in corners.indexed) {
      final (nextX, nextZ) = corners[(i + 1) % corners.length];
      const low = SimulatedPhone.floor;
      const high = low + 2.5;
      for (final (from, to) in [
        (Vector3(x, low, z), Vector3(nextX, low, nextZ)),
        (Vector3(x, high, z), Vector3(nextX, high, nextZ)),
        (Vector3(x, low, z), Vector3(x, high, z)),
      ]) {
        final line = view.lineToScreen(from, to);
        if (line != null) canvas.drawLine(line.$1, line.$2, edge);
      }
    }
  }

  @override
  bool shouldRepaint(_RoomPicture old) => old.frame != frame;
}
