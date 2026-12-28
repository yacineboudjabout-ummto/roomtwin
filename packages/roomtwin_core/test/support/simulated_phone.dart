import 'dart:math' as math;

import 'package:roomtwin_core/src/engine/scan_engine.dart';
import 'package:roomtwin_core/src/scanning/room_scanner.dart';
import 'package:vector_math/vector_math_64.dart';

/// A phone in an imaginary room. Its floor is at y = -1.4, because a phone
/// calls the place where it starts zero.
class SimulatedPhone {
  static const floor = -1.4;

  /// 4.2 m by 3.1 m.
  static const bedroom = [(-1.0, -2.0), (3.2, -2.0), (3.2, 1.1), (-1.0, 1.1)];

  double seconds = 0;
  ScanTracking tracking = ScanTracking.good;
  bool seesFloor = true;

  /// Height of a ceiling that the phone found by itself.
  double? ceiling;
  bool isHot = false;
  final anchors = <int, ScanAnchor>{};

  /// One camera image from [eye], with [target] in the middle.
  ScanFrame look(Vector3 eye, Vector3 target) {
    seconds += 1 / 30;
    final back = (eye - target).normalized();
    final right = Vector3(0, 1, 0).cross(back).normalized();
    final up = back.cross(right);
    final turn = Quaternion.fromRotation(Matrix3.columns(right, up, back));
    return ScanFrame(
      report: ScanReport(
        seconds: seconds,
        tracking: tracking,
        camera: ScanCamera(
          position: ScanPoint(x: eye.x, y: eye.y, z: eye.z),
          qx: turn.x,
          qy: turn.y,
          qz: turn.z,
          qw: turn.w,
          centreX: 0,
          centreY: 0,
        ),
        planes: [
          if (seesFloor)
            const ScanPlane(id: 1, facesUp: true, height: floor, area: 4),
          if (ceiling case final height?)
            ScanPlane(id: 2, facesUp: false, height: floor + height, area: 3),
        ],
        anchors: [...anchors.values],
        uprights: const [],
      ),
      // The lens of a POCO X4 GT: a picture of three to four.
      focalX: 1.98,
      focalY: 1.485,
      isHot: isHot,
    );
  }

  /// Half a second of aiming at a floor corner from 1.2 m away.
  List<ScanFrame> atCorner((double, double) corner) {
    final (x, z) = corner;
    final inwards = Vector3(1.1 - x, 0, -0.45 - z).normalized() * 1.2;
    return hold(Vector3(x, 0, z) + inwards, Vector3(x, floor, z));
  }

  /// Half a second of aiming at the ceiling above a corner.
  List<ScanFrame> aboveCorner((double, double) corner, double height) {
    final (x, z) = corner;
    return hold(
      Vector3((x + 1.1) / 2, 0, (z - 0.45) / 2),
      Vector3(x, floor + height, z),
    );
  }

  List<ScanFrame> hold(Vector3 eye, Vector3 target) => [
    for (var i = 0; i < 15; i++) look(eye, target),
  ];

  /// Turns while walking, so nothing can be marked.
  List<ScanFrame> wander() => [
    for (var i = 0; i < 15; i++)
      look(
        Vector3(1, 0, 0),
        Vector3(1 + math.cos(i * 0.3), floor, math.sin(i * 0.3)),
      ),
  ];
}

/// The bedroom as the depth engine reports it.
FoundRoom foundBedroom({Set<int> guessed = const {}, double? ceiling = 2.5}) =>
    FoundRoom(
      walls: [
        for (final (index, (x, z)) in SimulatedPhone.bedroom.indexed)
          FoundWall(
            from: ScanPoint(x: x, y: SimulatedPhone.floor, z: z),
            guessed: guessed.contains(index),
          ),
      ],
      ceiling: ceiling,
      cornerUncertainty: 0.03,
      scaleUncertainty: 0.03,
    );
