import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/ui/app_theme.dart';
import 'package:sound_harbor/ui/screens/now_playing_screen.dart';

/// Floating Apple Music Liquid Glass MiniPlayer pill positioned above the
/// bottom navigation bar.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isDark = AppTheme.isDark(context);
    final crimson = AppTheme.crimson(context);
    final highContrast = MediaQuery.of(context).highContrast;

    return ListenableBuilder(
      listenable: deps.player,
      builder: (context, _) {
        final track = deps.player.currentTrack;
        if (track == null) {
          return const SizedBox.shrink();
        }

        final grad = AppTheme.artworkGradient(track.id);
        final hasArt =
            track.artworkUrl != null && track.artworkUrl!.isNotEmpty;

        final fillColor = highContrast
            ? AppTheme.surfaceGroup(context)
            : (isDark
                ? const Color(0xFF1E1E22).withAlpha(212)
                : const Color(0xFFF9F9FB).withAlpha(224));

        final pillBody = Container(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? Colors.white.withAlpha(28)
                  : Colors.black.withAlpha(18),
              width: 0.6,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(isDark ? 115 : 32),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        gradient: LinearGradient(colors: grad),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(45),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: hasArt
                            ? Image.network(
                                track.artworkUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.music_note_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              )
                            : const Icon(
                                Icons.music_note_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            '${track.artist} · ${track.isDownloaded ? "本地离线" : track.sourceName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.secondaryText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (deps.player.isBuffering)
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: crimson,
                          ),
                        ),
                      )
                    else
                      IconButton(
                        icon: Icon(
                          deps.player.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 28,
                        ),
                        onPressed: deps.player.togglePlayPause,
                      ),
                    IconButton(
                      icon: const Icon(Icons.fast_forward_rounded, size: 24),
                      onPressed: deps.player.skipNext,
                    ),
                  ],
                ),
              ),
              StreamBuilder<Duration>(
                stream: deps.player.positionStream,
                builder: (context, snapshot) {
                  final pos = snapshot.data ?? deps.player.position;
                  final total = deps.player.duration.inMilliseconds;
                  final ratio = total > 0
                      ? (pos.inMilliseconds / total).clamp(0.0, 1.0)
                      : 0.0;
                  return ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(14),
                    ),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 2,
                      color: crimson,
                      backgroundColor: Colors.transparent,
                    ),
                  );
                },
              ),
            ],
          ),
        );

        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => const NowPlayingScreen(),
                ),
              );
            },
            child: highContrast
                ? pillBody
                : ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: pillBody,
                    ),
                  ),
          ),
        );
      },
    );
  }
}
