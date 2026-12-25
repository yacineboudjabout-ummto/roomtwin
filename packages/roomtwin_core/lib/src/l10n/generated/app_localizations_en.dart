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
      'Open the sample room to see how measurements and their margins look.';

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
}
