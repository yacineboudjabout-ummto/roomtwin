import 'dart:io';

import 'package:flutter/widgets.dart';

import '../engine/scan_engine.dart';

/// Whether this phone can measure a room with its camera.
enum ScannerSupport {
  ready,

  /// The phone can, once a free system part is installed or updated.
  needsInstall,
  unsupported,
}

enum CameraAccess {
  granted,
  denied,

  /// Refused for good. Only the phone's settings can change it.
  blocked,
}

enum ScannerProblem {
  /// Another app, or a call, is using the camera.
  cameraBusy,

  /// The AR part of the phone is missing, too old or broken.
  arUnavailable,
  other,
}

/// The camera cannot be used, or stopped working.
@immutable
class ScannerException implements Exception {
  const ScannerException(this.problem, this.detail);

  final ScannerProblem problem;

  /// In English, for logs.
  final String detail;

  @override
  String toString() => 'ScannerException(${problem.name}): $detail';
}

/// What the phone reports about one camera image. Never the image.
@immutable
class ScanFrame {
  const ScanFrame({
    required this.report,
    required this.focalX,
    required this.focalY,
    this.isHot = false,
  });

  /// For the measuring engine.
  final ScanReport report;

  /// Half of the view is `1 / focal` wide and high, one metre in front of the
  /// camera. For drawing on top of the camera picture.
  final double focalX;
  final double focalY;

  /// Width of the camera picture for a height of 1.
  double get shape => focalY / focalX;

  /// The phone is about to slow down to protect itself.
  final bool isHot;
}

/// The camera of the phone, following its own movement. The only door between
/// RoomTwin and ARCore or ARKit. See docs/decisions/0010.
abstract interface class RoomScanner {
  Future<ScannerSupport> checkSupport();

  /// Offers to install what is missing. Returns [ScannerSupport.needsInstall]
  /// when the user declines.
  Future<ScannerSupport> install();

  /// Asks for the camera if needed.
  Future<CameraAccess> requestCamera();
  Future<void> openAppSettings();
  Future<void> openPrivacyPolicy();

  /// Throws a [ScannerException] when the camera cannot start.
  Future<ScanSession> start();

  /// Where test builds may keep recordings of scans. Null if nowhere.
  Future<Directory?> recordingDirectory();
}

abstract interface class ScanSession {
  /// One event per camera image. Ends with a [ScannerException] when the camera
  /// stops working. Silent while the app is in the background.
  Stream<ScanFrame> get frames;

  /// The phone can measure distances, so walls can be found automatically.
  bool get hasDepth;

  /// Hands depth images straight to the scan with this number in the measuring
  /// engine, see `RoomScan.depthId`. Null stops it.
  Future<void> sendDepthTo(int? scan);

  /// Which lenses the phone has, in words. For recordings of test builds.
  String get notes;

  /// The camera picture. The middle of this widget is where the phone aims. It
  /// must have the shape that [ScanFrame.shape] says.
  Widget buildPreview();

  /// Follows a place, and reports it with every frame from now on.
  Future<void> addAnchor(ScanAnchor anchor);
  Future<void> removeAnchor(int id);

  /// Lets go of the camera.
  Future<void> stop();
}
