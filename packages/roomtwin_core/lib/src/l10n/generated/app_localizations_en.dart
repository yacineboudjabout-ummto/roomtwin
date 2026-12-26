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
      'Scan your room with the camera, or draw it by typing its sizes.';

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

  @override
  String get itemDesk => 'Desk';

  @override
  String get itemDeskSmall => 'Small desk';

  @override
  String get itemDeskStanding => 'Standing desk';

  @override
  String get itemDeskCornerLeft => 'L-shaped desk, left';

  @override
  String get itemDeskCornerRight => 'L-shaped desk, right';

  @override
  String get itemChairOffice => 'Office chair';

  @override
  String get itemChairDining => 'Dining chair';

  @override
  String get itemStool => 'Stool';

  @override
  String get itemArmchair => 'Armchair';

  @override
  String get itemSofa2 => 'Two-seat sofa';

  @override
  String get itemSofa3 => 'Three-seat sofa';

  @override
  String get itemTableDining => 'Dining table';

  @override
  String get itemTableRound => 'Round table';

  @override
  String get itemTableCoffee => 'Coffee table';

  @override
  String get itemMonitor24 => '24-inch monitor';

  @override
  String get itemMonitor27 => '27-inch monitor';

  @override
  String get itemMonitor32 => '32-inch monitor';

  @override
  String get itemMonitor34Wide => '34-inch wide monitor';

  @override
  String get itemMonitor49Wide => '49-inch wide monitor';

  @override
  String get itemMonitor27Arm => '27-inch monitor on an arm';

  @override
  String get itemPcTower => 'PC tower';

  @override
  String get itemLaptop => 'Laptop';

  @override
  String get itemSpeaker => 'Speaker';

  @override
  String get itemBedSingle => 'Single bed';

  @override
  String get itemBedDouble => 'Double bed';

  @override
  String get itemWardrobe => 'Wardrobe';

  @override
  String get itemBookcase => 'Bookcase';

  @override
  String get itemShelfWall => 'Wall shelf';

  @override
  String get itemDrawers => 'Drawer unit';

  @override
  String get itemTvStand => 'TV stand';

  @override
  String get itemRug => 'Rug';

  @override
  String get itemPlantFloor => 'Floor plant';

  @override
  String get itemPlantSmall => 'Small plant';

  @override
  String get itemLampFloor => 'Floor lamp';

  @override
  String get itemLampDesk => 'Desk lamp';

  @override
  String get itemLedStrip => 'LED strip';

  @override
  String get itemCustom => 'Item';

  @override
  String get categoryWork => 'Desks';

  @override
  String get categorySeating => 'Seating';

  @override
  String get categoryTables => 'Tables';

  @override
  String get categoryScreens => 'Screens and tech';

  @override
  String get categoryBedroom => 'Beds';

  @override
  String get categoryStorage => 'Storage';

  @override
  String get categoryDecor => 'Decor and light';

  @override
  String get addItem => 'Add furniture';

  @override
  String get customItem => 'Your own size';

  @override
  String get customItemHint => 'Type the width, depth and height of anything.';

  @override
  String get itemWidth => 'Item width';

  @override
  String get itemDepth => 'Item depth';

  @override
  String get itemHeight => 'Item height';

  @override
  String get itemRaised => 'Height above floor';

  @override
  String get screenDiagonal => 'Screen diagonal';

  @override
  String get typeDiagonal => 'Type a number of inches, such as 27.';

  @override
  String get add => 'Add';

  @override
  String get editSize => 'Edit size';

  @override
  String get rotate => 'Rotate';

  @override
  String get lock => 'Lock';

  @override
  String get unlock => 'Unlock';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get furniture => 'Furniture';

  @override
  String spare(String length) {
    return '$length to spare';
  }

  @override
  String get spareNothing => 'nothing to spare';

  @override
  String tooWide(String length) {
    return '$length too wide';
  }

  @override
  String tooDeep(String length) {
    return '$length too deep';
  }

  @override
  String tooTall(String length) {
    return '$length too tall';
  }

  @override
  String fitYes(String detail) {
    return 'Fits with $detail';
  }

  @override
  String fitTight(String detail) {
    return 'Tight: $detail';
  }

  @override
  String fitNo(String detail) {
    return 'Doesn\'t fit: $detail';
  }

  @override
  String get fitTightHelp => 'Measure this space with a tape to be sure.';

  @override
  String overlapsWall(String length) {
    return 'In the wall by $length. Move it.';
  }

  @override
  String overlapsItem(String name, String length) {
    return 'In the same place as $name. Move it $length.';
  }

  @override
  String get blocksDoor => 'A door cannot open or be reached.';

  @override
  String coversWindow(String length) {
    return 'Covers $length of a window.';
  }

  @override
  String sticksOut(String length) {
    return 'Sticks out $length past what it stands on.';
  }

  @override
  String deliveryYes(String length) {
    return 'Goes through the door with $length to spare.';
  }

  @override
  String deliveryTilted(String length) {
    return 'Goes through the door leaning over, $length to spare.';
  }

  @override
  String get deliveryTight => 'May not go through the door. Too close to tell.';

  @override
  String deliveryNo(String length) {
    return 'Too big for the door by $length.';
  }

  @override
  String get deliveryNoDoor =>
      'Add the door to check whether it can be carried in.';

  @override
  String get deliveryEstimate =>
      'Estimate for a box this size. Corridors and stairs are not checked.';

  @override
  String noPlace(String name) {
    return 'No free place for $name. It is in the middle for now.';
  }

  @override
  String get problemItemSize =>
      'That size is not possible. Check the number and its unit.';

  @override
  String get problemScanUnfinished =>
      'The scan is not finished. Mark every corner and the ceiling.';

  @override
  String sizeOf(String width, String depth, String height) {
    return '$width × $depth × $height';
  }

  @override
  String get scanRoom => 'Scan a room';

  @override
  String get scanIntroTitle => 'Measure with your camera';

  @override
  String get scanStep1 =>
      'Stand in the room and move the phone slowly, so it finds the floor.';

  @override
  String get scanStep2 =>
      'Aim at each floor corner and mark it. Go around the room, back to the first one.';

  @override
  String get scanStep3 =>
      'Aim at the ceiling above a corner to measure its height.';

  @override
  String get scanAccuracy =>
      'A scan is less exact than a tape measure. Measuring one wall afterwards corrects the whole room.';

  @override
  String get scanPrivacy =>
      'The camera picture stays on this phone and is never saved.';

  @override
  String get arNotice =>
      'This application runs on Google Play Services for AR (ARCore), which is provided by Google LLC and governed by the Google Privacy Policy.';

  @override
  String get googlePrivacyPolicy => 'Google Privacy Policy';

  @override
  String get startScan => 'Start scanning';

  @override
  String get scanUnsupportedTitle => 'This phone cannot scan rooms';

  @override
  String get scanUnsupportedBody =>
      'It does not support AR. Measure with a tape and draw the room instead.';

  @override
  String get scanNeedsArTitle => 'One part is missing';

  @override
  String get scanNeedsArBody =>
      'Scanning needs Google Play Services for AR. It is free and comes from Google Play.';

  @override
  String get install => 'Install';

  @override
  String get cameraDeniedTitle => 'RoomTwin needs the camera';

  @override
  String get cameraDeniedBody =>
      'It finds the floor and follows how you move. Pictures are never saved.';

  @override
  String get allowCamera => 'Allow the camera';

  @override
  String get cameraBlockedBody =>
      'The camera is turned off for RoomTwin. Turn it on in the phone settings, under Permissions.';

  @override
  String get openPhoneSettings => 'Open phone settings';

  @override
  String get cameraBusyTitle => 'The camera is being used';

  @override
  String get cameraBusyBody =>
      'Close other apps that use it, or end your call. Then try again.';

  @override
  String get scanFailedTitle => 'The scan stopped';

  @override
  String get scanFailedBody =>
      'The camera stopped working, so the marked corners are lost. You can start again.';

  @override
  String get hintMoveSlowly => 'Move the phone slowly from side to side.';

  @override
  String get hintSlowDown => 'Slow down.';

  @override
  String get hintTooDark => 'Too dark. Turn on a light.';

  @override
  String get hintTooPlain =>
      'Point at something with more detail, such as the floor edge.';

  @override
  String get hintLost => 'Lost track. Point back at where you were.';

  @override
  String get hintFindFloor => 'Point at the floor and move slowly.';

  @override
  String get hintPointAtFloor => 'Point down at a corner of the floor.';

  @override
  String get hintStepCloser => 'Step closer to the corner.';

  @override
  String get hintHoldStill => 'Hold still.';

  @override
  String get hintMarkCorner => 'Put the cross on a floor corner, then mark it.';

  @override
  String get hintCloseRoom => 'This is the first corner. Close the room.';

  @override
  String get hintPointAtCeiling => 'Now point at the ceiling, above a corner.';

  @override
  String get hintAimAboveCorner => 'Aim straight above a corner you marked.';

  @override
  String get hintMarkCeiling =>
      'Put the cross where the walls meet the ceiling, then mark it.';

  @override
  String get hintFinished => 'Everything is measured.';

  @override
  String get markCorner => 'Mark corner';

  @override
  String get closeRoom => 'Close room';

  @override
  String get markCeiling => 'Mark ceiling';

  @override
  String get typeHeight => 'Type the height';

  @override
  String get refusedMoving => 'The phone was moving. Hold still and try again.';

  @override
  String get refusedTooFar => 'That is too far to measure well. Step closer.';

  @override
  String get refusedTooClose => 'That corner is already marked.';

  @override
  String get refusedNoFloor =>
      'The floor is not found yet. Point at it and move slowly.';

  @override
  String get refusedNotOnFloor => 'Point down at the floor to mark a corner.';

  @override
  String get refusedNotTracking =>
      'The phone does not know where it is yet. Move it slowly.';

  @override
  String get scanHot =>
      'Your phone is getting hot. Finish soon, or let it cool down.';

  @override
  String get scanMap => 'Map of the marked corners';

  @override
  String get leaveScanTitle => 'Leave the scan?';

  @override
  String get leaveScanBody => 'The corners you marked will be lost.';

  @override
  String get keepScanning => 'Keep scanning';

  @override
  String get leave => 'Leave';

  @override
  String cornersMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count corners',
      one: '1 corner',
      zero: 'No corners yet',
    );
    return '$_temp0';
  }

  @override
  String get measureOneWall => 'Measure one wall';

  @override
  String get measureOneWallHint =>
      'This room was scanned. Measure one wall with a tape to make all of it more exact.';

  @override
  String get wallChange => 'What to correct';

  @override
  String get wholeRoom => 'Whole room';

  @override
  String get onlyThisWall => 'Only this wall';

  @override
  String calibrationFar(int percent, int number) {
    return 'That is $percent% away from the scan. Check the tape, and that this is wall $number. Save again to use it.';
  }

  @override
  String measureWall(int number) {
    return 'Measure wall $number';
  }

  @override
  String fitTightWall(int number) {
    return 'Measure wall $number with a tape to be sure.';
  }

  @override
  String get problemNotEnoughSeen =>
      'Too little of the room was seen. Walk around and show the phone every wall.';

  @override
  String get problemWallsNotClosed =>
      'The walls do not form a closed room yet. Show the phone the missing side.';

  @override
  String get autoLookAround =>
      'Walk slowly and show the phone every wall, up to the ceiling.';

  @override
  String get autoShowGuessed =>
      'Dashed walls are guesses. Show them from closer, or finish now.';

  @override
  String get autoComplete => 'The whole room is found. You can finish.';

  @override
  String get useThisRoom => 'Use this room';

  @override
  String get markCornersInstead => 'Mark corners instead';

  @override
  String get lookingForRoom => 'Looking for the room';

  @override
  String get guessedWall =>
      'The camera could not see this wall well. Where it stands is a guess.';

  @override
  String get wallIsRight => 'It is right';

  @override
  String get guessedWallsHint =>
      'Dashed walls are guesses. Tap one to check it.';

  @override
  String get guessedMark => 'guess';

  @override
  String get autoNoDepth =>
      'No distances are arriving yet. Keep moving, or mark corners instead.';

  @override
  String get autoLookHigher =>
      'Point the phone higher, at the walls above the furniture.';

  @override
  String get problemNoSuchPlace =>
      'This place does not exist. Latitude goes from -90 to 90, longitude from -180 to 180.';

  @override
  String get north => 'north';

  @override
  String get northEast => 'north-east';

  @override
  String get east => 'east';

  @override
  String get southEast => 'south-east';

  @override
  String get south => 'south';

  @override
  String get southWest => 'south-west';

  @override
  String get west => 'west';

  @override
  String get northWest => 'north-west';

  @override
  String get lightUnknownTitle => 'See real sunlight';

  @override
  String get lightUnknownBody =>
      'RoomTwin needs to know where the room is and which way it faces.';

  @override
  String get setPlace => 'Set the place';

  @override
  String get setDirection => 'Set the direction';

  @override
  String get ownPlace => 'Typed place';

  @override
  String planTopFaces(String direction) {
    return 'Top of plan: $direction';
  }

  @override
  String sunAt(int degrees, String direction) {
    return 'Sun $degrees° high, in the $direction';
  }

  @override
  String get twilight => 'Twilight';

  @override
  String get sunIsDown => 'The sun is down';

  @override
  String get morning => 'Morning';

  @override
  String get noon => 'Noon';

  @override
  String get evening => 'Evening';

  @override
  String get night => 'Night';

  @override
  String glareSun(String screen, String times) {
    return 'Sun on $screen: $times';
  }

  @override
  String glareReflection(String screen, String times) {
    return 'A window is mirrored in $screen: $times';
  }

  @override
  String glareSunHere(String times) {
    return 'Direct sun on the screen: $times';
  }

  @override
  String glareReflectionHere(String times) {
    return 'A window is mirrored in the screen: $times';
  }

  @override
  String fromTo(String from, String to) {
    return '$from to $to';
  }

  @override
  String get whereIsRoom => 'Where is this room?';

  @override
  String get searchCity => 'City';

  @override
  String get cityHelp =>
      'Pick the nearest city. RoomTwin does not use your location.';

  @override
  String get noCity => 'No such city in the list';

  @override
  String get typeCoordinates => 'Type coordinates';

  @override
  String get pickCity => 'Pick a city';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get coordinatesHelp =>
      'In degrees. South and west are negative. Times follow the clock of this phone.';

  @override
  String get whichWay => 'Which way does the room face?';

  @override
  String get lookAtWall => 'Look straight at this wall';

  @override
  String get directionHelp =>
      'Set the direction you look in, or use the compass.';

  @override
  String get useCompass => 'Use the compass';

  @override
  String get holdDirection => 'Keep this direction';

  @override
  String get compassHelp =>
      'Hold the phone flat, its top towards the wall. Keep away from metal. Compasses are often wrong indoors, so compare with a map.';

  @override
  String get noCompass =>
      'This phone has no working compass. Set the direction by hand.';

  @override
  String get changeLight => 'Change light';

  @override
  String get lightOn => 'Light on';

  @override
  String brightness(int lumens) {
    return 'Brightness: $lumens lumens';
  }

  @override
  String warmth(int kelvin) {
    return 'White: $kelvin K';
  }

  @override
  String get lightColor => 'Colour';

  @override
  String get stripPlace => 'Stick it';

  @override
  String get stripDesk => 'Behind the desk';

  @override
  String get stripScreen => 'Behind the screen';

  @override
  String get stripCeiling => 'Along the ceiling';

  @override
  String get noDeskOrScreen => 'Add a desk or a screen first.';

  @override
  String get colorWhite => 'White';

  @override
  String get colorRed => 'Red';

  @override
  String get colorOrange => 'Orange';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorTurquoise => 'Turquoise';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorPurple => 'Purple';

  @override
  String get colorPink => 'Pink';

  @override
  String get lightWhen => 'Shines from dusk to dawn';
}
