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
  /// **'Open the sample room to see how measurements and their margins look.'**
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
