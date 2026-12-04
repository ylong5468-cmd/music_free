import 'package:flutter/material.dart';

/// Apple Music & Apple HIG inspired color tokens and editorial typography.
class AppTheme {
  // Dark Mode (True OLED Black)
  static const Color darkCanvas = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF1C1C1E);
  static const Color darkSurfaceSecondary = Color(0xFF2C2C2E);
  static const Color darkSeparator = Color(0xFF38383A);
  static const Color darkPrimaryText = Color(0xFFFFFFFF);
  static const Color darkSecondaryText = Color(0xFF98989F);
  static const Color darkCrimson = Color(0xFFFF375F);

  // Light Mode (Crisp White & System Grouped Gray)
  static const Color lightCanvas = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF2F2F7);
  static const Color lightSurfaceSecondary = Color(0xFFE5E5EA);
  static const Color lightSeparator = Color(0xFFC6C6C8);
  static const Color lightPrimaryText = Color(0xFF000000);
  static const Color lightSecondaryText = Color(0xFF6E6E73);
  static const Color lightCrimson = Color(0xFFFA243C);

  static const Color offlineGreen = Color(0xFF30D158);
  static const Color archiveBlue = Color(0xFF0A84FF);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color crimson(BuildContext context) =>
      isDark(context) ? darkCrimson : lightCrimson;

  static Color canvas(BuildContext context) =>
      isDark(context) ? darkCanvas : lightCanvas;

  static Color surfaceGroup(BuildContext context) =>
      isDark(context) ? darkSurface : lightSurface;

  static Color surfaceSecondary(BuildContext context) =>
      isDark(context) ? darkSurfaceSecondary : lightSurfaceSecondary;

  static Color separator(BuildContext context) =>
      isDark(context) ? darkSeparator : lightSeparator;

  static Color secondaryText(BuildContext context) =>
      isDark(context) ? darkSecondaryText : lightSecondaryText;

  static List<Color> artworkGradient(String seed) {
    const palettes = [
      [Color(0xFFFF2D55), Color(0xFF8E143B)],
      [Color(0xFF5E5CE6), Color(0xFF271F66)],
      [Color(0xFF0A84FF), Color(0xFF003B73)],
      [Color(0xFFFF9F0A), Color(0xFF994800)],
      [Color(0xFF30D158), Color(0xFF0B5C28)],
      [Color(0xFFBF5AF2), Color(0xFF531B75)],
      [Color(0xFF64D2FF), Color(0xFF0B4F6C)],
      [Color(0xFFFF375F), Color(0xFF581845)],
    ];
    final idx = seed.hashCode.abs() % palettes.length;
    return palettes[idx];
  }

  static Color sourceBadgeColor(String sourceId) {
    switch (sourceId) {
      case 'internet_archive':
        return const Color(0xFF32ADE6);
      case 'audius':
        return const Color(0xFFBF5AF2);
      case 'openverse':
        return const Color(0xFFFF9F0A);
      case 'jamendo':
        return const Color(0xFFFF375F);
      default:
        return const Color(0xFF0A84FF);
    }
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: darkCrimson,
      onPrimary: Colors.white,
      secondary: Color(0xFFBF5AF2),
      onSecondary: Colors.white,
      surface: darkSurface,
      onSurface: darkPrimaryText,
      surfaceContainerHighest: darkSurfaceSecondary,
      outline: darkSeparator,
      error: Color(0xFFFF453A),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkCanvas,
        foregroundColor: darkPrimaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: darkPrimaryText,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: darkPrimaryText,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: darkPrimaryText,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: darkPrimaryText,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: darkPrimaryText,
        ),
        bodySmall: TextStyle(
          fontSize: 13,
          color: darkSecondaryText,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: darkSeparator,
        thickness: 0.5,
        space: 0.5,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkSurfaceSecondary,
        contentTextStyle: TextStyle(color: darkPrimaryText),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: lightCrimson,
      onPrimary: Colors.white,
      secondary: Color(0xFFAF52DE),
      onSecondary: Colors.white,
      surface: lightSurface,
      onSurface: lightPrimaryText,
      surfaceContainerHighest: lightSurfaceSecondary,
      outline: lightSeparator,
      error: Color(0xFFFF3B30),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: lightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: lightCanvas,
        foregroundColor: lightPrimaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
          color: lightPrimaryText,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: lightPrimaryText,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: lightPrimaryText,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: lightPrimaryText,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: lightPrimaryText,
        ),
        bodySmall: TextStyle(
          fontSize: 13,
          color: lightSecondaryText,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: lightSeparator,
        thickness: 0.5,
        space: 0.5,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
