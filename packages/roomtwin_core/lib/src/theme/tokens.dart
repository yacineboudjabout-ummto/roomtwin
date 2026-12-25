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
  });

  static const light = RoomTwinTokens(
    background: Color(0xFFE6ECEB),
    sheet: Color(0xFFF7FAF9),
    ink: Color(0xFF1D2B2A),
    pencil: Color(0xFF53625F),
    action: Color(0xFF17594C),
    onAction: Color(0xFFF7FAF9),
    redline: Color(0xFFB3261E),
  );

  static const dark = RoomTwinTokens(
    background: Color(0xFF12312B),
    sheet: Color(0xFF1B4039),
    ink: Color(0xFFEDF4F1),
    pencil: Color(0xFFA9C0B9),
    action: Color(0xFF8FD6BF),
    onAction: Color(0xFF12312B),
    redline: Color(0xFFFFA79B),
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
