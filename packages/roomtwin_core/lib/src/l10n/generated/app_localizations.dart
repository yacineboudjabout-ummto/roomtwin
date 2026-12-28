import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'RoomTwin'**
  String get appTitle;

  /// No description provided for @roomsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get roomsTitle;

  /// No description provided for @roomsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No rooms yet'**
  String get roomsEmptyTitle;

  /// No description provided for @roomsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Scan your room with the camera, or draw it by typing its sizes.'**
  String get roomsEmptyBody;

  /// No description provided for @openSample.
  ///
  /// In en, this message translates to:
  /// **'Open the sample room'**
  String get openSample;

  /// No description provided for @sampleRoomName.
  ///
  /// In en, this message translates to:
  /// **'Sample bedroom'**
  String get sampleRoomName;

  /// No description provided for @sampleBadge.
  ///
  /// In en, this message translates to:
  /// **'Sample'**
  String get sampleBadge;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your rooms could not be loaded.'**
  String get loadFailed;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'That change could not be saved. Try again.'**
  String get saveFailed;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @floorArea.
  ///
  /// In en, this message translates to:
  /// **'Floor area'**
  String get floorArea;

  /// No description provided for @ceilingHeight.
  ///
  /// In en, this message translates to:
  /// **'Ceiling height'**
  String get ceilingHeight;

  /// No description provided for @walls.
  ///
  /// In en, this message translates to:
  /// **'Walls'**
  String get walls;

  /// No description provided for @wallNumber.
  ///
  /// In en, this message translates to:
  /// **'Wall {number}'**
  String wallNumber(int number);

  /// No description provided for @lengthCm.
  ///
  /// In en, this message translates to:
  /// **'{value} cm'**
  String lengthCm(String value);

  /// No description provided for @marginCm.
  ///
  /// In en, this message translates to:
  /// **'±{value} cm'**
  String marginCm(String value);

  /// No description provided for @lengthIn.
  ///
  /// In en, this message translates to:
  /// **'{value} in'**
  String lengthIn(String value);

  /// No description provided for @marginIn.
  ///
  /// In en, this message translates to:
  /// **'±{value} in'**
  String marginIn(String value);

  /// No description provided for @areaM2.
  ///
  /// In en, this message translates to:
  /// **'{value} m²'**
  String areaM2(String value);

  /// No description provided for @marginM2.
  ///
  /// In en, this message translates to:
  /// **'±{value} m²'**
  String marginM2(String value);

  /// No description provided for @areaFt2.
  ///
  /// In en, this message translates to:
  /// **'{value} sq ft'**
  String areaFt2(String value);

  /// No description provided for @marginFt2.
  ///
  /// In en, this message translates to:
  /// **'±{value} sq ft'**
  String marginFt2(String value);

  /// No description provided for @marginMeaning.
  ///
  /// In en, this message translates to:
  /// **'The yellow tag is how far off each number may be.'**
  String get marginMeaning;

  /// No description provided for @deleteRoom.
  ///
  /// In en, this message translates to:
  /// **'Delete room'**
  String get deleteRoom;

  /// No description provided for @deleteRoomQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteRoomQuestion(String name);

  /// No description provided for @deleteRoomBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the room and its layouts from this phone. It cannot be undone.'**
  String get deleteRoomBody;

  /// No description provided for @keepRoom.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get keepRoom;

  /// No description provided for @roomMissing.
  ///
  /// In en, this message translates to:
  /// **'This room no longer exists.'**
  String get roomMissing;

  /// No description provided for @backToRooms.
  ///
  /// In en, this message translates to:
  /// **'Back to rooms'**
  String get backToRooms;

  /// No description provided for @problemTooFewCorners.
  ///
  /// In en, this message translates to:
  /// **'This room has fewer than three corners, so it cannot be measured.'**
  String get problemTooFewCorners;

  /// No description provided for @problemNotFinite.
  ///
  /// In en, this message translates to:
  /// **'One corner has no valid position. Measure this room again.'**
  String get problemNotFinite;

  /// No description provided for @problemNoArea.
  ///
  /// In en, this message translates to:
  /// **'These corners are on one line, so there is no floor to measure.'**
  String get problemNoArea;

  /// No description provided for @problemUncertainty.
  ///
  /// In en, this message translates to:
  /// **'The accuracy of this room is not known. Measure it again.'**
  String get problemUncertainty;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @units.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get units;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @sameAsPhone.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get sameAsPhone;

  /// No description provided for @centimetres.
  ///
  /// In en, this message translates to:
  /// **'Centimetres'**
  String get centimetres;

  /// No description provided for @inches.
  ///
  /// In en, this message translates to:
  /// **'Inches'**
  String get inches;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @startupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'RoomTwin could not start'**
  String get startupFailedTitle;

  /// No description provided for @startupFailedBody.
  ///
  /// In en, this message translates to:
  /// **'A part of the app did not load. Install RoomTwin again. If that does not help, report this message:'**
  String get startupFailedBody;

  /// No description provided for @drawRoom.
  ///
  /// In en, this message translates to:
  /// **'Draw a room'**
  String get drawRoom;

  /// No description provided for @newRoom.
  ///
  /// In en, this message translates to:
  /// **'New room'**
  String get newRoom;

  /// No description provided for @createRoom.
  ///
  /// In en, this message translates to:
  /// **'Create room'**
  String get createRoom;

  /// No description provided for @defaultRoomName.
  ///
  /// In en, this message translates to:
  /// **'My room'**
  String get defaultRoomName;

  /// No description provided for @roomName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get roomName;

  /// No description provided for @shape.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get shape;

  /// No description provided for @shapeRectangle.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get shapeRectangle;

  /// No description provided for @shapeL.
  ///
  /// In en, this message translates to:
  /// **'L-shape'**
  String get shapeL;

  /// No description provided for @roomWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get roomWidth;

  /// No description provided for @roomDepth.
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get roomDepth;

  /// No description provided for @cutWidth.
  ///
  /// In en, this message translates to:
  /// **'Missing corner width'**
  String get cutWidth;

  /// No description provided for @cutDepth.
  ///
  /// In en, this message translates to:
  /// **'Missing corner depth'**
  String get cutDepth;

  /// No description provided for @previewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your plan appears here as you type.'**
  String get previewEmpty;

  /// No description provided for @unitCm.
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get unitCm;

  /// No description provided for @unitIn.
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get unitIn;

  /// No description provided for @typeCm.
  ///
  /// In en, this message translates to:
  /// **'Type a number, such as 420.'**
  String get typeCm;

  /// No description provided for @typeIn.
  ///
  /// In en, this message translates to:
  /// **'Type a length, such as 165 1/2.'**
  String get typeIn;

  /// No description provided for @viewPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get viewPlan;

  /// No description provided for @view3d.
  ///
  /// In en, this message translates to:
  /// **'3D'**
  String get view3d;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @planHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a wall to type its length. Drag a corner to move it.'**
  String get planHint;

  /// No description provided for @planDescription.
  ///
  /// In en, this message translates to:
  /// **'Plan of the room. The list has the same measurements as text.'**
  String get planDescription;

  /// No description provided for @sceneDescription.
  ///
  /// In en, this message translates to:
  /// **'3D view of the room. Drag to walk around it, pinch to come closer.'**
  String get sceneDescription;

  /// No description provided for @sceneHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to walk around. Use two fingers to move and zoom.'**
  String get sceneHint;

  /// No description provided for @sceneFailed.
  ///
  /// In en, this message translates to:
  /// **'The 3D view could not start.'**
  String get sceneFailed;

  /// No description provided for @typeLength.
  ///
  /// In en, this message translates to:
  /// **'Type length'**
  String get typeLength;

  /// No description provided for @wallLength.
  ///
  /// In en, this message translates to:
  /// **'Length of wall {number}'**
  String wallLength(int number);

  /// No description provided for @addOpening.
  ///
  /// In en, this message translates to:
  /// **'Add opening'**
  String get addOpening;

  /// No description provided for @addCorner.
  ///
  /// In en, this message translates to:
  /// **'Add corner'**
  String get addCorner;

  /// No description provided for @removeCorner.
  ///
  /// In en, this message translates to:
  /// **'Remove corner'**
  String get removeCorner;

  /// No description provided for @cornerNumber.
  ///
  /// In en, this message translates to:
  /// **'Corner {number}'**
  String cornerNumber(int number);

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @openings.
  ///
  /// In en, this message translates to:
  /// **'Doors and windows'**
  String get openings;

  /// No description provided for @door.
  ///
  /// In en, this message translates to:
  /// **'Door'**
  String get door;

  /// No description provided for @window.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get window;

  /// No description provided for @passage.
  ///
  /// In en, this message translates to:
  /// **'Passage'**
  String get passage;

  /// No description provided for @openingWidth.
  ///
  /// In en, this message translates to:
  /// **'Opening width'**
  String get openingWidth;

  /// No description provided for @openingHeight.
  ///
  /// In en, this message translates to:
  /// **'Opening height'**
  String get openingHeight;

  /// No description provided for @openingSill.
  ///
  /// In en, this message translates to:
  /// **'Height above floor'**
  String get openingSill;

  /// No description provided for @openingOffset.
  ///
  /// In en, this message translates to:
  /// **'From the left end'**
  String get openingOffset;

  /// No description provided for @openingOffsetHelp.
  ///
  /// In en, this message translates to:
  /// **'Seen from inside the room, facing the wall.'**
  String get openingOffsetHelp;

  /// No description provided for @hinge.
  ///
  /// In en, this message translates to:
  /// **'Hinge'**
  String get hinge;

  /// No description provided for @hingeLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get hingeLeft;

  /// No description provided for @hingeRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get hingeRight;

  /// No description provided for @opens.
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get opens;

  /// No description provided for @opensInward.
  ///
  /// In en, this message translates to:
  /// **'Into the room'**
  String get opensInward;

  /// No description provided for @opensOutward.
  ///
  /// In en, this message translates to:
  /// **'Outwards'**
  String get opensOutward;

  /// No description provided for @problemWallTooShort.
  ///
  /// In en, this message translates to:
  /// **'A wall is shorter than 10 cm. Check the number and its unit.'**
  String get problemWallTooShort;

  /// No description provided for @problemWallTooLong.
  ///
  /// In en, this message translates to:
  /// **'A wall is longer than 50 m. Check the number and its unit.'**
  String get problemWallTooLong;

  /// No description provided for @problemWallsCross.
  ///
  /// In en, this message translates to:
  /// **'Those walls would cross each other.'**
  String get problemWallsCross;

  /// No description provided for @problemCeiling.
  ///
  /// In en, this message translates to:
  /// **'The ceiling must be between 1.5 m and 10 m. Check the number and its unit.'**
  String get problemCeiling;

  /// No description provided for @problemOpeningOutsideWall.
  ///
  /// In en, this message translates to:
  /// **'A door or window does not fit on its wall.'**
  String get problemOpeningOutsideWall;

  /// No description provided for @problemOpeningTooTall.
  ///
  /// In en, this message translates to:
  /// **'A door or window is higher than the ceiling.'**
  String get problemOpeningTooTall;

  /// No description provided for @problemOpeningsOverlap.
  ///
  /// In en, this message translates to:
  /// **'Two openings are in the same place.'**
  String get problemOpeningsOverlap;

  /// No description provided for @problemCornerHoldsOpening.
  ///
  /// In en, this message translates to:
  /// **'A door or window is in the way. Move it first.'**
  String get problemCornerHoldsOpening;

  /// No description provided for @problemNoSuchPart.
  ///
  /// In en, this message translates to:
  /// **'That part of the room no longer exists.'**
  String get problemNoSuchPart;

  /// No description provided for @itemDesk.
  ///
  /// In en, this message translates to:
  /// **'Desk'**
  String get itemDesk;

  /// No description provided for @itemDeskSmall.
  ///
  /// In en, this message translates to:
  /// **'Small desk'**
  String get itemDeskSmall;

  /// No description provided for @itemDeskStanding.
  ///
  /// In en, this message translates to:
  /// **'Standing desk'**
  String get itemDeskStanding;

  /// No description provided for @itemDeskCornerLeft.
  ///
  /// In en, this message translates to:
  /// **'L-shaped desk, left'**
  String get itemDeskCornerLeft;

  /// No description provided for @itemDeskCornerRight.
  ///
  /// In en, this message translates to:
  /// **'L-shaped desk, right'**
  String get itemDeskCornerRight;

  /// No description provided for @itemChairOffice.
  ///
  /// In en, this message translates to:
  /// **'Office chair'**
  String get itemChairOffice;

  /// No description provided for @itemChairDining.
  ///
  /// In en, this message translates to:
  /// **'Dining chair'**
  String get itemChairDining;

  /// No description provided for @itemStool.
  ///
  /// In en, this message translates to:
  /// **'Stool'**
  String get itemStool;

  /// No description provided for @itemArmchair.
  ///
  /// In en, this message translates to:
  /// **'Armchair'**
  String get itemArmchair;

  /// No description provided for @itemSofa2.
  ///
  /// In en, this message translates to:
  /// **'Two-seat sofa'**
  String get itemSofa2;

  /// No description provided for @itemSofa3.
  ///
  /// In en, this message translates to:
  /// **'Three-seat sofa'**
  String get itemSofa3;

  /// No description provided for @itemTableDining.
  ///
  /// In en, this message translates to:
  /// **'Dining table'**
  String get itemTableDining;

  /// No description provided for @itemTableRound.
  ///
  /// In en, this message translates to:
  /// **'Round table'**
  String get itemTableRound;

  /// No description provided for @itemTableCoffee.
  ///
  /// In en, this message translates to:
  /// **'Coffee table'**
  String get itemTableCoffee;

  /// No description provided for @itemMonitor24.
  ///
  /// In en, this message translates to:
  /// **'24-inch monitor'**
  String get itemMonitor24;

  /// No description provided for @itemMonitor27.
  ///
  /// In en, this message translates to:
  /// **'27-inch monitor'**
  String get itemMonitor27;

  /// No description provided for @itemMonitor32.
  ///
  /// In en, this message translates to:
  /// **'32-inch monitor'**
  String get itemMonitor32;

  /// No description provided for @itemMonitor34Wide.
  ///
  /// In en, this message translates to:
  /// **'34-inch wide monitor'**
  String get itemMonitor34Wide;

  /// No description provided for @itemMonitor49Wide.
  ///
  /// In en, this message translates to:
  /// **'49-inch wide monitor'**
  String get itemMonitor49Wide;

  /// No description provided for @itemMonitor27Arm.
  ///
  /// In en, this message translates to:
  /// **'27-inch monitor on an arm'**
  String get itemMonitor27Arm;

  /// No description provided for @itemPcTower.
  ///
  /// In en, this message translates to:
  /// **'PC tower'**
  String get itemPcTower;

  /// No description provided for @itemLaptop.
  ///
  /// In en, this message translates to:
  /// **'Laptop'**
  String get itemLaptop;

  /// No description provided for @itemSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get itemSpeaker;

  /// No description provided for @itemBedSingle.
  ///
  /// In en, this message translates to:
  /// **'Single bed'**
  String get itemBedSingle;

  /// No description provided for @itemBedDouble.
  ///
  /// In en, this message translates to:
  /// **'Double bed'**
  String get itemBedDouble;

  /// No description provided for @itemWardrobe.
  ///
  /// In en, this message translates to:
  /// **'Wardrobe'**
  String get itemWardrobe;

  /// No description provided for @itemBookcase.
  ///
  /// In en, this message translates to:
  /// **'Bookcase'**
  String get itemBookcase;

  /// No description provided for @itemShelfWall.
  ///
  /// In en, this message translates to:
  /// **'Wall shelf'**
  String get itemShelfWall;

  /// No description provided for @itemDrawers.
  ///
  /// In en, this message translates to:
  /// **'Drawer unit'**
  String get itemDrawers;

  /// No description provided for @itemTvStand.
  ///
  /// In en, this message translates to:
  /// **'TV stand'**
  String get itemTvStand;

  /// No description provided for @itemRug.
  ///
  /// In en, this message translates to:
  /// **'Rug'**
  String get itemRug;

  /// No description provided for @itemPlantFloor.
  ///
  /// In en, this message translates to:
  /// **'Floor plant'**
  String get itemPlantFloor;

  /// No description provided for @itemPlantSmall.
  ///
  /// In en, this message translates to:
  /// **'Small plant'**
  String get itemPlantSmall;

  /// No description provided for @itemLampFloor.
  ///
  /// In en, this message translates to:
  /// **'Floor lamp'**
  String get itemLampFloor;

  /// No description provided for @itemLampDesk.
  ///
  /// In en, this message translates to:
  /// **'Desk lamp'**
  String get itemLampDesk;

  /// No description provided for @itemLedStrip.
  ///
  /// In en, this message translates to:
  /// **'LED strip'**
  String get itemLedStrip;

  /// No description provided for @itemCustom.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get itemCustom;

  /// No description provided for @categoryWork.
  ///
  /// In en, this message translates to:
  /// **'Desks'**
  String get categoryWork;

  /// No description provided for @categorySeating.
  ///
  /// In en, this message translates to:
  /// **'Seating'**
  String get categorySeating;

  /// No description provided for @categoryTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get categoryTables;

  /// No description provided for @categoryScreens.
  ///
  /// In en, this message translates to:
  /// **'Screens and tech'**
  String get categoryScreens;

  /// No description provided for @categoryBedroom.
  ///
  /// In en, this message translates to:
  /// **'Beds'**
  String get categoryBedroom;

  /// No description provided for @categoryStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get categoryStorage;

  /// No description provided for @categoryDecor.
  ///
  /// In en, this message translates to:
  /// **'Decor and light'**
  String get categoryDecor;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add furniture'**
  String get addItem;

  /// No description provided for @customItem.
  ///
  /// In en, this message translates to:
  /// **'Your own size'**
  String get customItem;

  /// No description provided for @customItemHint.
  ///
  /// In en, this message translates to:
  /// **'Type the width, depth and height of anything.'**
  String get customItemHint;

  /// No description provided for @itemWidth.
  ///
  /// In en, this message translates to:
  /// **'Item width'**
  String get itemWidth;

  /// No description provided for @itemDepth.
  ///
  /// In en, this message translates to:
  /// **'Item depth'**
  String get itemDepth;

  /// No description provided for @itemHeight.
  ///
  /// In en, this message translates to:
  /// **'Item height'**
  String get itemHeight;

  /// No description provided for @itemRaised.
  ///
  /// In en, this message translates to:
  /// **'Height above floor'**
  String get itemRaised;

  /// No description provided for @screenDiagonal.
  ///
  /// In en, this message translates to:
  /// **'Screen diagonal'**
  String get screenDiagonal;

  /// No description provided for @typeDiagonal.
  ///
  /// In en, this message translates to:
  /// **'Type a number of inches, such as 27.'**
  String get typeDiagonal;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @editSize.
  ///
  /// In en, this message translates to:
  /// **'Edit size'**
  String get editSize;

  /// No description provided for @rotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get rotate;

  /// No description provided for @lock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get lock;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @furniture.
  ///
  /// In en, this message translates to:
  /// **'Furniture'**
  String get furniture;

  /// No description provided for @spare.
  ///
  /// In en, this message translates to:
  /// **'{length} to spare'**
  String spare(String length);

  /// No description provided for @spareNothing.
  ///
  /// In en, this message translates to:
  /// **'nothing to spare'**
  String get spareNothing;

  /// No description provided for @tooWide.
  ///
  /// In en, this message translates to:
  /// **'{length} too wide'**
  String tooWide(String length);

  /// No description provided for @tooDeep.
  ///
  /// In en, this message translates to:
  /// **'{length} too deep'**
  String tooDeep(String length);

  /// No description provided for @tooTall.
  ///
  /// In en, this message translates to:
  /// **'{length} too tall'**
  String tooTall(String length);

  /// No description provided for @fitYes.
  ///
  /// In en, this message translates to:
  /// **'Fits with {detail}'**
  String fitYes(String detail);

  /// No description provided for @fitTight.
  ///
  /// In en, this message translates to:
  /// **'Tight: {detail}'**
  String fitTight(String detail);

  /// No description provided for @fitNo.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t fit: {detail}'**
  String fitNo(String detail);

  /// No description provided for @fitTightHelp.
  ///
  /// In en, this message translates to:
  /// **'Measure this space with a tape to be sure.'**
  String get fitTightHelp;

  /// No description provided for @overlapsWall.
  ///
  /// In en, this message translates to:
  /// **'In the wall by {length}. Move it.'**
  String overlapsWall(String length);

  /// No description provided for @overlapsItem.
  ///
  /// In en, this message translates to:
  /// **'In the same place as {name}. Move it {length}.'**
  String overlapsItem(String name, String length);

  /// No description provided for @blocksDoor.
  ///
  /// In en, this message translates to:
  /// **'A door cannot open or be reached.'**
  String get blocksDoor;

  /// No description provided for @coversWindow.
  ///
  /// In en, this message translates to:
  /// **'Covers {length} of a window.'**
  String coversWindow(String length);

  /// No description provided for @sticksOut.
  ///
  /// In en, this message translates to:
  /// **'Sticks out {length} past what it stands on.'**
  String sticksOut(String length);

  /// No description provided for @deliveryYes.
  ///
  /// In en, this message translates to:
  /// **'Goes through the door with {length} to spare.'**
  String deliveryYes(String length);

  /// No description provided for @deliveryTilted.
  ///
  /// In en, this message translates to:
  /// **'Goes through the door leaning over, {length} to spare.'**
  String deliveryTilted(String length);

  /// No description provided for @deliveryTight.
  ///
  /// In en, this message translates to:
  /// **'May not go through the door. Too close to tell.'**
  String get deliveryTight;

  /// No description provided for @deliveryNo.
  ///
  /// In en, this message translates to:
  /// **'Too big for the door by {length}.'**
  String deliveryNo(String length);

  /// No description provided for @deliveryNoDoor.
  ///
  /// In en, this message translates to:
  /// **'Add the door to check whether it can be carried in.'**
  String get deliveryNoDoor;

  /// No description provided for @deliveryEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimate for a box this size. Corridors and stairs are not checked.'**
  String get deliveryEstimate;

  /// No description provided for @noPlace.
  ///
  /// In en, this message translates to:
  /// **'No free place for {name}. It is in the middle for now.'**
  String noPlace(String name);

  /// No description provided for @problemItemSize.
  ///
  /// In en, this message translates to:
  /// **'That size is not possible. Check the number and its unit.'**
  String get problemItemSize;

  /// No description provided for @problemScanUnfinished.
  ///
  /// In en, this message translates to:
  /// **'The scan is not finished. Mark every corner and the ceiling.'**
  String get problemScanUnfinished;

  /// No description provided for @sizeOf.
  ///
  /// In en, this message translates to:
  /// **'{width} × {depth} × {height}'**
  String sizeOf(String width, String depth, String height);

  /// No description provided for @scanRoom.
  ///
  /// In en, this message translates to:
  /// **'Scan a room'**
  String get scanRoom;

  /// No description provided for @scanIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Measure with your camera'**
  String get scanIntroTitle;

  /// No description provided for @scanStep1.
  ///
  /// In en, this message translates to:
  /// **'Stand in the room and move the phone slowly, so it finds the floor.'**
  String get scanStep1;

  /// No description provided for @scanStep2.
  ///
  /// In en, this message translates to:
  /// **'Stand where you see the floor corners. Put the cross on each one and mark it, then go back to the first. If furniture hides a corner, aim where it must be.'**
  String get scanStep2;

  /// No description provided for @scanStep3.
  ///
  /// In en, this message translates to:
  /// **'Aim where a wall meets the ceiling to measure the height. You can also type it.'**
  String get scanStep3;

  /// No description provided for @scanAccuracy.
  ///
  /// In en, this message translates to:
  /// **'A scan is less exact than a tape measure. Measuring one wall afterwards corrects the whole room.'**
  String get scanAccuracy;

  /// No description provided for @scanPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The camera picture stays on this phone and is never saved.'**
  String get scanPrivacy;

  /// No description provided for @arNotice.
  ///
  /// In en, this message translates to:
  /// **'This application runs on Google Play Services for AR (ARCore), which is provided by Google LLC and governed by the Google Privacy Policy.'**
  String get arNotice;

  /// No description provided for @googlePrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Google Privacy Policy'**
  String get googlePrivacyPolicy;

  /// No description provided for @startScan.
  ///
  /// In en, this message translates to:
  /// **'Start scanning'**
  String get startScan;

  /// No description provided for @scanUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot scan rooms'**
  String get scanUnsupportedTitle;

  /// No description provided for @scanUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'It does not support AR. Measure with a tape and draw the room instead.'**
  String get scanUnsupportedBody;

  /// No description provided for @scanNeedsArTitle.
  ///
  /// In en, this message translates to:
  /// **'One part is missing'**
  String get scanNeedsArTitle;

  /// No description provided for @scanNeedsArBody.
  ///
  /// In en, this message translates to:
  /// **'Scanning needs Google Play Services for AR. It is free and comes from Google Play.'**
  String get scanNeedsArBody;

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @cameraDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'RoomTwin needs the camera'**
  String get cameraDeniedTitle;

  /// No description provided for @cameraDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'It finds the floor and follows how you move. Pictures are never saved.'**
  String get cameraDeniedBody;

  /// No description provided for @allowCamera.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera'**
  String get allowCamera;

  /// No description provided for @cameraBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'The camera is turned off for RoomTwin. Turn it on in the phone settings, under Permissions.'**
  String get cameraBlockedBody;

  /// No description provided for @openPhoneSettings.
  ///
  /// In en, this message translates to:
  /// **'Open phone settings'**
  String get openPhoneSettings;

  /// No description provided for @cameraBusyTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera is being used'**
  String get cameraBusyTitle;

  /// No description provided for @cameraBusyBody.
  ///
  /// In en, this message translates to:
  /// **'Close other apps that use it, or end your call. Then try again.'**
  String get cameraBusyBody;

  /// No description provided for @scanFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The scan stopped'**
  String get scanFailedTitle;

  /// No description provided for @scanFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The camera stopped working, so the marked corners are lost. You can start again.'**
  String get scanFailedBody;

  /// No description provided for @hintMoveSlowly.
  ///
  /// In en, this message translates to:
  /// **'Move the phone slowly from side to side.'**
  String get hintMoveSlowly;

  /// No description provided for @hintSlowDown.
  ///
  /// In en, this message translates to:
  /// **'Slow down.'**
  String get hintSlowDown;

  /// No description provided for @hintTooDark.
  ///
  /// In en, this message translates to:
  /// **'Too dark. Turn on a light.'**
  String get hintTooDark;

  /// No description provided for @hintTooPlain.
  ///
  /// In en, this message translates to:
  /// **'Point at something with more detail, such as the floor edge.'**
  String get hintTooPlain;

  /// No description provided for @hintLost.
  ///
  /// In en, this message translates to:
  /// **'Lost track. Point back at where you were.'**
  String get hintLost;

  /// No description provided for @hintFindFloor.
  ///
  /// In en, this message translates to:
  /// **'Point at the floor and move slowly.'**
  String get hintFindFloor;

  /// No description provided for @hintPointAtFloor.
  ///
  /// In en, this message translates to:
  /// **'Point down at a corner of the floor.'**
  String get hintPointAtFloor;

  /// No description provided for @hintStepCloser.
  ///
  /// In en, this message translates to:
  /// **'Step closer to the corner.'**
  String get hintStepCloser;

  /// No description provided for @hintHoldStill.
  ///
  /// In en, this message translates to:
  /// **'Hold still.'**
  String get hintHoldStill;

  /// No description provided for @hintMarkCorner.
  ///
  /// In en, this message translates to:
  /// **'Put the cross on a floor corner, then mark it.'**
  String get hintMarkCorner;

  /// No description provided for @hintCloseRoom.
  ///
  /// In en, this message translates to:
  /// **'This is the first corner. Close the room.'**
  String get hintCloseRoom;

  /// No description provided for @hintPointAtCeiling.
  ///
  /// In en, this message translates to:
  /// **'Now aim where a wall meets the ceiling.'**
  String get hintPointAtCeiling;

  /// No description provided for @hintAimAboveCorner.
  ///
  /// In en, this message translates to:
  /// **'Aim at the edge between a wall and the ceiling.'**
  String get hintAimAboveCorner;

  /// No description provided for @hintMarkCeiling.
  ///
  /// In en, this message translates to:
  /// **'Put the cross where the wall meets the ceiling, then mark it.'**
  String get hintMarkCeiling;

  /// No description provided for @hintFinished.
  ///
  /// In en, this message translates to:
  /// **'Everything is measured.'**
  String get hintFinished;

  /// No description provided for @markCorner.
  ///
  /// In en, this message translates to:
  /// **'Mark corner'**
  String get markCorner;

  /// No description provided for @closeRoom.
  ///
  /// In en, this message translates to:
  /// **'Close room'**
  String get closeRoom;

  /// No description provided for @markCeiling.
  ///
  /// In en, this message translates to:
  /// **'Mark ceiling'**
  String get markCeiling;

  /// No description provided for @typeHeight.
  ///
  /// In en, this message translates to:
  /// **'Type the height'**
  String get typeHeight;

  /// No description provided for @refusedMoving.
  ///
  /// In en, this message translates to:
  /// **'The phone was moving. Hold still and try again.'**
  String get refusedMoving;

  /// No description provided for @refusedTooFar.
  ///
  /// In en, this message translates to:
  /// **'That is too far to measure well. Step closer.'**
  String get refusedTooFar;

  /// No description provided for @refusedTooClose.
  ///
  /// In en, this message translates to:
  /// **'That corner is already marked.'**
  String get refusedTooClose;

  /// No description provided for @refusedNoFloor.
  ///
  /// In en, this message translates to:
  /// **'The floor is not found yet. Point at it and move slowly.'**
  String get refusedNoFloor;

  /// No description provided for @refusedNotOnFloor.
  ///
  /// In en, this message translates to:
  /// **'Point down at the floor to mark a corner.'**
  String get refusedNotOnFloor;

  /// No description provided for @refusedNotTracking.
  ///
  /// In en, this message translates to:
  /// **'The phone does not know where it is yet. Move it slowly.'**
  String get refusedNotTracking;

  /// No description provided for @scanHot.
  ///
  /// In en, this message translates to:
  /// **'Your phone is getting hot. Finish soon, or let it cool down.'**
  String get scanHot;

  /// No description provided for @scanMap.
  ///
  /// In en, this message translates to:
  /// **'Map of the marked corners'**
  String get scanMap;

  /// No description provided for @leaveScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the scan?'**
  String get leaveScanTitle;

  /// No description provided for @leaveScanBody.
  ///
  /// In en, this message translates to:
  /// **'The corners you marked will be lost.'**
  String get leaveScanBody;

  /// No description provided for @keepScanning.
  ///
  /// In en, this message translates to:
  /// **'Keep scanning'**
  String get keepScanning;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @cornersMarked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No corners yet} =1{1 corner} other{{count} corners}}'**
  String cornersMarked(int count);

  /// No description provided for @measureOneWall.
  ///
  /// In en, this message translates to:
  /// **'Measure one wall'**
  String get measureOneWall;

  /// No description provided for @measureOneWallHint.
  ///
  /// In en, this message translates to:
  /// **'This room was scanned. Measure one wall with a tape to make all of it more exact.'**
  String get measureOneWallHint;

  /// No description provided for @wallChange.
  ///
  /// In en, this message translates to:
  /// **'What to correct'**
  String get wallChange;

  /// No description provided for @wholeRoom.
  ///
  /// In en, this message translates to:
  /// **'Whole room'**
  String get wholeRoom;

  /// No description provided for @onlyThisWall.
  ///
  /// In en, this message translates to:
  /// **'Only this wall'**
  String get onlyThisWall;

  /// No description provided for @calibrationFar.
  ///
  /// In en, this message translates to:
  /// **'That is {percent}% away from the scan. Check the tape, and that this is wall {number}. Save again to use it.'**
  String calibrationFar(int percent, int number);

  /// No description provided for @measureWall.
  ///
  /// In en, this message translates to:
  /// **'Measure wall {number}'**
  String measureWall(int number);

  /// No description provided for @fitTightWall.
  ///
  /// In en, this message translates to:
  /// **'Measure wall {number} with a tape to be sure.'**
  String fitTightWall(int number);

  /// No description provided for @problemNotEnoughSeen.
  ///
  /// In en, this message translates to:
  /// **'Too little of the room was seen. Walk around and show the phone every wall.'**
  String get problemNotEnoughSeen;

  /// No description provided for @problemWallsNotClosed.
  ///
  /// In en, this message translates to:
  /// **'The walls do not form a closed room yet. Show the phone the missing side.'**
  String get problemWallsNotClosed;

  /// No description provided for @autoLookAround.
  ///
  /// In en, this message translates to:
  /// **'Walk slowly and show the phone every wall, up to the ceiling.'**
  String get autoLookAround;

  /// No description provided for @autoShowGuessed.
  ///
  /// In en, this message translates to:
  /// **'Dashed walls are guesses. Show them from closer, or finish now.'**
  String get autoShowGuessed;

  /// No description provided for @autoComplete.
  ///
  /// In en, this message translates to:
  /// **'The whole room is found. You can finish.'**
  String get autoComplete;

  /// No description provided for @useThisRoom.
  ///
  /// In en, this message translates to:
  /// **'Use this room'**
  String get useThisRoom;

  /// No description provided for @markCornersInstead.
  ///
  /// In en, this message translates to:
  /// **'Mark corners instead'**
  String get markCornersInstead;

  /// No description provided for @lookingForRoom.
  ///
  /// In en, this message translates to:
  /// **'Looking for the room'**
  String get lookingForRoom;

  /// No description provided for @guessedWall.
  ///
  /// In en, this message translates to:
  /// **'The camera could not see this wall well. Where it stands is a guess.'**
  String get guessedWall;

  /// No description provided for @wallIsRight.
  ///
  /// In en, this message translates to:
  /// **'It is right'**
  String get wallIsRight;

  /// No description provided for @guessedWallsHint.
  ///
  /// In en, this message translates to:
  /// **'Dashed walls are guesses. Tap one to check it.'**
  String get guessedWallsHint;

  /// No description provided for @guessedMark.
  ///
  /// In en, this message translates to:
  /// **'guess'**
  String get guessedMark;

  /// No description provided for @autoNoDepth.
  ///
  /// In en, this message translates to:
  /// **'No distances are arriving yet. Keep moving, or mark corners instead.'**
  String get autoNoDepth;

  /// No description provided for @autoLookHigher.
  ///
  /// In en, this message translates to:
  /// **'Point the phone higher, at the walls above the furniture.'**
  String get autoLookHigher;

  /// No description provided for @problemNoSuchPlace.
  ///
  /// In en, this message translates to:
  /// **'This place does not exist. Latitude goes from -90 to 90, longitude from -180 to 180.'**
  String get problemNoSuchPlace;

  /// No description provided for @north.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get north;

  /// No description provided for @northEast.
  ///
  /// In en, this message translates to:
  /// **'north-east'**
  String get northEast;

  /// No description provided for @east.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get east;

  /// No description provided for @southEast.
  ///
  /// In en, this message translates to:
  /// **'south-east'**
  String get southEast;

  /// No description provided for @south.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get south;

  /// No description provided for @southWest.
  ///
  /// In en, this message translates to:
  /// **'south-west'**
  String get southWest;

  /// No description provided for @west.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get west;

  /// No description provided for @northWest.
  ///
  /// In en, this message translates to:
  /// **'north-west'**
  String get northWest;

  /// No description provided for @lightUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'See real sunlight'**
  String get lightUnknownTitle;

  /// No description provided for @lightUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'RoomTwin needs to know where the room is and which way it faces.'**
  String get lightUnknownBody;

  /// No description provided for @setPlace.
  ///
  /// In en, this message translates to:
  /// **'Set the place'**
  String get setPlace;

  /// No description provided for @setDirection.
  ///
  /// In en, this message translates to:
  /// **'Set the direction'**
  String get setDirection;

  /// No description provided for @ownPlace.
  ///
  /// In en, this message translates to:
  /// **'Typed place'**
  String get ownPlace;

  /// No description provided for @planTopFaces.
  ///
  /// In en, this message translates to:
  /// **'Top of plan: {direction}'**
  String planTopFaces(String direction);

  /// No description provided for @sunAt.
  ///
  /// In en, this message translates to:
  /// **'Sun {degrees}° high, in the {direction}'**
  String sunAt(int degrees, String direction);

  /// No description provided for @twilight.
  ///
  /// In en, this message translates to:
  /// **'Twilight'**
  String get twilight;

  /// No description provided for @sunIsDown.
  ///
  /// In en, this message translates to:
  /// **'The sun is down'**
  String get sunIsDown;

  /// No description provided for @morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning;

  /// No description provided for @noon.
  ///
  /// In en, this message translates to:
  /// **'Noon'**
  String get noon;

  /// No description provided for @evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get evening;

  /// No description provided for @night.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get night;

  /// No description provided for @glareSun.
  ///
  /// In en, this message translates to:
  /// **'Sun on {screen}: {times}'**
  String glareSun(String screen, String times);

  /// No description provided for @glareReflection.
  ///
  /// In en, this message translates to:
  /// **'A window is mirrored in {screen}: {times}'**
  String glareReflection(String screen, String times);

  /// No description provided for @glareSunHere.
  ///
  /// In en, this message translates to:
  /// **'Direct sun on the screen: {times}'**
  String glareSunHere(String times);

  /// No description provided for @glareReflectionHere.
  ///
  /// In en, this message translates to:
  /// **'A window is mirrored in the screen: {times}'**
  String glareReflectionHere(String times);

  /// No description provided for @fromTo.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String fromTo(String from, String to);

  /// No description provided for @whereIsRoom.
  ///
  /// In en, this message translates to:
  /// **'Where is this room?'**
  String get whereIsRoom;

  /// No description provided for @searchCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get searchCity;

  /// No description provided for @cityHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick the nearest city. RoomTwin does not use your location.'**
  String get cityHelp;

  /// No description provided for @noCity.
  ///
  /// In en, this message translates to:
  /// **'No such city in the list'**
  String get noCity;

  /// No description provided for @typeCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Type coordinates'**
  String get typeCoordinates;

  /// No description provided for @pickCity.
  ///
  /// In en, this message translates to:
  /// **'Pick a city'**
  String get pickCity;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @coordinatesHelp.
  ///
  /// In en, this message translates to:
  /// **'In degrees. South and west are negative. Times follow the clock of this phone.'**
  String get coordinatesHelp;

  /// No description provided for @whichWay.
  ///
  /// In en, this message translates to:
  /// **'Which way does the room face?'**
  String get whichWay;

  /// No description provided for @lookAtWall.
  ///
  /// In en, this message translates to:
  /// **'Look straight at this wall'**
  String get lookAtWall;

  /// No description provided for @directionHelp.
  ///
  /// In en, this message translates to:
  /// **'Set the direction you look in, or use the compass.'**
  String get directionHelp;

  /// No description provided for @useCompass.
  ///
  /// In en, this message translates to:
  /// **'Use the compass'**
  String get useCompass;

  /// No description provided for @holdDirection.
  ///
  /// In en, this message translates to:
  /// **'Keep this direction'**
  String get holdDirection;

  /// No description provided for @compassHelp.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone flat, its top towards the wall. Keep away from metal. Compasses are often wrong indoors, so compare with a map.'**
  String get compassHelp;

  /// No description provided for @noCompass.
  ///
  /// In en, this message translates to:
  /// **'This phone has no working compass. Set the direction by hand.'**
  String get noCompass;

  /// No description provided for @changeLight.
  ///
  /// In en, this message translates to:
  /// **'Change light'**
  String get changeLight;

  /// No description provided for @lightOn.
  ///
  /// In en, this message translates to:
  /// **'Light on'**
  String get lightOn;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness: {lumens} lumens'**
  String brightness(int lumens);

  /// No description provided for @warmth.
  ///
  /// In en, this message translates to:
  /// **'White: {kelvin} K'**
  String warmth(int kelvin);

  /// No description provided for @lightColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get lightColor;

  /// No description provided for @stripPlace.
  ///
  /// In en, this message translates to:
  /// **'Stick it'**
  String get stripPlace;

  /// No description provided for @stripDesk.
  ///
  /// In en, this message translates to:
  /// **'Behind the desk'**
  String get stripDesk;

  /// No description provided for @stripScreen.
  ///
  /// In en, this message translates to:
  /// **'Behind the screen'**
  String get stripScreen;

  /// No description provided for @stripCeiling.
  ///
  /// In en, this message translates to:
  /// **'Along the ceiling'**
  String get stripCeiling;

  /// No description provided for @noDeskOrScreen.
  ///
  /// In en, this message translates to:
  /// **'Add a desk or a screen first.'**
  String get noDeskOrScreen;

  /// No description provided for @colorWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get colorWhite;

  /// No description provided for @colorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorRed;

  /// No description provided for @colorOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get colorOrange;

  /// No description provided for @colorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// No description provided for @colorTurquoise.
  ///
  /// In en, this message translates to:
  /// **'Turquoise'**
  String get colorTurquoise;

  /// No description provided for @colorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// No description provided for @colorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colorPurple;

  /// No description provided for @colorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colorPink;

  /// No description provided for @lightWhen.
  ///
  /// In en, this message translates to:
  /// **'Shines from dusk to dawn'**
  String get lightWhen;

  /// No description provided for @layouts.
  ///
  /// In en, this message translates to:
  /// **'Layouts'**
  String get layouts;

  /// No description provided for @suggestLayouts.
  ///
  /// In en, this message translates to:
  /// **'Suggest layouts'**
  String get suggestLayouts;

  /// No description provided for @layoutNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get layoutNow;

  /// No description provided for @focusBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get focusBalanced;

  /// No description provided for @focusWork.
  ///
  /// In en, this message translates to:
  /// **'For working'**
  String get focusWork;

  /// No description provided for @focusOpen.
  ///
  /// In en, this message translates to:
  /// **'Room to move'**
  String get focusOpen;

  /// No description provided for @focusCalm.
  ///
  /// In en, this message translates to:
  /// **'Tidy look'**
  String get focusCalm;

  /// No description provided for @searchingLayouts.
  ///
  /// In en, this message translates to:
  /// **'Trying many arrangements'**
  String get searchingLayouts;

  /// No description provided for @stopSearch.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopSearch;

  /// No description provided for @searchStopped.
  ///
  /// In en, this message translates to:
  /// **'The search was stopped.'**
  String get searchStopped;

  /// No description provided for @tryOthers.
  ///
  /// In en, this message translates to:
  /// **'Try others'**
  String get tryOthers;

  /// No description provided for @fewLayouts.
  ///
  /// In en, this message translates to:
  /// **'No other layout was found that is really different.'**
  String get fewLayouts;

  /// No description provided for @noLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'No layout was found'**
  String get noLayoutTitle;

  /// No description provided for @obstacleOverlap.
  ///
  /// In en, this message translates to:
  /// **'No free place was left for this item: {item}. Remove something, or unlock it.'**
  String obstacleOverlap(String item);

  /// No description provided for @obstacleOutside.
  ///
  /// In en, this message translates to:
  /// **'This item does not fit between the walls: {item}.'**
  String obstacleOutside(String item);

  /// No description provided for @obstacleDoor.
  ///
  /// In en, this message translates to:
  /// **'This item blocks a door wherever it goes: {item}.'**
  String obstacleDoor(String item);

  /// No description provided for @obstacleWindow.
  ///
  /// In en, this message translates to:
  /// **'This item covers a window wherever it goes: {item}.'**
  String obstacleWindow(String item);

  /// No description provided for @obstacleWay.
  ///
  /// In en, this message translates to:
  /// **'No way stayed wide enough to reach this item: {item}. Remove something, or unlock it.'**
  String obstacleWay(String item);

  /// No description provided for @obstacleTall.
  ///
  /// In en, this message translates to:
  /// **'This item is taller than the room: {item}.'**
  String obstacleTall(String item);

  /// No description provided for @nothingToMove.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to move. Add furniture, or unlock some.'**
  String get nothingToMove;

  /// No description provided for @scoreErgonomics.
  ///
  /// In en, this message translates to:
  /// **'Ergonomics'**
  String get scoreErgonomics;

  /// No description provided for @scoreMovement.
  ///
  /// In en, this message translates to:
  /// **'Movement'**
  String get scoreMovement;

  /// No description provided for @scoreLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get scoreLight;

  /// No description provided for @scoreAirflow.
  ///
  /// In en, this message translates to:
  /// **'Airflow estimate'**
  String get scoreAirflow;

  /// No description provided for @scoreAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get scoreAppearance;

  /// No description provided for @scoreAlone.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value} of 100'**
  String scoreAlone(String name, int value);

  /// No description provided for @scoreAgainst.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value} of 100, now {now}'**
  String scoreAgainst(String name, int value, int now);

  /// No description provided for @scoreLegend.
  ///
  /// In en, this message translates to:
  /// **'The open mark shows the room as it is now.'**
  String get scoreLegend;

  /// No description provided for @better.
  ///
  /// In en, this message translates to:
  /// **'Better than now'**
  String get better;

  /// No description provided for @worse.
  ///
  /// In en, this message translates to:
  /// **'Worse than now'**
  String get worse;

  /// No description provided for @sameAsNow.
  ///
  /// In en, this message translates to:
  /// **'Everything stands as it does now.'**
  String get sameAsNow;

  /// No description provided for @spotWindow.
  ///
  /// In en, this message translates to:
  /// **'{item} next to a window: {change}'**
  String spotWindow(String item, String change);

  /// No description provided for @spotCorner.
  ///
  /// In en, this message translates to:
  /// **'{item} in a corner: {change}'**
  String spotCorner(String item, String change);

  /// No description provided for @spotWall.
  ///
  /// In en, this message translates to:
  /// **'{item} against a wall: {change}'**
  String spotWall(String item, String change);

  /// No description provided for @spotMiddle.
  ///
  /// In en, this message translates to:
  /// **'{item} away from the walls: {change}'**
  String spotMiddle(String item, String change);

  /// No description provided for @glareLess.
  ///
  /// In en, this message translates to:
  /// **'glare drops from {before} to {after} a day'**
  String glareLess(String before, String after);

  /// No description provided for @glareMore.
  ///
  /// In en, this message translates to:
  /// **'glare rises from {before} to {after} a day'**
  String glareMore(String before, String after);

  /// No description provided for @sideLightMore.
  ///
  /// In en, this message translates to:
  /// **'more light reaches the screen from the side'**
  String get sideLightMore;

  /// No description provided for @sideLightLess.
  ///
  /// In en, this message translates to:
  /// **'less light reaches the screen from the side'**
  String get sideLightLess;

  /// No description provided for @chairSpaceMore.
  ///
  /// In en, this message translates to:
  /// **'the space for the chair grows from {before} to {after}'**
  String chairSpaceMore(String before, String after);

  /// No description provided for @chairSpaceLess.
  ///
  /// In en, this message translates to:
  /// **'the space for the chair shrinks from {before} to {after}'**
  String chairSpaceLess(String before, String after);

  /// No description provided for @eyesToScreen.
  ///
  /// In en, this message translates to:
  /// **'eyes to screen changes from {before} to {after}'**
  String eyesToScreen(String before, String after);

  /// No description provided for @walkwayMore.
  ///
  /// In en, this message translates to:
  /// **'the narrowest way widens from {before} to {after}'**
  String walkwayMore(String before, String after);

  /// No description provided for @walkwayLess.
  ///
  /// In en, this message translates to:
  /// **'the narrowest way narrows from {before} to {after}'**
  String walkwayLess(String before, String after);

  /// No description provided for @openFloorMore.
  ///
  /// In en, this message translates to:
  /// **'the open floor grows from {before}% to {after}%'**
  String openFloorMore(int before, int after);

  /// No description provided for @openFloorLess.
  ///
  /// In en, this message translates to:
  /// **'the open floor shrinks from {before}% to {after}%'**
  String openFloorLess(int before, int after);

  /// No description provided for @daylightMore.
  ///
  /// In en, this message translates to:
  /// **'the desk gets more daylight'**
  String get daylightMore;

  /// No description provided for @daylightLess.
  ///
  /// In en, this message translates to:
  /// **'the desk gets less daylight'**
  String get daylightLess;

  /// No description provided for @airMore.
  ///
  /// In en, this message translates to:
  /// **'air should pass more freely between the openings (estimate)'**
  String get airMore;

  /// No description provided for @airLess.
  ///
  /// In en, this message translates to:
  /// **'air should pass less freely between the openings (estimate)'**
  String get airLess;

  /// No description provided for @viewMore.
  ///
  /// In en, this message translates to:
  /// **'you see further into the room from the door'**
  String get viewMore;

  /// No description provided for @viewLess.
  ///
  /// In en, this message translates to:
  /// **'you see less far into the room from the door'**
  String get viewLess;

  /// No description provided for @solvedProblems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Solves 1 problem of the room as it is now} other{Solves {count} problems of the room as it is now}}'**
  String solvedProblems(int count);

  /// No description provided for @problems.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get problems;

  /// No description provided for @brokenOverlap.
  ///
  /// In en, this message translates to:
  /// **'{item}: stands in something else'**
  String brokenOverlap(String item);

  /// No description provided for @brokenOutside.
  ///
  /// In en, this message translates to:
  /// **'{item}: reaches into a wall'**
  String brokenOutside(String item);

  /// No description provided for @brokenDoor.
  ///
  /// In en, this message translates to:
  /// **'{item}: blocks a door'**
  String brokenDoor(String item);

  /// No description provided for @brokenWindow.
  ///
  /// In en, this message translates to:
  /// **'{item}: covers a window'**
  String brokenWindow(String item);

  /// No description provided for @brokenWay.
  ///
  /// In en, this message translates to:
  /// **'{item}: no way wide enough leads there'**
  String brokenWay(String item);

  /// No description provided for @brokenTall.
  ///
  /// In en, this message translates to:
  /// **'{item}: taller than the room'**
  String brokenTall(String item);

  /// No description provided for @measureBeforeMoving.
  ///
  /// In en, this message translates to:
  /// **'Only just fits, so measure before you move: {items}'**
  String measureBeforeMoving(String items);

  /// No description provided for @glareNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Glare is not counted yet. Set the place and direction of the room in 3D.'**
  String get glareNotCounted;

  /// No description provided for @glareAveraged.
  ///
  /// In en, this message translates to:
  /// **'Glare is an average over a year of clear days.'**
  String get glareAveraged;

  /// No description provided for @useLayout.
  ///
  /// In en, this message translates to:
  /// **'Use this layout'**
  String get useLayout;

  /// No description provided for @keepLayout.
  ///
  /// In en, this message translates to:
  /// **'Keep for later'**
  String get keepLayout;

  /// No description provided for @layoutUsed.
  ///
  /// In en, this message translates to:
  /// **'The furniture was moved.'**
  String get layoutUsed;

  /// No description provided for @layoutKept.
  ///
  /// In en, this message translates to:
  /// **'Kept: {name}'**
  String layoutKept(String name);

  /// No description provided for @keepIt.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get keepIt;

  /// No description provided for @ownLayout.
  ///
  /// In en, this message translates to:
  /// **'My layout'**
  String get ownLayout;

  /// No description provided for @deleteLayout.
  ///
  /// In en, this message translates to:
  /// **'Delete layout'**
  String get deleteLayout;

  /// No description provided for @deleteLayoutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete the layout {name}?'**
  String deleteLayoutQuestion(String name);

  /// No description provided for @hoursOnly.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String hoursOnly(int hours);

  /// No description provided for @minutesOnly.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesOnly(int minutes);

  /// No description provided for @hoursAndMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String hoursAndMinutes(int hours, int minutes);

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Save or share'**
  String get export;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF plan'**
  String get exportPdf;

  /// No description provided for @exportPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get exportPicture;

  /// No description provided for @exportModel.
  ///
  /// In en, this message translates to:
  /// **'3D model'**
  String get exportModel;

  /// No description provided for @exportPdfHelp.
  ///
  /// In en, this message translates to:
  /// **'The plan at a scale of {scale}, and a list of all sizes. Print it at 100%.'**
  String exportPdfHelp(String scale);

  /// No description provided for @exportPictureHelp.
  ///
  /// In en, this message translates to:
  /// **'The plan as a PNG picture. Easy to send, but not to scale.'**
  String get exportPictureHelp;

  /// No description provided for @exportModelHelp.
  ///
  /// In en, this message translates to:
  /// **'The room and furniture in true size, as a GLB file for 3D programs.'**
  String get exportModelHelp;

  /// No description provided for @saveToPhone.
  ///
  /// In en, this message translates to:
  /// **'Save to phone'**
  String get saveToPhone;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @makingFile.
  ///
  /// In en, this message translates to:
  /// **'Making the file'**
  String get makingFile;

  /// No description provided for @fileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: {name}'**
  String fileSaved(String name);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be made or saved. Check that the phone has free space, then try again.'**
  String get exportFailed;

  /// No description provided for @exportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The file holds the sizes of your room. RoomTwin sends it nowhere by itself.'**
  String get exportPrivacy;

  /// No description provided for @planScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get planScale;

  /// No description provided for @planDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get planDate;

  /// No description provided for @printHint.
  ///
  /// In en, this message translates to:
  /// **'Print at 100%. The bar must be {length} long on paper.'**
  String printHint(String length);

  /// No description provided for @planNote.
  ///
  /// In en, this message translates to:
  /// **'For arranging furniture. Measure again before you build or cut anything.'**
  String get planNote;

  /// No description provided for @pageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String pageOf(int page, int count);

  /// No description provided for @widthByHeight.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height}'**
  String widthByHeight(String width, String height);

  /// No description provided for @aboveFloor.
  ///
  /// In en, this message translates to:
  /// **'{height} above the floor'**
  String aboveFloor(String height);

  /// No description provided for @saveView.
  ///
  /// In en, this message translates to:
  /// **'Save this view'**
  String get saveView;

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get move;

  /// No description provided for @moveDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get moveDone;

  /// No description provided for @moveStep.
  ///
  /// In en, this message translates to:
  /// **'Each press moves it {length}, and it clicks onto walls and furniture nearby.'**
  String moveStep(String length);

  /// No description provided for @moveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get moveLeft;

  /// No description provided for @moveRight.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get moveRight;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up on the plan'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down on the plan'**
  String get moveDown;

  /// No description provided for @moveAway.
  ///
  /// In en, this message translates to:
  /// **'Move away from you'**
  String get moveAway;

  /// No description provided for @moveCloser.
  ///
  /// In en, this message translates to:
  /// **'Move towards you'**
  String get moveCloser;

  /// No description provided for @viewLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn the view left'**
  String get viewLeft;

  /// No description provided for @viewRight.
  ///
  /// In en, this message translates to:
  /// **'Turn the view right'**
  String get viewRight;

  /// No description provided for @viewCloser.
  ///
  /// In en, this message translates to:
  /// **'Come closer'**
  String get viewCloser;

  /// No description provided for @viewFurther.
  ///
  /// In en, this message translates to:
  /// **'Go further away'**
  String get viewFurther;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get licences;

  /// No description provided for @startOver.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get startOver;

  /// No description provided for @hintNewStart.
  ///
  /// In en, this message translates to:
  /// **'The phone lost its place. Point back at the first corners, or start again.'**
  String get hintNewStart;

  /// No description provided for @hintRoomIsSafe.
  ///
  /// In en, this message translates to:
  /// **'The walls are measured and safe. The phone lost its place, so type the ceiling height, or point back at the corners.'**
  String get hintRoomIsSafe;

  /// No description provided for @tipEdges.
  ///
  /// In en, this message translates to:
  /// **'Keep edges, furniture or corners in the picture. Plain walls and ceilings make the phone lose its place.'**
  String get tipEdges;

  /// No description provided for @tryAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Try automatic scan'**
  String get tryAutomatic;

  /// No description provided for @assistant.
  ///
  /// In en, this message translates to:
  /// **'AI assistant'**
  String get assistant;

  /// No description provided for @assistantIsOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Everything in the app works without it.'**
  String get assistantIsOff;

  /// No description provided for @assistantIsOn.
  ///
  /// In en, this message translates to:
  /// **'On. It turns your wishes into layouts.'**
  String get assistantIsOn;

  /// No description provided for @assistantIntro.
  ///
  /// In en, this message translates to:
  /// **'Say in your own words what you would like, such as “cozy, with more floor space”. The AI turns that into settings. This phone still decides where everything stands.'**
  String get assistantIntro;

  /// No description provided for @sentTitle.
  ///
  /// In en, this message translates to:
  /// **'What leaves this phone'**
  String get sentTitle;

  /// No description provided for @sentWish.
  ///
  /// In en, this message translates to:
  /// **'The words you type'**
  String get sentWish;

  /// No description provided for @sentRoom.
  ///
  /// In en, this message translates to:
  /// **'The length and width of the room, and how many doors and windows it has'**
  String get sentRoom;

  /// No description provided for @sentItems.
  ///
  /// In en, this message translates to:
  /// **'The kind and size of each piece of furniture, whether it is locked, and whether it is at a window, at a wall, in a corner or in the middle'**
  String get sentItems;

  /// No description provided for @sentReasons.
  ///
  /// In en, this message translates to:
  /// **'When you ask for simple words: the reasons shown for that layout'**
  String get sentReasons;

  /// No description provided for @notSentTitle.
  ///
  /// In en, this message translates to:
  /// **'What never leaves it'**
  String get notSentTitle;

  /// No description provided for @notSentPictures.
  ///
  /// In en, this message translates to:
  /// **'Camera pictures and scans'**
  String get notSentPictures;

  /// No description provided for @notSentNames.
  ///
  /// In en, this message translates to:
  /// **'The names you gave to rooms and furniture'**
  String get notSentNames;

  /// No description provided for @notSentPlace.
  ///
  /// In en, this message translates to:
  /// **'Your place, and the direction of the room'**
  String get notSentPlace;

  /// No description provided for @whoGetsItTitle.
  ///
  /// In en, this message translates to:
  /// **'Who gets it'**
  String get whoGetsItTitle;

  /// No description provided for @whoGetsIt.
  ///
  /// In en, this message translates to:
  /// **'The server you enter below passes it on to Claude, an AI made by Anthropic. Anthropic keeps it for 30 days, and longer if a safety check flags it. Do not type anything private.'**
  String get whoGetsIt;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// No description provided for @accessCode.
  ///
  /// In en, this message translates to:
  /// **'Access code'**
  String get accessCode;

  /// No description provided for @serverHint.
  ///
  /// In en, this message translates to:
  /// **'Both come from whoever runs the RoomTwin server.'**
  String get serverHint;

  /// No description provided for @addressWrong.
  ///
  /// In en, this message translates to:
  /// **'Enter an address that starts with https://'**
  String get addressWrong;

  /// No description provided for @accessCodeMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the access code'**
  String get accessCodeMissing;

  /// No description provided for @agreeAndTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Agree and turn on'**
  String get agreeAndTurnOn;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @assistantOffline.
  ///
  /// In en, this message translates to:
  /// **'The server cannot be reached. Check the internet connection and the address.'**
  String get assistantOffline;

  /// No description provided for @assistantWrongCode.
  ///
  /// In en, this message translates to:
  /// **'The server does not accept this access code.'**
  String get assistantWrongCode;

  /// No description provided for @assistantNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'The server works, but the AI does not let it in. Whoever runs it needs to check its key.'**
  String get assistantNotSetUp;

  /// No description provided for @assistantBusy.
  ///
  /// In en, this message translates to:
  /// **'The AI is busy. Try again in a minute.'**
  String get assistantBusy;

  /// No description provided for @assistantTooMany.
  ///
  /// In en, this message translates to:
  /// **'That is as many questions as the server allows. Try again later.'**
  String get assistantTooMany;

  /// No description provided for @assistantRefused.
  ///
  /// In en, this message translates to:
  /// **'The AI did not answer this. Try other words.'**
  String get assistantRefused;

  /// No description provided for @assistantUnusable.
  ///
  /// In en, this message translates to:
  /// **'The AI gave an answer that cannot be used. Try again or use other words.'**
  String get assistantUnusable;

  /// No description provided for @wishLabel.
  ///
  /// In en, this message translates to:
  /// **'What would you like?'**
  String get wishLabel;

  /// No description provided for @wishExample.
  ///
  /// In en, this message translates to:
  /// **'Cozy, with more floor space'**
  String get wishExample;

  /// No description provided for @wishAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask the AI'**
  String get wishAsk;

  /// No description provided for @wishAsking.
  ///
  /// In en, this message translates to:
  /// **'The AI is reading your wish'**
  String get wishAsking;

  /// No description provided for @wishForget.
  ///
  /// In en, this message translates to:
  /// **'Forget this wish'**
  String get wishForget;

  /// No description provided for @seeWhatIsSent.
  ///
  /// In en, this message translates to:
  /// **'See what is sent'**
  String get seeWhatIsSent;

  /// No description provided for @understood.
  ///
  /// In en, this message translates to:
  /// **'What the AI understood'**
  String get understood;

  /// No description provided for @understoodNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing here changes the layouts.'**
  String get understoodNothing;

  /// No description provided for @countsMore.
  ///
  /// In en, this message translates to:
  /// **'Counts more: {names}'**
  String countsMore(String names);

  /// No description provided for @countsLess.
  ///
  /// In en, this message translates to:
  /// **'Counts less: {names}'**
  String countsLess(String names);

  /// No description provided for @wishStay.
  ///
  /// In en, this message translates to:
  /// **'{item} stays where it is'**
  String wishStay(String item);

  /// No description provided for @wishAtWindow.
  ///
  /// In en, this message translates to:
  /// **'{item} at a window'**
  String wishAtWindow(String item);

  /// No description provided for @wishAtCorner.
  ///
  /// In en, this message translates to:
  /// **'{item} in a corner'**
  String wishAtCorner(String item);

  /// No description provided for @wishAtWall.
  ///
  /// In en, this message translates to:
  /// **'{item} against a wall'**
  String wishAtWall(String item);

  /// No description provided for @wishAtMiddle.
  ///
  /// In en, this message translates to:
  /// **'{item} away from the walls'**
  String wishAtMiddle(String item);

  /// No description provided for @wishNotWindow.
  ///
  /// In en, this message translates to:
  /// **'{item} not at a window'**
  String wishNotWindow(String item);

  /// No description provided for @wishNotCorner.
  ///
  /// In en, this message translates to:
  /// **'{item} not in a corner'**
  String wishNotCorner(String item);

  /// No description provided for @wishNotWall.
  ///
  /// In en, this message translates to:
  /// **'{item} not against a wall'**
  String wishNotWall(String item);

  /// No description provided for @wishNotMiddle.
  ///
  /// In en, this message translates to:
  /// **'{item} not in the middle'**
  String wishNotMiddle(String item);

  /// No description provided for @wishNear.
  ///
  /// In en, this message translates to:
  /// **'{item} close to: {other}'**
  String wishNear(String item, String other);

  /// No description provided for @wishApart.
  ///
  /// In en, this message translates to:
  /// **'{item} well away from: {other}'**
  String wishApart(String item, String other);

  /// No description provided for @wishMissed.
  ///
  /// In en, this message translates to:
  /// **'{wish}. This layout does not manage it.'**
  String wishMissed(String wish);

  /// No description provided for @sayItSimply.
  ///
  /// In en, this message translates to:
  /// **'Say it in simple words'**
  String get sayItSimply;

  /// No description provided for @sayingItSimply.
  ///
  /// In en, this message translates to:
  /// **'The AI is writing'**
  String get sayingItSimply;

  /// No description provided for @writtenByAi.
  ///
  /// In en, this message translates to:
  /// **'Written by AI. The exact reasons are below.'**
  String get writtenByAi;

  /// No description provided for @problemWish.
  ///
  /// In en, this message translates to:
  /// **'These wishes do not match the furniture in this room.'**
  String get problemWish;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
