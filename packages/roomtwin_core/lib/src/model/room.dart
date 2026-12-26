import 'package:flutter/foundation.dart';

/// Where a number came from. Stored by name, so never rename a value.
enum MeasurementSource { scanned, tapped, calibrated, typed }

/// How a room was captured. Stored by name, so never rename a value.
enum ScanTier { lidar, depth, cornerTapping, drawn }

/// Stored by name, so never rename a value.
enum OpeningKind { door, window, passage }

/// Side of the hinge, seen from inside the room.
enum HingeSide { left, right }

enum DoorSwing { inward, outward }

/// A length in metres with the margin it may be wrong by.
@immutable
class Measurement {
  Measurement(this.value, {required this.uncertainty, required this.source}) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'must be finite');
    }
    _checkUncertainty(uncertainty);
  }

  final double value;
  final double uncertainty;
  final MeasurementSource source;

  @override
  bool operator ==(Object other) =>
      other is Measurement &&
      other.value == value &&
      other.uncertainty == uncertainty &&
      other.source == source;

  @override
  int get hashCode => Object.hash(value, uncertainty, source);
}

/// A point on the floor in metres. Y is up, so the floor is x and z.
@immutable
class Corner {
  const Corner(this.x, this.z);

  final double x;
  final double z;

  @override
  bool operator ==(Object other) =>
      other is Corner && other.x == x && other.z == z;

  @override
  int get hashCode => Object.hash(x, z);

  @override
  String toString() => '($x, $z)';
}

/// A door, window or passage. Lengths are metres.
@immutable
class Opening {
  Opening({
    required this.kind,
    required this.wallIndex,
    required this.offset,
    required this.width,
    required this.height,
    required this.sillHeight,
    this.hinge,
    this.swing,
  }) {
    final isDoor = kind == OpeningKind.door;
    if (isDoor != (hinge != null) || isDoor != (swing != null)) {
      throw ArgumentError(
        'A door needs a hinge and swing; nothing else has one',
      );
    }
    if (!(width > 0 && height > 0 && offset >= 0 && sillHeight >= 0)) {
      throw ArgumentError('An opening needs a real size and position');
    }
  }

  final OpeningKind kind;

  /// Wall `i` runs from corner `i` to the next corner.
  final int wallIndex;

  /// Distance from the wall's first corner to the near edge.
  final double offset;
  final double width;
  final double height;
  final double sillHeight;
  final HingeSide? hinge;
  final DoorSwing? swing;

  Opening copyWith({int? wallIndex, double? offset}) => Opening(
    kind: kind,
    wallIndex: wallIndex ?? this.wallIndex,
    offset: offset ?? this.offset,
    width: width,
    height: height,
    sillHeight: sillHeight,
    hinge: hinge,
    swing: swing,
  );

  @override
  bool operator ==(Object other) =>
      other is Opening &&
      other.kind == kind &&
      other.wallIndex == wallIndex &&
      other.offset == offset &&
      other.width == width &&
      other.height == height &&
      other.sillHeight == sillHeight &&
      other.hinge == hinge &&
      other.swing == swing;

  @override
  int get hashCode => Object.hash(
    kind,
    wallIndex,
    offset,
    width,
    height,
    sillHeight,
    hinge,
    swing,
  );
}

/// Where on earth a room is, in degrees.
typedef RoomPlace = ({double latitude, double longitude, String? cityId});

/// A measured room. Corners run counter-clockwise in the (x, z) plane.
@immutable
class Room {
  Room({
    required List<Corner> corners,
    required this.cornerUncertainty,
    required this.scaleUncertainty,
    required this.ceilingHeight,
    required List<Opening> openings,
    required this.scanTier,
    Set<int> typedWalls = const {},
    Set<int> guessedWalls = const {},
    this.heading,
    this.latitude,
    this.longitude,
    this.cityId,
  }) : typedWalls = Set.unmodifiable(typedWalls),
       guessedWalls = Set.unmodifiable(guessedWalls),
       corners = List.unmodifiable(corners),
       openings = List.unmodifiable(openings) {
    if (corners.length < 3) {
      throw ArgumentError.value(corners.length, 'corners', 'needs at least 3');
    }
    _checkUncertainty(cornerUncertainty);
    _checkUncertainty(scaleUncertainty);
    for (final wall in {...typedWalls, ...guessedWalls}) {
      RangeError.checkValidIndex(wall, corners, 'wall');
    }
    for (final opening in openings) {
      RangeError.checkValidIndex(opening.wallIndex, corners, 'wallIndex');
    }
  }

  final List<Corner> corners;

  /// Error of each corner in metres. Calibration does not reduce it.
  final double cornerUncertainty;

  /// Relative error of the whole room. Calibration reduces it.
  final double scaleUncertainty;
  final Measurement ceilingHeight;
  final List<Opening> openings;
  final ScanTier scanTier;

  /// Walls whose length was read from a tape measure. They are exact, even in
  /// a scanned room.
  final Set<int> typedWalls;

  /// Walls the camera could not see well enough. Where they stand is a guess.
  final Set<int> guessedWalls;

  /// Compass direction of the negative z axis, in radians clockwise from
  /// north. Null until the user sets it.
  final double? heading;
  final double? latitude;
  final double? longitude;

  /// Set when the place was picked from the list. Gives the time zone.
  final String? cityId;

  Room copyWith({
    List<Corner>? corners,
    List<Opening>? openings,
    Measurement? ceilingHeight,
    Set<int>? typedWalls,
    Set<int>? guessedWalls,
    double? heading,
    RoomPlace? place,
  }) => Room(
    corners: corners ?? this.corners,
    cornerUncertainty: cornerUncertainty,
    scaleUncertainty: scaleUncertainty,
    ceilingHeight: ceilingHeight ?? this.ceilingHeight,
    openings: openings ?? this.openings,
    scanTier: scanTier,
    typedWalls: typedWalls ?? this.typedWalls,
    guessedWalls: guessedWalls ?? this.guessedWalls,
    heading: heading ?? this.heading,
    latitude: place == null ? latitude : place.latitude,
    longitude: place == null ? longitude : place.longitude,
    cityId: place == null ? cityId : place.cityId,
  );

  @override
  bool operator ==(Object other) =>
      other is Room &&
      listEquals(other.corners, corners) &&
      other.cornerUncertainty == cornerUncertainty &&
      other.scaleUncertainty == scaleUncertainty &&
      other.ceilingHeight == ceilingHeight &&
      listEquals(other.openings, openings) &&
      other.scanTier == scanTier &&
      setEquals(other.typedWalls, typedWalls) &&
      setEquals(other.guessedWalls, guessedWalls) &&
      other.heading == heading &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.cityId == cityId;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(corners),
    cornerUncertainty,
    scaleUncertainty,
    ceilingHeight,
    Object.hashAll(openings),
    scanTier,
    Object.hashAllUnordered(typedWalls),
    Object.hashAllUnordered(guessedWalls),
    heading,
    latitude,
    longitude,
    cityId,
  );
}

void _checkUncertainty(double value) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError.value(value, 'uncertainty', 'must be 0 or more');
  }
}
