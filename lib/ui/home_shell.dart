import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/ui/app_theme.dart';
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
    final isDark = AppTheme.isDark(context);
    final crimson = AppTheme.crimson(context);
    final muted = AppTheme.secondaryText(context);
    final highContrast = MediaQuery.of(context).highContrast;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: _pages,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MiniPlayer(),
                _buildFrostedTabBar(
                  context: context,
                  deps: deps,
                  isDark: isDark,
                  crimson: crimson,
                  muted: muted,
                  highContrast: highContrast,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrostedTabBar({
    required BuildContext context,
    required AppDependencies deps,
    required bool isDark,
    required Color crimson,
    required Color muted,
    required bool highContrast,
  }) {
    final barFill = highContrast
        ? AppTheme.surfaceGroup(context)
        : (isDark
            ? const Color(0xFF0B0B0D).withAlpha(212)
            : const Color(0xFFF9F9FB).withAlpha(222));

    final barContent = Container(
      decoration: BoxDecoration(
        color: barFill,
        border: Border(
          top: BorderSide(
            color: AppTheme.separator(context).withAlpha(110),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: ListenableBuilder(
            listenable: deps.downloads,
            builder: (context, _) {
              final activeCount = deps.downloads.activeTasks.length;
              return Row(
                children: [
                  _TabItem(
                    label: '搜索',
                    icon: Icons.search_rounded,
                    selected: _index == 0,
                    crimson: crimson,
                    muted: muted,
                    onTap: () => setState(() => _index = 0),
                  ),
                  _TabItem(
                    label: '已下载',
                    icon: _index == 1
                        ? Icons.arrow_circle_down_rounded
                        : Icons.arrow_circle_down_outlined,
                    selected: _index == 1,
                    crimson: crimson,
                    muted: muted,
                    badgeCount: activeCount,
                    onTap: () => setState(() => _index = 1),
                  ),
                  _TabItem(
                    label: '资料库',
                    icon: _index == 2
                        ? Icons.library_music_rounded
                        : Icons.library_music_outlined,
                    selected: _index == 2,
                    crimson: crimson,
                    muted: muted,
                    onTap: () => setState(() => _index = 2),
                  ),
                  _TabItem(
                    label: '音源',
                    icon: _index == 3
                        ? Icons.graphic_eq_rounded
                        : Icons.tune_rounded,
                    selected: _index == 3,
                    crimson: crimson,
                    muted: muted,
                    onTap: () => setState(() => _index = 3),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    if (highContrast) return barContent;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: barContent,
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.crimson,
    required this.muted,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color crimson;
  final Color muted;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final color = selected ? crimson : muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            badgeCount > 0
                ? Badge.count(
                    count: badgeCount,
                    backgroundColor: crimson,
                    child: Icon(icon, size: 24, color: color),
                  )
                : Icon(icon, size: 24, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
