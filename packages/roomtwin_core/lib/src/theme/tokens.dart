import 'package:material_ui/material_ui.dart';

/// The colours of a blueprint: bright paper by day, the real thing by night.
/// See docs/decisions/0016.
@immutable
class RoomTwinTokens extends ThemeExtension<RoomTwinTokens> {
  const RoomTwinTokens({
    required this.background,
    required this.sheet,
    required this.ink,
    required this.pencil,
    required this.action,
    required this.onAction,
    required this.actionSoft,
    required this.redline,
    required this.sceneBackground,
    required this.sceneWall,
    required this.sceneFloor,
    required this.itemFrame,
    required this.itemSurface,
    required this.itemSoft,
    required this.itemScreen,
    required this.itemLeaf,
    required this.itemGlow,
  });

  static const light = RoomTwinTokens(
    background: Color(0xFFEEF2FC),
    sheet: Color(0xFFFFFFFF),
    ink: Color(0xFF16213F),
    pencil: Color(0xFF56617F),
    action: Color(0xFF2B46D6),
    onAction: Color(0xFFFFFFFF),
    actionSoft: Color(0xFFDEE5FF),
    redline: Color(0xFFBE2338),
    sceneBackground: Color(0xFFBFD0F7),
    sceneWall: Color(0xFFFFFDF8),
    sceneFloor: Color(0xFFC99C68),
    itemFrame: Color(0xFF3E4A66),
    itemSurface: Color(0xFFE0B27C),
    itemSoft: Color(0xFF8E9CF0),
    itemScreen: Color(0xFF16213F),
    itemLeaf: Color(0xFF3FA66B),
    itemGlow: Color(0xFFFFE6A3),
  );

  /// For files and paper: the light colours on white, which saves ink.
  static const paper = RoomTwinTokens(
    background: Color(0xFFFFFFFF),
    sheet: Color(0xFFFFFFFF),
    ink: Color(0xFF16213F),
    pencil: Color(0xFF56617F),
    action: Color(0xFF2B46D6),
    onAction: Color(0xFFFFFFFF),
    actionSoft: Color(0xFFDEE5FF),
    redline: Color(0xFFBE2338),
    sceneBackground: Color(0xFFBFD0F7),
    sceneWall: Color(0xFFFFFDF8),
    sceneFloor: Color(0xFFC99C68),
    itemFrame: Color(0xFF3E4A66),
    itemSurface: Color(0xFFE0B27C),
    itemSoft: Color(0xFF8E9CF0),
    itemScreen: Color(0xFF16213F),
    itemLeaf: Color(0xFF3FA66B),
    itemGlow: Color(0xFFFFE6A3),
  );

  static const dark = RoomTwinTokens(
    background: Color(0xFF101B4B),
    sheet: Color(0xFF1B2A6B),
    ink: Color(0xFFF3F6FF),
    pencil: Color(0xFFB4C0EC),
    action: Color(0xFFA9BCFF),
    onAction: Color(0xFF101B4B),
    actionSoft: Color(0xFF2C3E8E),
    redline: Color(0xFFFFA3A8),
    sceneBackground: Color(0xFF101B4B),
    sceneWall: Color(0xFF7F92DE),
    sceneFloor: Color(0xFFC99C68),
    itemFrame: Color(0xFFA3AFD6),
    itemSurface: Color(0xFFD9AC76),
    itemSoft: Color(0xFFA3AFFF),
    itemScreen: Color(0xFF0A1130),
    itemLeaf: Color(0xFF5CC48A),
    itemGlow: Color(0xFFFFE9B0),
  );

  /// Behind the room.
  final Color background;

  /// Docks and dialogs.
  final Color sheet;
  final Color ink;
  final Color pencil;
  final Color action;
  final Color onAction;

  /// Behind buttons and signs that are less important.
  final Color actionSoft;
  final Color redline;

  /// The 3D room. Shading darkens these, so they are stronger than the flat
  /// colours around them.
  final Color sceneBackground;
  final Color sceneWall;
  final Color sceneFloor;

  /// Furniture: metal, wood, fabric, displays, plants and light.
  final Color itemFrame;
  final Color itemSurface;
  final Color itemSoft;
  final Color itemScreen;
  final Color itemLeaf;
  final Color itemGlow;

  /// Measurement uncertainty, and nothing else. Always a fill, never text.
  Color get tape => const Color(0xFFFFCB3D);
  Color get onTape => const Color(0xFF16213F);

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
      actionSoft: mix(actionSoft, other.actionSoft),
      redline: mix(redline, other.redline),
      sceneBackground: mix(sceneBackground, other.sceneBackground),
      sceneWall: mix(sceneWall, other.sceneWall),
      sceneFloor: mix(sceneFloor, other.sceneFloor),
      itemFrame: mix(itemFrame, other.itemFrame),
      itemSurface: mix(itemSurface, other.itemSurface),
      itemSoft: mix(itemSoft, other.itemSoft),
      itemScreen: mix(itemScreen, other.itemScreen),
      itemLeaf: mix(itemLeaf, other.itemLeaf),
      itemGlow: mix(itemGlow, other.itemGlow),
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
