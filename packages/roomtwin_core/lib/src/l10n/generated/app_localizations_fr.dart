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

  @override
  String get itemDesk => 'Bureau';

  @override
  String get itemDeskSmall => 'Petit bureau';

  @override
  String get itemDeskStanding => 'Bureau assis-debout';

  @override
  String get itemDeskCornerLeft => 'Bureau d’angle, à gauche';

  @override
  String get itemDeskCornerRight => 'Bureau d’angle, à droite';

  @override
  String get itemChairOffice => 'Chaise de bureau';

  @override
  String get itemChairDining => 'Chaise';

  @override
  String get itemStool => 'Tabouret';

  @override
  String get itemArmchair => 'Fauteuil';

  @override
  String get itemSofa2 => 'Canapé 2 places';

  @override
  String get itemSofa3 => 'Canapé 3 places';

  @override
  String get itemTableDining => 'Table à manger';

  @override
  String get itemTableRound => 'Table ronde';

  @override
  String get itemTableCoffee => 'Table basse';

  @override
  String get itemMonitor24 => 'Écran 24 pouces';

  @override
  String get itemMonitor27 => 'Écran 27 pouces';

  @override
  String get itemMonitor32 => 'Écran 32 pouces';

  @override
  String get itemMonitor34Wide => 'Écran large 34 pouces';

  @override
  String get itemMonitor49Wide => 'Écran large 49 pouces';

  @override
  String get itemMonitor27Arm => 'Écran 27 pouces sur bras';

  @override
  String get itemPcTower => 'Tour PC';

  @override
  String get itemLaptop => 'Ordinateur portable';

  @override
  String get itemSpeaker => 'Enceinte';

  @override
  String get itemBedSingle => 'Lit simple';

  @override
  String get itemBedDouble => 'Lit double';

  @override
  String get itemWardrobe => 'Armoire';

  @override
  String get itemBookcase => 'Bibliothèque';

  @override
  String get itemShelfWall => 'Étagère murale';

  @override
  String get itemDrawers => 'Caisson à tiroirs';

  @override
  String get itemTvStand => 'Meuble TV';

  @override
  String get itemRug => 'Tapis';

  @override
  String get itemPlantFloor => 'Grande plante';

  @override
  String get itemPlantSmall => 'Petite plante';

  @override
  String get itemLampFloor => 'Lampadaire';

  @override
  String get itemLampDesk => 'Lampe de bureau';

  @override
  String get itemLedStrip => 'Ruban LED';

  @override
  String get itemCustom => 'Objet';

  @override
  String get categoryWork => 'Bureaux';

  @override
  String get categorySeating => 'Sièges';

  @override
  String get categoryTables => 'Tables';

  @override
  String get categoryScreens => 'Écrans et matériel';

  @override
  String get categoryBedroom => 'Lits';

  @override
  String get categoryStorage => 'Rangement';

  @override
  String get categoryDecor => 'Déco et lumière';

  @override
  String get addItem => 'Ajouter un meuble';

  @override
  String get customItem => 'Vos dimensions';

  @override
  String get customItemHint =>
      'Saisissez la largeur, la profondeur et la hauteur.';

  @override
  String get itemWidth => 'Largeur de l’objet';

  @override
  String get itemDepth => 'Profondeur de l’objet';

  @override
  String get itemHeight => 'Hauteur de l’objet';

  @override
  String get itemRaised => 'Hauteur depuis le sol';

  @override
  String get screenDiagonal => 'Diagonale de l’écran';

  @override
  String get typeDiagonal => 'Saisissez un nombre de pouces, par exemple 27.';

  @override
  String get add => 'Ajouter';

  @override
  String get editSize => 'Modifier';

  @override
  String get rotate => 'Pivoter';

  @override
  String get lock => 'Verrouiller';

  @override
  String get unlock => 'Déverrouiller';

  @override
  String get duplicate => 'Dupliquer';

  @override
  String get furniture => 'Mobilier';

  @override
  String spare(String length) {
    return '$length de marge';
  }

  @override
  String get spareNothing => 'aucune marge';

  @override
  String tooWide(String length) {
    return '$length de trop en largeur';
  }

  @override
  String tooDeep(String length) {
    return '$length de trop en profondeur';
  }

  @override
  String tooTall(String length) {
    return '$length de trop en hauteur';
  }

  @override
  String fitYes(String detail) {
    return 'Rentre avec $detail';
  }

  @override
  String fitTight(String detail) {
    return 'Juste : $detail';
  }

  @override
  String fitNo(String detail) {
    return 'Ne rentre pas : $detail';
  }

  @override
  String get fitTightHelp => 'Mesurez cet espace au mètre pour en être sûr.';

  @override
  String overlapsWall(String length) {
    return 'Dans le mur de $length. Déplacez-le.';
  }

  @override
  String overlapsItem(String name, String length) {
    return 'Au même endroit que $name. Déplacez-le de $length.';
  }

  @override
  String get blocksDoor =>
      'Une porte ne peut pas s’ouvrir ou n’est plus accessible.';

  @override
  String coversWindow(String length) {
    return 'Cache $length d’une fenêtre.';
  }

  @override
  String sticksOut(String length) {
    return 'Dépasse de $length de son support.';
  }

  @override
  String deliveryYes(String length) {
    return 'Passe la porte avec $length de marge.';
  }

  @override
  String deliveryTilted(String length) {
    return 'Passe la porte en l’inclinant, $length de marge.';
  }

  @override
  String get deliveryTight =>
      'Passera peut-être la porte. Trop juste pour le dire.';

  @override
  String deliveryNo(String length) {
    return 'Trop grand pour la porte de $length.';
  }

  @override
  String get deliveryNoDoor => 'Ajoutez la porte pour savoir s’il peut entrer.';

  @override
  String get deliveryEstimate =>
      'Estimation pour une boîte de cette taille. Couloirs et escaliers non vérifiés.';

  @override
  String noPlace(String name) {
    return 'Pas de place libre pour $name. Il est au milieu pour l’instant.';
  }

  @override
  String get problemItemSize =>
      'Cette taille est impossible. Vérifiez le nombre et l’unité.';

  @override
  String get problemScanUnfinished =>
      'Le relevé n’est pas terminé. Marquez chaque coin et le plafond.';

  @override
  String sizeOf(String width, String depth, String height) {
    return '$width × $depth × $height';
  }
}
