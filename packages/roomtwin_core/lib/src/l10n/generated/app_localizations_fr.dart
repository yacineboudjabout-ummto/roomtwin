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
      'Scannez votre pièce avec l’appareil photo, ou dessinez-la en saisissant ses dimensions.';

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

  @override
  String get scanRoom => 'Scanner une pièce';

  @override
  String get scanIntroTitle => 'Mesurez avec votre appareil photo';

  @override
  String get scanStep1 =>
      'Placez-vous dans la pièce et bougez lentement le téléphone pour qu’il trouve le sol.';

  @override
  String get scanStep2 =>
      'Placez-vous là où vous voyez les coins du sol. Mettez la croix sur chacun et marquez-le, puis revenez au premier. Si un meuble cache un coin, visez là où il doit être.';

  @override
  String get scanStep3 =>
      'Visez l’endroit où un mur touche le plafond pour mesurer la hauteur. Vous pouvez aussi la saisir.';

  @override
  String get scanAccuracy =>
      'Un scan est moins précis qu’un mètre ruban. Mesurer un mur ensuite corrige toute la pièce.';

  @override
  String get scanPrivacy =>
      'L’image de la caméra reste sur ce téléphone et n’est jamais enregistrée.';

  @override
  String get arNotice =>
      'Cette application fonctionne avec les services Google Play pour la RA (ARCore), fournis par Google LLC et régis par les Règles de confidentialité de Google.';

  @override
  String get googlePrivacyPolicy => 'Règles de confidentialité de Google';

  @override
  String get startScan => 'Commencer le scan';

  @override
  String get scanUnsupportedTitle =>
      'Ce téléphone ne peut pas scanner de pièce';

  @override
  String get scanUnsupportedBody =>
      'Il ne prend pas en charge la RA. Mesurez avec un mètre ruban et dessinez la pièce.';

  @override
  String get scanNeedsArTitle => 'Il manque un élément';

  @override
  String get scanNeedsArBody =>
      'Le scan a besoin des services Google Play pour la RA. Ils sont gratuits, sur Google Play.';

  @override
  String get install => 'Installer';

  @override
  String get cameraDeniedTitle => 'RoomTwin a besoin de l’appareil photo';

  @override
  String get cameraDeniedBody =>
      'Il trouve le sol et suit vos mouvements. Aucune image n’est enregistrée.';

  @override
  String get allowCamera => 'Autoriser l’appareil photo';

  @override
  String get cameraBlockedBody =>
      'L’appareil photo est désactivé pour RoomTwin. Activez-le dans les paramètres du téléphone, sous Autorisations.';

  @override
  String get openPhoneSettings => 'Ouvrir les paramètres';

  @override
  String get cameraBusyTitle => 'L’appareil photo est occupé';

  @override
  String get cameraBusyBody =>
      'Fermez les autres applications qui l’utilisent ou terminez votre appel, puis réessayez.';

  @override
  String get scanFailedTitle => 'Le scan s’est arrêté';

  @override
  String get scanFailedBody =>
      'L’appareil photo s’est arrêté et les coins marqués sont perdus. Vous pouvez recommencer.';

  @override
  String get hintMoveSlowly =>
      'Bougez lentement le téléphone de gauche à droite.';

  @override
  String get hintSlowDown => 'Ralentissez.';

  @override
  String get hintTooDark => 'Trop sombre. Allumez une lumière.';

  @override
  String get hintTooPlain =>
      'Visez quelque chose de plus détaillé, comme le bord du sol.';

  @override
  String get hintLost => 'Suivi perdu. Visez de nouveau l’endroit précédent.';

  @override
  String get hintFindFloor => 'Visez le sol et bougez lentement.';

  @override
  String get hintPointAtFloor => 'Visez un coin du sol.';

  @override
  String get hintStepCloser => 'Rapprochez-vous du coin.';

  @override
  String get hintHoldStill => 'Ne bougez plus.';

  @override
  String get hintMarkCorner =>
      'Placez la croix sur un coin du sol, puis marquez-le.';

  @override
  String get hintCloseRoom => 'C’est le premier coin. Fermez la pièce.';

  @override
  String get hintPointAtCeiling =>
      'Visez maintenant l’endroit où un mur touche le plafond.';

  @override
  String get hintAimAboveCorner => 'Visez l’arête entre un mur et le plafond.';

  @override
  String get hintMarkCeiling =>
      'Placez la croix là où le mur touche le plafond, puis marquez.';

  @override
  String get hintFinished => 'Tout est mesuré.';

  @override
  String get markCorner => 'Marquer le coin';

  @override
  String get closeRoom => 'Fermer la pièce';

  @override
  String get markCeiling => 'Marquer le plafond';

  @override
  String get typeHeight => 'Saisir la hauteur';

  @override
  String get refusedMoving =>
      'Le téléphone bougeait. Ne bougez plus et réessayez.';

  @override
  String get refusedTooFar =>
      'C’est trop loin pour bien mesurer. Rapprochez-vous.';

  @override
  String get refusedTooClose => 'Ce coin est déjà marqué.';

  @override
  String get refusedNoFloor =>
      'Le sol n’est pas encore trouvé. Visez-le et bougez lentement.';

  @override
  String get refusedNotOnFloor => 'Visez le sol pour marquer un coin.';

  @override
  String get refusedNotTracking =>
      'Le téléphone ne sait pas encore où il est. Bougez-le lentement.';

  @override
  String get scanHot =>
      'Votre téléphone chauffe. Terminez bientôt ou laissez-le refroidir.';

  @override
  String get scanMap => 'Plan des coins marqués';

  @override
  String get leaveScanTitle => 'Quitter le scan ?';

  @override
  String get leaveScanBody => 'Les coins marqués seront perdus.';

  @override
  String get keepScanning => 'Continuer';

  @override
  String get leave => 'Quitter';

  @override
  String cornersMarked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coins',
      one: '1 coin',
      zero: 'Aucun coin',
    );
    return '$_temp0';
  }

  @override
  String get measureOneWall => 'Mesurer un mur';

  @override
  String get measureOneWallHint =>
      'Cette pièce a été scannée. Mesurez un mur au mètre ruban pour la rendre plus précise.';

  @override
  String get wallChange => 'Que corriger';

  @override
  String get wholeRoom => 'Toute la pièce';

  @override
  String get onlyThisWall => 'Ce mur seulement';

  @override
  String calibrationFar(int percent, int number) {
    return 'C’est $percent % d’écart avec le scan. Vérifiez le mètre ruban et qu’il s’agit bien du mur $number. Enregistrez de nouveau pour l’utiliser.';
  }

  @override
  String measureWall(int number) {
    return 'Mesurer le mur $number';
  }

  @override
  String fitTightWall(int number) {
    return 'Mesurez le mur $number au mètre ruban pour en être sûr.';
  }

  @override
  String get problemNotEnoughSeen =>
      'La pièce n’a pas été assez vue. Marchez et montrez chaque mur au téléphone.';

  @override
  String get problemWallsNotClosed =>
      'Les murs ne forment pas encore une pièce fermée. Montrez le côté manquant.';

  @override
  String get autoLookAround =>
      'Marchez lentement et montrez chaque mur, jusqu’au plafond.';

  @override
  String get autoShowGuessed =>
      'Les murs en pointillés sont devinés. Montrez-les de plus près ou terminez.';

  @override
  String get autoComplete =>
      'Toute la pièce est trouvée. Vous pouvez terminer.';

  @override
  String get useThisRoom => 'Utiliser cette pièce';

  @override
  String get markCornersInstead => 'Marquer les coins à la place';

  @override
  String get lookingForRoom => 'Recherche de la pièce';

  @override
  String get guessedWall =>
      'La caméra n’a pas bien vu ce mur. Sa position est devinée.';

  @override
  String get wallIsRight => 'C’est juste';

  @override
  String get guessedWallsHint =>
      'Les murs en pointillés sont devinés. Touchez-en un pour le vérifier.';

  @override
  String get guessedMark => 'deviné';

  @override
  String get autoNoDepth =>
      'Aucune distance ne parvient encore. Continuez à bouger ou marquez les coins.';

  @override
  String get autoLookHigher =>
      'Visez plus haut, les murs au-dessus des meubles.';

  @override
  String get problemNoSuchPlace =>
      'Ce lieu n’existe pas. La latitude va de -90 à 90, la longitude de -180 à 180.';

  @override
  String get north => 'nord';

  @override
  String get northEast => 'nord-est';

  @override
  String get east => 'est';

  @override
  String get southEast => 'sud-est';

  @override
  String get south => 'sud';

  @override
  String get southWest => 'sud-ouest';

  @override
  String get west => 'ouest';

  @override
  String get northWest => 'nord-ouest';

  @override
  String get lightUnknownTitle => 'Voir la vraie lumière du soleil';

  @override
  String get lightUnknownBody =>
      'RoomTwin doit savoir où se trouve la pièce et comment elle est orientée.';

  @override
  String get setPlace => 'Indiquer le lieu';

  @override
  String get setDirection => 'Indiquer l’orientation';

  @override
  String get ownPlace => 'Lieu saisi';

  @override
  String planTopFaces(String direction) {
    return 'Haut du plan : $direction';
  }

  @override
  String sunAt(int degrees, String direction) {
    return 'Soleil à $degrees° de hauteur, $direction';
  }

  @override
  String get twilight => 'Crépuscule';

  @override
  String get sunIsDown => 'Le soleil est couché';

  @override
  String get morning => 'Matin';

  @override
  String get noon => 'Midi';

  @override
  String get evening => 'Soir';

  @override
  String get night => 'Nuit';

  @override
  String glareSun(String screen, String times) {
    return 'Soleil sur $screen : $times';
  }

  @override
  String glareReflection(String screen, String times) {
    return 'Une fenêtre se reflète dans $screen : $times';
  }

  @override
  String glareSunHere(String times) {
    return 'Soleil direct sur l’écran : $times';
  }

  @override
  String glareReflectionHere(String times) {
    return 'Une fenêtre se reflète dans l’écran : $times';
  }

  @override
  String fromTo(String from, String to) {
    return '$from à $to';
  }

  @override
  String get whereIsRoom => 'Où se trouve cette pièce ?';

  @override
  String get searchCity => 'Ville';

  @override
  String get cityHelp =>
      'Choisissez la ville la plus proche. RoomTwin n’utilise pas votre position.';

  @override
  String get noCity => 'Ville absente de la liste';

  @override
  String get typeCoordinates => 'Saisir des coordonnées';

  @override
  String get pickCity => 'Choisir une ville';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get coordinatesHelp =>
      'En degrés. Sud et ouest sont négatifs. Les heures suivent l’horloge du téléphone.';

  @override
  String get whichWay => 'Comment la pièce est-elle orientée ?';

  @override
  String get lookAtWall => 'Regardez ce mur bien en face';

  @override
  String get directionHelp =>
      'Réglez la direction de votre regard ou utilisez la boussole.';

  @override
  String get useCompass => 'Utiliser la boussole';

  @override
  String get holdDirection => 'Garder cette direction';

  @override
  String get compassHelp =>
      'Tenez le téléphone à plat, le haut vers le mur, loin du métal. La boussole se trompe souvent à l’intérieur : comparez avec une carte.';

  @override
  String get noCompass =>
      'Ce téléphone n’a pas de boussole. Réglez la direction à la main.';

  @override
  String get changeLight => 'Régler la lumière';

  @override
  String get lightOn => 'Allumée';

  @override
  String brightness(int lumens) {
    return 'Luminosité : $lumens lumens';
  }

  @override
  String warmth(int kelvin) {
    return 'Blanc : $kelvin K';
  }

  @override
  String get lightColor => 'Couleur';

  @override
  String get stripPlace => 'La coller';

  @override
  String get stripDesk => 'Derrière le bureau';

  @override
  String get stripScreen => 'Derrière l’écran';

  @override
  String get stripCeiling => 'Le long du plafond';

  @override
  String get noDeskOrScreen => 'Ajoutez d’abord un bureau ou un écran.';

  @override
  String get colorWhite => 'Blanc';

  @override
  String get colorRed => 'Rouge';

  @override
  String get colorOrange => 'Orange';

  @override
  String get colorGreen => 'Vert';

  @override
  String get colorTurquoise => 'Turquoise';

  @override
  String get colorBlue => 'Bleu';

  @override
  String get colorPurple => 'Violet';

  @override
  String get colorPink => 'Rose';

  @override
  String get lightWhen => 'Éclaire du crépuscule à l’aube';

  @override
  String get layouts => 'Aménagements';

  @override
  String get suggestLayouts => 'Proposer des aménagements';

  @override
  String get layoutNow => 'Actuel';

  @override
  String get focusBalanced => 'Équilibré';

  @override
  String get focusWork => 'Pour travailler';

  @override
  String get focusOpen => 'Espace libre';

  @override
  String get focusCalm => 'Aspect soigné';

  @override
  String get searchingLayouts => 'Essai de nombreux aménagements';

  @override
  String get stopSearch => 'Arrêter';

  @override
  String get searchStopped => 'La recherche a été arrêtée.';

  @override
  String get tryOthers => 'En essayer d’autres';

  @override
  String get fewLayouts =>
      'Aucun autre aménagement vraiment différent n’a été trouvé.';

  @override
  String get noLayoutTitle => 'Aucun aménagement trouvé';

  @override
  String obstacleOverlap(String item) {
    return 'Il ne restait pas de place pour cet élément : $item. Retirez un meuble ou déverrouillez-en un.';
  }

  @override
  String obstacleOutside(String item) {
    return 'Cet élément ne tient pas entre les murs : $item.';
  }

  @override
  String obstacleDoor(String item) {
    return 'Cet élément bloque une porte où qu’il soit : $item.';
  }

  @override
  String obstacleWindow(String item) {
    return 'Cet élément cache une fenêtre où qu’il soit : $item.';
  }

  @override
  String obstacleWay(String item) {
    return 'Aucun passage assez large ne menait à cet élément : $item. Retirez un meuble ou déverrouillez-en un.';
  }

  @override
  String obstacleTall(String item) {
    return 'Cet élément est plus haut que la pièce : $item.';
  }

  @override
  String get nothingToMove =>
      'Il n’y a rien à déplacer. Ajoutez des meubles ou déverrouillez-en.';

  @override
  String get scoreErgonomics => 'Ergonomie';

  @override
  String get scoreMovement => 'Circulation';

  @override
  String get scoreLight => 'Lumière';

  @override
  String get scoreAirflow => 'Aération (estimation)';

  @override
  String get scoreAppearance => 'Apparence';

  @override
  String scoreAlone(String name, int value) {
    return '$name : $value sur 100';
  }

  @override
  String scoreAgainst(String name, int value, int now) {
    return '$name : $value sur 100, actuellement $now';
  }

  @override
  String get scoreLegend => 'Le repère vide montre la pièce actuelle.';

  @override
  String get better => 'Mieux qu’actuellement';

  @override
  String get worse => 'Moins bien qu’actuellement';

  @override
  String get sameAsNow => 'Tout est placé comme actuellement.';

  @override
  String spotWindow(String item, String change) {
    return '$item près d’une fenêtre : $change';
  }

  @override
  String spotCorner(String item, String change) {
    return '$item dans un angle : $change';
  }

  @override
  String spotWall(String item, String change) {
    return '$item contre un mur : $change';
  }

  @override
  String spotMiddle(String item, String change) {
    return '$item loin des murs : $change';
  }

  @override
  String glareLess(String before, String after) {
    return 'les reflets passent de $before à $after par jour';
  }

  @override
  String glareMore(String before, String after) {
    return 'les reflets augmentent de $before à $after par jour';
  }

  @override
  String get sideLightMore =>
      'la lumière arrive davantage par le côté de l’écran';

  @override
  String get sideLightLess => 'la lumière arrive moins par le côté de l’écran';

  @override
  String chairSpaceMore(String before, String after) {
    return 'la place pour la chaise passe de $before à $after';
  }

  @override
  String chairSpaceLess(String before, String after) {
    return 'la place pour la chaise se réduit de $before à $after';
  }

  @override
  String eyesToScreen(String before, String after) {
    return 'la distance des yeux à l’écran passe de $before à $after';
  }

  @override
  String walkwayMore(String before, String after) {
    return 'le passage le plus étroit s’élargit de $before à $after';
  }

  @override
  String walkwayLess(String before, String after) {
    return 'le passage le plus étroit se réduit de $before à $after';
  }

  @override
  String openFloorMore(int before, int after) {
    return 'le sol dégagé passe de $before % à $after %';
  }

  @override
  String openFloorLess(int before, int after) {
    return 'le sol dégagé se réduit de $before % à $after %';
  }

  @override
  String get daylightMore => 'le bureau reçoit plus de lumière du jour';

  @override
  String get daylightLess => 'le bureau reçoit moins de lumière du jour';

  @override
  String get airMore =>
      'l’air devrait mieux circuler entre les ouvertures (estimation)';

  @override
  String get airLess =>
      'l’air devrait moins bien circuler entre les ouvertures (estimation)';

  @override
  String get viewMore => 'depuis la porte, la vue porte plus loin';

  @override
  String get viewLess => 'depuis la porte, la vue porte moins loin';

  @override
  String solvedProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Règle $count problèmes de la pièce actuelle',
      one: 'Règle 1 problème de la pièce actuelle',
    );
    return '$_temp0';
  }

  @override
  String get problems => 'Problèmes';

  @override
  String brokenOverlap(String item) {
    return '$item : occupe la place d’autre chose';
  }

  @override
  String brokenOutside(String item) {
    return '$item : dépasse dans un mur';
  }

  @override
  String brokenDoor(String item) {
    return '$item : bloque une porte';
  }

  @override
  String brokenWindow(String item) {
    return '$item : cache une fenêtre';
  }

  @override
  String brokenWay(String item) {
    return '$item : aucun passage assez large n’y mène';
  }

  @override
  String brokenTall(String item) {
    return '$item : plus haut que la pièce';
  }

  @override
  String measureBeforeMoving(String items) {
    return 'Tient de justesse, mesurez avant de déplacer : $items';
  }

  @override
  String get glareNotCounted =>
      'Les reflets ne sont pas encore pris en compte. Indiquez le lieu et l’orientation de la pièce en 3D.';

  @override
  String get glareAveraged =>
      'Les reflets sont une moyenne sur une année de jours clairs.';

  @override
  String get useLayout => 'Utiliser cet aménagement';

  @override
  String get keepLayout => 'Garder pour plus tard';

  @override
  String get layoutUsed => 'Les meubles ont été déplacés.';

  @override
  String layoutKept(String name) {
    return 'Gardé : $name';
  }

  @override
  String get keepIt => 'Le garder';

  @override
  String get ownLayout => 'Mon aménagement';

  @override
  String get deleteLayout => 'Supprimer l’aménagement';

  @override
  String deleteLayoutQuestion(String name) {
    return 'Supprimer l’aménagement $name ?';
  }

  @override
  String hoursOnly(int hours) {
    return '$hours h';
  }

  @override
  String minutesOnly(int minutes) {
    return '$minutes min';
  }

  @override
  String hoursAndMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get export => 'Enregistrer ou partager';

  @override
  String get exportPdf => 'Plan PDF';

  @override
  String get exportPicture => 'Image';

  @override
  String get exportModel => 'Modèle 3D';

  @override
  String exportPdfHelp(String scale) {
    return 'Le plan à l’échelle $scale, avec la liste de toutes les dimensions. Imprimez-le à 100 %.';
  }

  @override
  String get exportPictureHelp =>
      'Le plan en image PNG. Facile à envoyer, mais pas à l’échelle.';

  @override
  String get exportModelHelp =>
      'La pièce et les meubles en taille réelle, dans un fichier GLB pour logiciels 3D.';

  @override
  String get saveToPhone => 'Enregistrer sur le téléphone';

  @override
  String get share => 'Partager';

  @override
  String get makingFile => 'Création du fichier';

  @override
  String fileSaved(String name) {
    return 'Enregistré : $name';
  }

  @override
  String get exportFailed =>
      'Le fichier n’a pas pu être créé ou enregistré. Vérifiez l’espace libre du téléphone, puis réessayez.';

  @override
  String get exportPrivacy =>
      'Le fichier contient les dimensions de votre pièce. RoomTwin ne l’envoie nulle part de lui-même.';

  @override
  String get planScale => 'Échelle';

  @override
  String get planDate => 'Date';

  @override
  String printHint(String length) {
    return 'Imprimez à 100 %. La barre doit mesurer $length sur le papier.';
  }

  @override
  String get planNote =>
      'Pour disposer des meubles. Mesurez à nouveau avant de construire ou de couper.';

  @override
  String pageOf(int page, int count) {
    return 'Page $page sur $count';
  }

  @override
  String widthByHeight(String width, String height) {
    return '$width × $height';
  }

  @override
  String aboveFloor(String height) {
    return 'à $height du sol';
  }

  @override
  String get saveView => 'Enregistrer cette vue';

  @override
  String get move => 'Déplacer';

  @override
  String get moveDone => 'Terminé';

  @override
  String moveStep(String length) {
    return 'Chaque appui le déplace de $length, et il se cale contre les murs et meubles proches.';
  }

  @override
  String get moveLeft => 'Vers la gauche';

  @override
  String get moveRight => 'Vers la droite';

  @override
  String get moveUp => 'Vers le haut du plan';

  @override
  String get moveDown => 'Vers le bas du plan';

  @override
  String get moveAway => 'Éloigner de vous';

  @override
  String get moveCloser => 'Rapprocher de vous';

  @override
  String get viewLeft => 'Tourner la vue à gauche';

  @override
  String get viewRight => 'Tourner la vue à droite';

  @override
  String get viewCloser => 'Se rapprocher';

  @override
  String get viewFurther => 'S’éloigner';

  @override
  String get licences => 'Licences logicielles';

  @override
  String get startOver => 'Recommencer';

  @override
  String get hintNewStart =>
      'Le téléphone a perdu sa position. Visez à nouveau les premiers coins, ou recommencez.';

  @override
  String get hintRoomIsSafe =>
      'Les murs sont mesurés et gardés. Le téléphone a perdu sa position : saisissez la hauteur du plafond, ou visez à nouveau les coins.';

  @override
  String get tipEdges =>
      'Gardez des bords, des meubles ou des coins dans l’image. Les murs et plafonds unis font perdre sa position au téléphone.';

  @override
  String get tryAutomatic => 'Essayer le scan automatique';

  @override
  String get assistant => 'Assistant IA';

  @override
  String get assistantIsOff => 'Désactivé. Tout fonctionne sans lui.';

  @override
  String get assistantIsOn =>
      'Activé. Il transforme vos souhaits en aménagements.';

  @override
  String get assistantIntro =>
      'Dites avec vos mots ce que vous aimeriez, par exemple « chaleureux, avec plus d’espace au sol ». L’IA en fait des réglages. C’est toujours ce téléphone qui décide où va chaque chose.';

  @override
  String get sentTitle => 'Ce qui quitte ce téléphone';

  @override
  String get sentWish => 'Les mots que vous écrivez';

  @override
  String get sentRoom =>
      'La longueur et la largeur de la pièce, et le nombre de portes et de fenêtres';

  @override
  String get sentItems =>
      'Le type et la taille de chaque meuble, s’il est verrouillé, et s’il est près d’une fenêtre, contre un mur, dans un coin ou au milieu';

  @override
  String get sentReasons =>
      'Si vous demandez des mots simples : les raisons affichées pour cet aménagement';

  @override
  String get notSentTitle => 'Ce qui n’en sort jamais';

  @override
  String get notSentPictures => 'Les images de la caméra et les scans';

  @override
  String get notSentNames =>
      'Les noms que vous avez donnés aux pièces et aux meubles';

  @override
  String get notSentPlace => 'Votre ville et l’orientation de la pièce';

  @override
  String get whoGetsItTitle => 'Qui le reçoit';

  @override
  String get whoGetsIt =>
      'Le serveur indiqué ci-dessous le transmet à Claude, une IA d’Anthropic. Anthropic le garde 30 jours, et plus longtemps si un contrôle de sécurité le signale. N’écrivez rien de privé.';

  @override
  String get serverAddress => 'Adresse du serveur';

  @override
  String get accessCode => 'Code d’accès';

  @override
  String get serverHint =>
      'La personne qui gère le serveur RoomTwin vous donne les deux.';

  @override
  String get addressWrong => 'Entrez une adresse qui commence par https://';

  @override
  String get accessCodeMissing => 'Entrez le code d’accès';

  @override
  String get agreeAndTurnOn => 'Accepter et activer';

  @override
  String get turnOff => 'Désactiver';

  @override
  String get assistantOffline =>
      'Le serveur est injoignable. Vérifiez la connexion internet et l’adresse.';

  @override
  String get assistantWrongCode => 'Le serveur refuse ce code d’accès.';

  @override
  String get assistantNotSetUp =>
      'Le serveur fonctionne, mais l’IA le refuse. La personne qui le gère doit vérifier sa clé.';

  @override
  String get assistantBusy => 'L’IA est occupée. Réessayez dans une minute.';

  @override
  String get assistantTooMany =>
      'Le serveur n’accepte pas plus de questions. Réessayez plus tard.';

  @override
  String get assistantRefused =>
      'L’IA n’a pas répondu. Essayez avec d’autres mots.';

  @override
  String get assistantUnusable =>
      'La réponse de l’IA est inutilisable. Réessayez ou changez de mots.';

  @override
  String get wishLabel => 'Qu’aimeriez-vous ?';

  @override
  String get wishExample => 'Chaleureux, avec plus d’espace au sol';

  @override
  String get wishAsk => 'Demander à l’IA';

  @override
  String get wishAsking => 'L’IA lit votre souhait';

  @override
  String get wishForget => 'Oublier ce souhait';

  @override
  String get seeWhatIsSent => 'Voir ce qui est envoyé';

  @override
  String get understood => 'Ce que l’IA a compris';

  @override
  String get understoodNothing => 'Rien ici ne change les aménagements.';

  @override
  String countsMore(String names) {
    return 'Compte plus : $names';
  }

  @override
  String countsLess(String names) {
    return 'Compte moins : $names';
  }

  @override
  String wishStay(String item) {
    return '$item : ne bouge pas';
  }

  @override
  String wishAtWindow(String item) {
    return '$item : près d’une fenêtre';
  }

  @override
  String wishAtCorner(String item) {
    return '$item : dans un coin';
  }

  @override
  String wishAtWall(String item) {
    return '$item : contre un mur';
  }

  @override
  String wishAtMiddle(String item) {
    return '$item : loin des murs';
  }

  @override
  String wishNotWindow(String item) {
    return '$item : pas près d’une fenêtre';
  }

  @override
  String wishNotCorner(String item) {
    return '$item : pas dans un coin';
  }

  @override
  String wishNotWall(String item) {
    return '$item : pas contre un mur';
  }

  @override
  String wishNotMiddle(String item) {
    return '$item : pas au milieu';
  }

  @override
  String wishNear(String item, String other) {
    return '$item : tout près de : $other';
  }

  @override
  String wishApart(String item, String other) {
    return '$item : loin de : $other';
  }

  @override
  String wishMissed(String wish) {
    return '$wish. Cet aménagement n’y arrive pas.';
  }

  @override
  String get sayItSimply => 'Le dire simplement';

  @override
  String get sayingItSimply => 'L’IA écrit';

  @override
  String get writtenByAi =>
      'Écrit par l’IA. Les raisons exactes sont ci-dessous.';

  @override
  String get problemWish =>
      'Ces souhaits ne correspondent pas aux meubles de cette pièce.';
}
