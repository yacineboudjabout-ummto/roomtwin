import 'package:material_ui/material_ui.dart';

/// The colours of the drafting table. See docs/decisions/0004.
@immutable
class RoomTwinTokens extends ThemeExtension<RoomTwinTokens> {
  const RoomTwinTokens({
    required this.background,
    required this.sheet,
    required this.ink,
    required this.pencil,
    required this.action,
    required this.onAction,
    required this.redline,
    required this.sceneBackground,
    required this.sceneWall,
    required this.sceneFloor,
  });

  static const light = RoomTwinTokens(
    background: Color(0xFFE6ECEB),
    sheet: Color(0xFFF7FAF9),
    ink: Color(0xFF1D2B2A),
    pencil: Color(0xFF53625F),
    action: Color(0xFF17594C),
    onAction: Color(0xFFF7FAF9),
    redline: Color(0xFFB3261E),
    sceneBackground: Color(0xFFC6D1CE),
    sceneWall: Color(0xFFFFFFFF),
    sceneFloor: Color(0xFFA3B3AE),
  );

  static const dark = RoomTwinTokens(
    background: Color(0xFF12312B),
    sheet: Color(0xFF1B4039),
    ink: Color(0xFFEDF4F1),
    pencil: Color(0xFFA9C0B9),
    action: Color(0xFF8FD6BF),
    onAction: Color(0xFF12312B),
    redline: Color(0xFFFFA79B),
    sceneBackground: Color(0xFF12312B),
    sceneWall: Color(0xFF5E9385),
    sceneFloor: Color(0xFF7DAA9D),
  );

  /// Behind the room.
  final Color background;

  /// Docks and dialogs.
  final Color sheet;
  final Color ink;
  final Color pencil;
  final Color action;
  final Color onAction;
  final Color redline;

  /// The 3D room. Shading darkens these, so they are stronger than the flat
  /// colours around them.
  final Color sceneBackground;
  final Color sceneWall;
  final Color sceneFloor;

  /// Measurement uncertainty, and nothing else. Always a fill, never text.
  Color get tape => const Color(0xFFF3C433);
  Color get onTape => const Color(0xFF1D2B2A);

  static RoomTwinTokens of(BuildContext context) =>
      Theme.of(context).extension<RoomTwinTokens>()!;

  @override
  RoomTwinTokens copyWith() => this;

  @override
  RoomTwinTokens lerp(RoomTwinTokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return RoomTwinTokens(
      background: mix(background, other.background),
      sheet: mix(sheet, other.sheet),
      ink: mix(ink, other.ink),
      pencil: mix(pencil, other.pencil),
      action: mix(action, other.action),
      onAction: mix(onAction, other.onAction),
      redline: mix(redline, other.redline),
      sceneBackground: mix(sceneBackground, other.sceneBackground),
      sceneWall: mix(sceneWall, other.sceneWall),
      sceneFloor: mix(sceneFloor, other.sceneFloor),
    );
  }
}

/// Steps of the spacing scale, in logical pixels.
abstract final class Gap {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 40;
  static const double huge = 56;
}
