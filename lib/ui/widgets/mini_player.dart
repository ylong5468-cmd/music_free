import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/ui/screens/now_playing_screen.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: deps.player,
      builder: (context, _) {
        final track = deps.player.currentTrack;
        if (track == null) {
          return const SizedBox.shrink();
        }

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NowPlayingScreen(),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.outline.withAlpha(90),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(65),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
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
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 44,
                          height: 44,
                          color: theme.colorScheme.primary.withAlpha(35),
                          child: (track.artworkUrl != null &&
                                  track.artworkUrl!.isNotEmpty)
                              ? Image.network(
                                  track.artworkUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.music_note_rounded,
                                    color: theme.colorScheme.primary,
                                  ),
                                )
                              : Icon(
                                  Icons.music_note_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${track.artist} · ${track.isDownloaded ? "本地离线" : track.sourceName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color:
                                    theme.colorScheme.onSurface.withAlpha(165),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (deps.player.isBuffering)
                        const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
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
                        icon: const Icon(Icons.skip_next_rounded, size: 26),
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
                        bottom: Radius.circular(16),
                      ),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 2.5,
                        backgroundColor: Colors.transparent,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
