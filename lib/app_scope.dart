import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_harbor/services/database_service.dart';
import 'package:sound_harbor/services/download_service.dart';
import 'package:sound_harbor/services/player_service.dart';
import 'package:sound_harbor/sources/source_registry.dart';

class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs)
      : _themeMode = _parseMode(_prefs.getString(_themeKey));

  static const String _themeKey = 'app_theme_mode';
  final SharedPreferences _prefs;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  static ThemeMode _parseMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.dark;
    }
  }
}

class AppDependencies {
  const AppDependencies({
    required this.database,
    required this.registry,
    required this.downloads,
    required this.player,
    required this.theme,
  });

  final DatabaseService database;
  final SourceRegistry registry;
  final DownloadService downloads;
  final PlayerService player;
  final ThemeController theme;
}

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.deps,
    required super.child,
  });

  final AppDependencies deps;

  static AppDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.deps;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => deps != oldWidget.deps;
}
