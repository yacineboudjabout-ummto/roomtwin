import '../../engine/scan_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../widgets/problem_text.dart';
import 'scan_controller.dart';

String hintText(AppLocalizations l10n, ScanHint hint) => switch (hint) {
  ScanHint.moveSlowly => l10n.hintMoveSlowly,
  ScanHint.slowDown => l10n.hintSlowDown,
  ScanHint.tooDark => l10n.hintTooDark,
  ScanHint.tooPlain => l10n.hintTooPlain,
  ScanHint.lost => l10n.hintLost,
  ScanHint.findFloor => l10n.hintFindFloor,
  ScanHint.pointAtFloor => l10n.hintPointAtFloor,
  ScanHint.stepCloser => l10n.hintStepCloser,
  ScanHint.holdStill => l10n.hintHoldStill,
  ScanHint.markCorner => l10n.hintMarkCorner,
  ScanHint.closeRoom => l10n.hintCloseRoom,
  ScanHint.pointAtCeiling => l10n.hintPointAtCeiling,
  ScanHint.aimAboveCorner => l10n.hintAimAboveCorner,
  ScanHint.markCeiling => l10n.hintMarkCeiling,
  ScanHint.finished => l10n.hintFinished,
};

/// What to do while the phone finds the walls. Trouble with the camera comes
/// first.
String autoHintText(
  AppLocalizations l10n,
  ScanHint? hint,
  FoundRoom? found, {
  required bool isDepthMissing,
  required bool isTooLow,
}) => switch (hint) {
  null ||
  ScanHint.moveSlowly ||
  ScanHint.slowDown ||
  ScanHint.tooDark ||
  ScanHint.tooPlain ||
  ScanHint.lost ||
  ScanHint.findFloor => hintText(l10n, hint ?? ScanHint.moveSlowly),
  _ when found == null && isDepthMissing => l10n.autoNoDepth,
  _ when found == null && isTooLow => l10n.autoLookHigher,
  _ when found == null => l10n.autoLookAround,
  _ when found.walls.any((wall) => wall.guessed) => l10n.autoShowGuessed,
  _ => l10n.autoComplete,
};

String scanProblemText(AppLocalizations l10n, ScanProblem problem) {
  final room = problem.room;
  if (room != null) return problemText(l10n, room);
  return switch (problem.refusal) {
    ScanRefusal.moving => l10n.refusedMoving,
    ScanRefusal.tooFar => l10n.refusedTooFar,
    ScanRefusal.tooClose => l10n.refusedTooClose,
    ScanRefusal.noFloor => l10n.refusedNoFloor,
    ScanRefusal.notOnFloor => l10n.refusedNotOnFloor,
    ScanRefusal.notAboveCorner => l10n.hintAimAboveCorner,
    ScanRefusal.finished => l10n.hintFinished,
    // The engine names what is wrong with a room, so the last two never meet.
    ScanRefusal.notTracking ||
    ScanRefusal.notARoom ||
    null => l10n.refusedNotTracking,
  };
}
