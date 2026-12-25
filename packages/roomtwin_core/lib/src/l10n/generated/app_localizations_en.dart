// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'RoomTwin';

  @override
  String get roomsTitle => 'Rooms';

  @override
  String get roomsEmptyTitle => 'No rooms yet';

  @override
  String get roomsEmptyBody =>
      'Draw your own room by typing its sizes, or open the sample to look around.';

  @override
  String get openSample => 'Open the sample room';

  @override
  String get sampleRoomName => 'Sample bedroom';

  @override
  String get sampleBadge => 'Sample';

  @override
  String get loadFailed => 'Your rooms could not be loaded.';

  @override
  String get saveFailed => 'That change could not be saved. Try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get settings => 'Settings';

  @override
  String get floorArea => 'Floor area';

  @override
  String get ceilingHeight => 'Ceiling height';

  @override
  String get walls => 'Walls';

  @override
  String wallNumber(int number) {
    return 'Wall $number';
  }

  @override
  String lengthCm(String value) {
    return '$value cm';
  }

  @override
  String marginCm(String value) {
    return '±$value cm';
  }

  @override
  String lengthIn(String value) {
    return '$value in';
  }

  @override
  String marginIn(String value) {
    return '±$value in';
  }

  @override
  String areaM2(String value) {
    return '$value m²';
  }

  @override
  String marginM2(String value) {
    return '±$value m²';
  }

  @override
  String areaFt2(String value) {
    return '$value sq ft';
  }

  @override
  String marginFt2(String value) {
    return '±$value sq ft';
  }

  @override
  String get marginMeaning =>
      'The yellow tag is how far off each number may be.';

  @override
  String get deleteRoom => 'Delete room';

  @override
  String deleteRoomQuestion(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get deleteRoomBody =>
      'This removes the room and its layouts from this phone. It cannot be undone.';

  @override
  String get keepRoom => 'Keep it';

  @override
  String get roomMissing => 'This room no longer exists.';

  @override
  String get backToRooms => 'Back to rooms';

  @override
  String get problemTooFewCorners =>
      'This room has fewer than three corners, so it cannot be measured.';

  @override
  String get problemNotFinite =>
      'One corner has no valid position. Measure this room again.';

  @override
  String get problemNoArea =>
      'These corners are on one line, so there is no floor to measure.';

  @override
  String get problemUncertainty =>
      'The accuracy of this room is not known. Measure it again.';

  @override
  String get language => 'Language';

  @override
  String get units => 'Units';

  @override
  String get appearance => 'Appearance';

  @override
  String get sameAsPhone => 'Same as phone';

  @override
  String get centimetres => 'Centimetres';

  @override
  String get inches => 'Inches';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get startupFailedTitle => 'RoomTwin could not start';

  @override
  String get startupFailedBody =>
      'A part of the app did not load. Install RoomTwin again. If that does not help, report this message:';

  @override
  String get drawRoom => 'Draw a room';

  @override
  String get newRoom => 'New room';

  @override
  String get createRoom => 'Create room';

  @override
  String get defaultRoomName => 'My room';

  @override
  String get roomName => 'Name';

  @override
  String get shape => 'Shape';

  @override
  String get shapeRectangle => 'Rectangle';

  @override
  String get shapeL => 'L-shape';

  @override
  String get roomWidth => 'Width';

  @override
  String get roomDepth => 'Depth';

  @override
  String get cutWidth => 'Missing corner width';

  @override
  String get cutDepth => 'Missing corner depth';

  @override
  String get previewEmpty => 'Your plan appears here as you type.';

  @override
  String get unitCm => 'cm';

  @override
  String get unitIn => 'in';

  @override
  String get typeCm => 'Type a number, such as 420.';

  @override
  String get typeIn => 'Type a length, such as 165 1/2.';

  @override
  String get viewPlan => 'Plan';

  @override
  String get view3d => '3D';

  @override
  String get viewList => 'List';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get more => 'More';

  @override
  String get rename => 'Rename';

  @override
  String get save => 'Save';

  @override
  String get planHint =>
      'Tap a wall to type its length. Drag a corner to move it.';

  @override
  String get planDescription =>
      'Plan of the room. The list has the same measurements as text.';

  @override
  String get sceneDescription =>
      '3D view of the room. Drag to walk around it, pinch to come closer.';

  @override
  String get sceneHint =>
      'Drag to walk around. Use two fingers to move and zoom.';

  @override
  String get sceneFailed => 'The 3D view could not start.';

  @override
  String get typeLength => 'Type length';

  @override
  String wallLength(int number) {
    return 'Length of wall $number';
  }

  @override
  String get addOpening => 'Add opening';

  @override
  String get addCorner => 'Add corner';

  @override
  String get removeCorner => 'Remove corner';

  @override
  String cornerNumber(int number) {
    return 'Corner $number';
  }

  @override
  String get change => 'Change';

  @override
  String get remove => 'Remove';

  @override
  String get openings => 'Doors and windows';

  @override
  String get door => 'Door';

  @override
  String get window => 'Window';

  @override
  String get passage => 'Passage';

  @override
  String get openingWidth => 'Opening width';

  @override
  String get openingHeight => 'Opening height';

  @override
  String get openingSill => 'Height above floor';

  @override
  String get openingOffset => 'From the left end';

  @override
  String get openingOffsetHelp => 'Seen from inside the room, facing the wall.';

  @override
  String get hinge => 'Hinge';

  @override
  String get hingeLeft => 'Left';

  @override
  String get hingeRight => 'Right';

  @override
  String get opens => 'Opens';

  @override
  String get opensInward => 'Into the room';

  @override
  String get opensOutward => 'Outwards';

  @override
  String get problemWallTooShort =>
      'A wall is shorter than 10 cm. Check the number and its unit.';

  @override
  String get problemWallTooLong =>
      'A wall is longer than 50 m. Check the number and its unit.';

  @override
  String get problemWallsCross => 'Those walls would cross each other.';

  @override
  String get problemCeiling =>
      'The ceiling must be between 1.5 m and 10 m. Check the number and its unit.';

  @override
  String get problemOpeningOutsideWall =>
      'A door or window does not fit on its wall.';

  @override
  String get problemOpeningTooTall =>
      'A door or window is higher than the ceiling.';

  @override
  String get problemOpeningsOverlap => 'Two openings are in the same place.';

  @override
  String get problemCornerHoldsOpening =>
      'A door or window is in the way. Move it first.';

  @override
  String get problemNoSuchPart => 'That part of the room no longer exists.';
}
