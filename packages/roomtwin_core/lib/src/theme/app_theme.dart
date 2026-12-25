import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

const _font = 'packages/roomtwin_core/Cairo';

/// Cairo is a variable font, so the weight axis is set as well.
TextStyle _text(double size, FontWeight weight, Color color, double height) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
      height: height,
      letterSpacing: 0,
    );

ThemeData roomTwinTheme(RoomTwinTokens t, Brightness brightness) {
  final body = _text(16, FontWeight.w400, t.ink, 1.5);
  final small = _text(14, FontWeight.w400, t.pencil, 1.4);
  final label = _text(16, FontWeight.w600, t.ink, 1.3);
  final title = _text(22, FontWeight.w700, t.ink, 1.3);
  final text = TextTheme(
    displaySmall: _text(44, FontWeight.w700, t.ink, 1.15),
    headlineSmall: _text(28, FontWeight.w700, t.ink, 1.25),
    titleLarge: title,
    titleMedium: _text(18, FontWeight.w700, t.ink, 1.35),
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: small,
    labelLarge: label,
    labelMedium: _text(14, FontWeight.w600, t.ink, 1.3),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  const buttonSize = Size(48, 48);
  return ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: t.action,
      onPrimary: t.onAction,
      secondary: t.action,
      onSecondary: t.onAction,
      error: t.redline,
      onError: t.sheet,
      surface: t.background,
      onSurface: t.ink,
      onSurfaceVariant: t.pencil,
      outline: t.pencil,
      surfaceTint: Colors.transparent,
    ),
    scaffoldBackgroundColor: t.background,
    textTheme: text,
    fontFamily: _font,
    splashFactory: InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: t.background,
      foregroundColor: t.ink,
      titleTextStyle: title,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: buttonSize,
        shape: shape,
        textStyle: label,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.sheet,
      titleTextStyle: title,
      contentTextStyle: body,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.ink,
      contentTextStyle: _text(16, FontWeight.w400, t.background, 1.4),
    ),
    extensions: [t],
  );
}
