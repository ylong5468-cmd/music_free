import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/services/database_service.dart';
import 'package:sound_harbor/services/download_service.dart';
import 'package:sound_harbor/services/player_service.dart';
import 'package:sound_harbor/sources/source_registry.dart';
import 'package:sound_harbor/ui/app_theme.dart';
import 'package:sound_harbor/ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.soundharbor.player.channel.audio',
    androidNotificationChannelName: '声屿音频播放',
    androidNotificationOngoing: true,
  );

  final prefs = await SharedPreferences.getInstance();
  final database = DatabaseService();
  final registry = SourceRegistry(prefs);
  final downloads = DownloadService(
    database: database,
    registry: registry,
  );
  await downloads.init();

  final player = PlayerService(
    database: database,
    registry: registry,
  );
  final themeController = ThemeController(prefs);

  final deps = AppDependencies(
    database: database,
    registry: registry,
    downloads: downloads,
    player: player,
    theme: themeController,
  );

  runApp(SoundHarborApp(deps: deps));
}

class SoundHarborApp extends StatelessWidget {
  const SoundHarborApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: deps,
      child: ListenableBuilder(
        listenable: deps.theme,
        builder: (context, _) {
          return MaterialApp(
            title: '声屿 SoundHarbor',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: deps.theme.themeMode,
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
