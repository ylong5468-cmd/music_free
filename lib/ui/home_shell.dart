import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/ui/screens/downloads_screen.dart';
import 'package:sound_harbor/ui/screens/library_screen.dart';
import 'package:sound_harbor/ui/screens/search_screen.dart';
import 'package:sound_harbor/ui/screens/settings_screen.dart';
import 'package:sound_harbor/ui/widgets/mini_player.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const List<Widget> _pages = [
    SearchScreen(),
    DownloadsScreen(),
    LibraryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _pages,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          ListenableBuilder(
            listenable: deps.downloads,
            builder: (context, _) {
              final activeCount = deps.downloads.activeTasks.length;
              return NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.search_rounded),
                    label: '搜歌',
                  ),
                  NavigationDestination(
                    icon: activeCount > 0
                        ? Badge.count(
                            count: activeCount,
                            child: const Icon(Icons.download_rounded),
                          )
                        : const Icon(Icons.download_rounded),
                    label: '下载',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.library_music_rounded),
                    label: '曲库',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.tune_rounded),
                    label: '音源',
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
