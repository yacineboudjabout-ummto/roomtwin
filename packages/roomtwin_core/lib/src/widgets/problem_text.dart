import '../engine/room_engine.dart';
import '../l10n/generated/app_localizations.dart';

/// Tells the user what is wrong with a room, and what to do about it.
String problemText(AppLocalizations l10n, EngineProblem problem) =>
    switch (problem) {
      EngineProblem.tooFewCorners => l10n.problemTooFewCorners,
      EngineProblem.notFinite => l10n.problemNotFinite,
      EngineProblem.noArea => l10n.problemNoArea,
      EngineProblem.invalidUncertainty => l10n.problemUncertainty,
      EngineProblem.wallTooShort => l10n.problemWallTooShort,
      EngineProblem.wallTooLong => l10n.problemWallTooLong,
      EngineProblem.wallsCross => l10n.problemWallsCross,
      EngineProblem.ceilingOutOfRange => l10n.problemCeiling,
      EngineProblem.openingOutsideWall => l10n.problemOpeningOutsideWall,
      EngineProblem.openingTooTall => l10n.problemOpeningTooTall,
      EngineProblem.openingsOverlap => l10n.problemOpeningsOverlap,
      EngineProblem.cornerHoldsOpening => l10n.problemCornerHoldsOpening,
      EngineProblem.noSuchPart => l10n.problemNoSuchPart,
      EngineProblem.itemSizeOutOfRange => l10n.problemItemSize,
      EngineProblem.scanUnfinished => l10n.problemScanUnfinished,
      EngineProblem.notEnoughSeen => l10n.problemNotEnoughSeen,
      EngineProblem.lookHigher => l10n.autoLookHigher,
      EngineProblem.noSuchPlace => l10n.problemNoSuchPlace,
      EngineProblem.wallsNotClosed => l10n.problemWallsNotClosed,
      EngineProblem.wrongWish => l10n.problemWish,
    };
