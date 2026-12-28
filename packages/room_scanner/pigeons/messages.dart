import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'room_scanner',
    kotlinOut: 'android/src/main/kotlin/dev/roomtwin/scanner/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.roomtwin.scanner'),
  ),
)
enum ArSupport { ready, needsInstall, unsupported }

enum CameraPermission { granted, denied, blocked }

enum TrackingMessage { good, starting, tooFast, tooDark, tooPlain, lost }

/// Metres in the phone's own world. Y points up.
class PointMessage {
  PointMessage(this.x, this.y, this.z);

  double x;
  double y;
  double z;
}

class PlaneMessage {
  PlaneMessage(this.id, this.facesUp, this.height, this.area);

  int id;
  bool facesUp;
  double height;
  double area;
}

/// An upright flat surface seen from above, from one end to the other.
class UprightMessage {
  UprightMessage(this.fromX, this.fromZ, this.toX, this.toZ);

  double fromX;
  double fromZ;
  double toX;
  double toZ;
}

class CameraMessage {
  CameraMessage(this.textureId, this.hasDepth, this.notes);

  int textureId;

  /// Depth images are sent to the measuring engine.
  bool hasDepth;

  /// Which lenses the phone has and which ones ARCore offers, for recordings.
  String notes;
}

class AnchorMessage {
  AnchorMessage(this.id, this.position);

  int id;
  PointMessage position;
}

/// Everything about one camera image, except the image.
class FrameMessage {
  FrameMessage({
    required this.seconds,
    required this.tracking,
    required this.position,
    required this.qx,
    required this.qy,
    required this.qz,
    required this.qw,
    required this.centreX,
    required this.centreY,
    required this.focalX,
    required this.focalY,
    required this.planes,
    required this.anchors,
    required this.uprights,
    required this.isHot,
  });

  double seconds;
  TrackingMessage tracking;

  /// The camera, turned the way the screen is held.
  PointMessage position;
  double qx;
  double qy;
  double qz;
  double qw;

  /// Where the middle of the view is, one metre in front of the camera.
  double centreX;
  double centreY;

  /// Half of the view is `1 / focal` wide and high at that distance.
  double focalX;
  double focalY;
  List<PlaneMessage> planes;
  List<AnchorMessage> anchors;
  List<UprightMessage> uprights;
  bool isHot;
}

/// Errors have the code `cameraBusy`, `arUnavailable` or `other`.
@HostApi()
abstract class ScannerHostApi {
  @asyncCallback
  ArSupport checkSupport();

  /// Offers to install or update ARCore. Returns `needsInstall` when the user
  /// declines.
  @asyncCallback
  ArSupport install();

  @asyncCallback
  CameraPermission requestCamera();

  void openAppSettings();
  void openPrivacyPolicy();

  /// A folder other apps cannot read, but a computer can. Null without storage.
  String? recordingDirectory();

  /// Starts the camera.
  @asyncCallback
  CameraMessage start();

  /// Sends depth images to this scan of the measuring engine from now on, or
  /// nowhere when null.
  void sendDepthTo(int? scan);

  /// Size of the camera picture on the screen, in physical pixels.
  void resize(int width, int height);
  void addAnchor(AnchorMessage anchor);
  void removeAnchor(int id);

  @asyncCallback
  void stop();

  /// One message per camera image while the camera runs.
  @asyncCallback
  Stream<FrameMessage> frames();
}

/// The compass. Not part of scanning, but it needs the same kind of code.
@HostApi()
abstract class CompassHostApi {
  /// Where the top of the phone points, in degrees clockwise from north. True
  /// north when the place is known, else magnetic. Ends at once without a
  /// compass.
  @asyncCallback
  Stream<double> readings(double? latitude, double? longitude);
}
