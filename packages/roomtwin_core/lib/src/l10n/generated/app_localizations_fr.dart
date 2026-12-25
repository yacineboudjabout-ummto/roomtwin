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
      'Dessinez votre pièce en saisissant ses dimensions, ou ouvrez l’exemple pour découvrir.';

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

  @override
  String get drawRoom => 'Dessiner une pièce';

  @override
  String get newRoom => 'Nouvelle pièce';

  @override
  String get createRoom => 'Créer la pièce';

  @override
  String get defaultRoomName => 'Ma pièce';

  @override
  String get roomName => 'Nom';

  @override
  String get shape => 'Forme';

  @override
  String get shapeRectangle => 'Rectangulaire';

  @override
  String get shapeL => 'En L';

  @override
  String get roomWidth => 'Largeur';

  @override
  String get roomDepth => 'Profondeur';

  @override
  String get cutWidth => 'Largeur du coin manquant';

  @override
  String get cutDepth => 'Profondeur du coin manquant';

  @override
  String get previewEmpty => 'Votre plan apparaît ici pendant la saisie.';

  @override
  String get unitCm => 'cm';

  @override
  String get unitIn => 'po';

  @override
  String get typeCm => 'Saisissez un nombre, par exemple 420.';

  @override
  String get typeIn => 'Saisissez une longueur, par exemple 165 1/2.';

  @override
  String get viewPlan => 'Plan';

  @override
  String get view3d => '3D';

  @override
  String get viewList => 'Liste';

  @override
  String get undo => 'Annuler';

  @override
  String get redo => 'Rétablir';

  @override
  String get more => 'Plus';

  @override
  String get rename => 'Renommer';

  @override
  String get save => 'Enregistrer';

  @override
  String get planHint =>
      'Touchez un mur pour saisir sa longueur. Faites glisser un coin pour le déplacer.';

  @override
  String get planDescription =>
      'Plan de la pièce. La liste contient les mêmes mesures sous forme de texte.';

  @override
  String get sceneDescription =>
      'Vue 3D de la pièce. Faites glisser pour tourner autour, pincez pour vous rapprocher.';

  @override
  String get sceneHint =>
      'Faites glisser pour tourner autour. Deux doigts pour déplacer et zoomer.';

  @override
  String get sceneFailed => 'La vue 3D n’a pas pu démarrer.';

  @override
  String get typeLength => 'Saisir la longueur';

  @override
  String wallLength(int number) {
    return 'Longueur du mur $number';
  }

  @override
  String get addOpening => 'Ajouter une ouverture';

  @override
  String get addCorner => 'Ajouter un coin';

  @override
  String get removeCorner => 'Supprimer le coin';

  @override
  String cornerNumber(int number) {
    return 'Coin $number';
  }

  @override
  String get change => 'Modifier';

  @override
  String get remove => 'Supprimer';

  @override
  String get openings => 'Portes et fenêtres';

  @override
  String get door => 'Porte';

  @override
  String get window => 'Fenêtre';

  @override
  String get passage => 'Passage';

  @override
  String get openingWidth => 'Largeur de l’ouverture';

  @override
  String get openingHeight => 'Hauteur de l’ouverture';

  @override
  String get openingSill => 'Hauteur depuis le sol';

  @override
  String get openingOffset => 'Depuis l’extrémité gauche';

  @override
  String get openingOffsetHelp => 'Vu de l’intérieur de la pièce, face au mur.';

  @override
  String get hinge => 'Charnière';

  @override
  String get hingeLeft => 'À gauche';

  @override
  String get hingeRight => 'À droite';

  @override
  String get opens => 'S’ouvre';

  @override
  String get opensInward => 'Vers l’intérieur';

  @override
  String get opensOutward => 'Vers l’extérieur';

  @override
  String get problemWallTooShort =>
      'Un mur fait moins de 10 cm. Vérifiez le nombre et l’unité.';

  @override
  String get problemWallTooLong =>
      'Un mur fait plus de 50 m. Vérifiez le nombre et l’unité.';

  @override
  String get problemWallsCross => 'Ces murs se croiseraient.';

  @override
  String get problemCeiling =>
      'Le plafond doit être entre 1,5 m et 10 m. Vérifiez le nombre et l’unité.';

  @override
  String get problemOpeningOutsideWall =>
      'Une porte ou une fenêtre ne tient pas sur son mur.';

  @override
  String get problemOpeningTooTall =>
      'Une porte ou une fenêtre dépasse le plafond.';

  @override
  String get problemOpeningsOverlap => 'Deux ouvertures sont au même endroit.';

  @override
  String get problemCornerHoldsOpening =>
      'Une porte ou une fenêtre gêne. Déplacez-la d’abord.';

  @override
  String get problemNoSuchPart => 'Cette partie de la pièce n’existe plus.';
}
