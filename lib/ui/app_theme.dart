import 'package:flutter/material.dart';

class AppTheme {
  static const Color obsidianBg = Color(0xFF0E1117);
  static const Color obsidianSurface = Color(0xFF161B22);
  static const Color obsidianSurfaceHigh = Color(0xFF1F2733);
  static const Color tealAccent = Color(0xFF2DD4BF);
  static const Color warmAmber = Color(0xFFF59E0B);

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: tealAccent,
      onPrimary: Color(0xFF042F2E),
      secondary: Color(0xFFA78BFA),
      onSecondary: Color(0xFF1E1038),
      tertiary: warmAmber,
      surface: obsidianSurface,
      onSurface: Color(0xFFE6EDF3),
      surfaceContainerHighest: obsidianSurfaceHigh,
      outline: Color(0xFF30363D),
      error: Color(0xFFF87171),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: obsidianBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: obsidianBg,
        foregroundColor: Color(0xFFE6EDF3),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: obsidianSurface,
        indicatorColor: tealAccent.withAlpha(42),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? tealAccent : const Color(0xFF9CA3AF),
          );
        }),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0D9488),
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF6F8FA),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static Color sourceBadgeColor(String sourceId) {
    switch (sourceId) {
      case 'internet_archive':
        return tealAccent;
      case 'audius':
        return const Color(0xFFA78BFA);
      case 'openverse':
        return warmAmber;
      case 'jamendo':
        return const Color(0xFFEC4899);
      default:
        return const Color(0xFF60A5FA);
    }
  }
}
