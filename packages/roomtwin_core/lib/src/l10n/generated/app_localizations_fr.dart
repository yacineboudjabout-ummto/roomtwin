// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'RoomTwin';

  @override
  String get roomsTitle => 'Pièces';

  @override
  String get roomsEmptyTitle => 'Aucune pièce';

  @override
  String get roomsEmptyBody =>
      'Ouvrez la pièce exemple pour voir les mesures et leur marge.';

  @override
  String get openSample => 'Ouvrir la pièce exemple';

  @override
  String get sampleRoomName => 'Chambre exemple';

  @override
  String get sampleBadge => 'Exemple';

  @override
  String get loadFailed => 'Vos pièces n’ont pas pu être chargées.';

  @override
  String get saveFailed =>
      'La modification n’a pas pu être enregistrée. Réessayez.';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get settings => 'Réglages';

  @override
  String get floorArea => 'Surface au sol';

  @override
  String get ceilingHeight => 'Hauteur sous plafond';

  @override
  String get walls => 'Murs';

  @override
  String wallNumber(int number) {
    return 'Mur $number';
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
    return '$value po';
  }

  @override
  String marginIn(String value) {
    return '±$value po';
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
    return '$value pi²';
  }

  @override
  String marginFt2(String value) {
    return '±$value pi²';
  }

  @override
  String get marginMeaning =>
      'L’étiquette jaune indique l’écart possible de chaque mesure.';

  @override
  String get deleteRoom => 'Supprimer la pièce';

  @override
  String deleteRoomQuestion(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get deleteRoomBody =>
      'La pièce et ses aménagements seront effacés de ce téléphone. C’est définitif.';

  @override
  String get keepRoom => 'La garder';

  @override
  String get roomMissing => 'Cette pièce n’existe plus.';

  @override
  String get backToRooms => 'Retour aux pièces';

  @override
  String get problemTooFewCorners =>
      'Cette pièce a moins de trois coins, elle ne peut pas être mesurée.';

  @override
  String get problemNotFinite =>
      'Un coin n’a pas de position valide. Mesurez à nouveau la pièce.';

  @override
  String get problemNoArea =>
      'Ces coins sont alignés, il n’y a pas de sol à mesurer.';

  @override
  String get problemUncertainty =>
      'La précision de cette pièce est inconnue. Mesurez-la à nouveau.';

  @override
  String get language => 'Langue';

  @override
  String get units => 'Unités';

  @override
  String get appearance => 'Apparence';

  @override
  String get sameAsPhone => 'Comme le téléphone';

  @override
  String get centimetres => 'Centimètres';

  @override
  String get inches => 'Pouces';

  @override
  String get light => 'Clair';

  @override
  String get dark => 'Sombre';

  @override
  String get startupFailedTitle => 'RoomTwin n’a pas pu démarrer';

  @override
  String get startupFailedBody =>
      'Une partie de l’application n’a pas été chargée. Réinstallez RoomTwin. Si cela ne suffit pas, signalez ce message :';
}
