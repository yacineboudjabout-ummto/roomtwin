import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:room_scanner/room_scanner.dart' as ar;
import 'package:roomtwin_core/roomtwin_core.dart';

/// Measures with ARCore. iPhones are not supported yet, so rooms are drawn by
/// hand there.
class ArCoreRoomScanner implements RoomScanner {
  final _host = ar.ScannerHostApi();

  @override
  Future<ScannerSupport> checkSupport() async => Platform.isAndroid
      ? _support(await _host.checkSupport())
      : ScannerSupport.unsupported;

  @override
  Future<ScannerSupport> install() =>
      _guarded(() async => _support(await _host.install()));

  @override
  Future<CameraAccess> requestCamera() async =>
      switch (await _host.requestCamera()) {
        ar.CameraPermission.granted => CameraAccess.granted,
        ar.CameraPermission.denied => CameraAccess.denied,
        ar.CameraPermission.blocked => CameraAccess.blocked,
      };

  @override
  Future<void> openAppSettings() => _host.openAppSettings();

  @override
  Future<void> openPrivacyPolicy() => _host.openPrivacyPolicy();

  @override
  Future<Directory?> recordingDirectory() async {
    final path = await _host.recordingDirectory();
    return path == null ? null : Directory(path);
  }

  @override
  Future<ScanSession> start() =>
      _guarded(() async => _ArCoreSession(_host, await _host.start()));

  static ScannerSupport _support(ar.ArSupport support) => switch (support) {
    ar.ArSupport.ready => ScannerSupport.ready,
    ar.ArSupport.needsInstall => ScannerSupport.needsInstall,
    ar.ArSupport.unsupported => ScannerSupport.unsupported,
  };
}

class _ArCoreSession implements ScanSession {
  _ArCoreSession(this._host, this._camera);

  final ar.ScannerHostApi _host;
  final ar.CameraMessage _camera;

  @override
  bool get hasDepth => _camera.hasDepth;

  @override
  String get notes => _camera.notes;

  @override
  Future<void> sendDepthTo(int? scan) => _host.sendDepthTo(scan);

  @override
  late final Stream<ScanFrame> frames = _host
      .frames()
      .map(_frame)
      .handleError(
        (Object error) => throw _translated(error as PlatformException),
        test: (error) => error is PlatformException,
      );

  @override
  Widget buildPreview() => _CameraPicture(_host, _camera.textureId);

  @override
  Future<void> addAnchor(ScanAnchor anchor) => _host.addAnchor(
    ar.AnchorMessage(
      id: anchor.id,
      position: ar.PointMessage(
        x: anchor.position.x,
        y: anchor.position.y,
        z: anchor.position.z,
      ),
    ),
  );

  @override
  Future<void> removeAnchor(int id) => _host.removeAnchor(id);

  @override
  Future<void> stop() => _host.stop();
}

/// Tells the camera how large its picture is, in real pixels.
class _CameraPicture extends StatefulWidget {
  const _CameraPicture(this.host, this.textureId);

  final ar.ScannerHostApi host;
  final int textureId;

  @override
  State<_CameraPicture> createState() => _CameraPictureState();
}

class _CameraPictureState extends State<_CameraPicture> {
  Size? _sent;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest * ratio;
        if (size != _sent) {
          _sent = size;
          unawaited(
            widget.host.resize(size.width.round(), size.height.round()),
          );
        }
        return Texture(textureId: widget.textureId);
      },
    );
  }
}

Future<T> _guarded<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on PlatformException catch (error, stack) {
    Error.throwWithStackTrace(_translated(error), stack);
  }
}

ScannerException _translated(PlatformException error) =>
    ScannerException(switch (error.code) {
      'cameraBusy' => ScannerProblem.cameraBusy,
      'arUnavailable' => ScannerProblem.arUnavailable,
      _ => ScannerProblem.other,
    }, error.message ?? error.code);

ScanPoint _point(ar.PointMessage p) => ScanPoint(x: p.x, y: p.y, z: p.z);

ScanFrame _frame(ar.FrameMessage message) => ScanFrame(
  report: ScanReport(
    seconds: message.seconds,
    tracking: switch (message.tracking) {
      ar.TrackingMessage.good => ScanTracking.good,
      ar.TrackingMessage.starting => ScanTracking.starting,
      ar.TrackingMessage.tooFast => ScanTracking.tooFast,
      ar.TrackingMessage.tooDark => ScanTracking.tooDark,
      ar.TrackingMessage.tooPlain => ScanTracking.tooPlain,
      ar.TrackingMessage.lost => ScanTracking.lost,
    },
    camera: ScanCamera(
      position: _point(message.position),
      qx: message.qx,
      qy: message.qy,
      qz: message.qz,
      qw: message.qw,
      centreX: message.centreX,
      centreY: message.centreY,
    ),
    planes: [
      for (final plane in message.planes)
        ScanPlane(
          id: plane.id,
          facesUp: plane.facesUp,
          height: plane.height,
          area: plane.area,
        ),
    ],
    anchors: [
      for (final anchor in message.anchors)
        ScanAnchor(id: anchor.id, position: _point(anchor.position)),
    ],
    uprights: [
      for (final u in message.uprights)
        ScanUpright(
          from: FloorPoint(x: u.fromX, z: u.fromZ),
          to: FloorPoint(x: u.toX, z: u.toZ),
        ),
    ],
  ),
  focalX: message.focalX,
  focalY: message.focalY,
  isHot: message.isHot,
);
