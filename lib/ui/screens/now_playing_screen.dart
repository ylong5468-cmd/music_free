import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/services/player_service.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double? _dragMs;
  bool _isFav = false;
  String? _lastCheckedId;

  Future<void> _syncFavorite(String trackId) async {
    if (_lastCheckedId == trackId) return;
    _lastCheckedId = trackId;
    final fav = await AppScope.of(context).database.isFavorite(trackId);
    if (mounted) {
      setState(() => _isFav = fav);
    }
  }

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds;
    final hours = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    final secs = totalSec % 60;
    final mm = mins.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([deps.player, deps.downloads]),
      builder: (context, _) {
        final track = deps.player.currentTrack;
        if (track == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('正在播放')),
            body: const Center(child: Text('当前没有正在播放的歌曲')),
          );
        }

        _syncFavorite(track.id);
        final isDownloaded =
            track.isDownloaded || deps.downloads.isDownloaded(track.id);
        final task = deps.downloads.getTask(track.id);

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
            centerTitle: true,
            title: Column(
              children: [
                Text(
                  isDownloaded ? '本地离线播放' : '${track.sourceName} 在线播放',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (track.license != null)
                  Text(
                    track.license!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withAlpha(140),
                    ),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: '播放队列',
                icon: const Icon(Icons.queue_music_rounded),
                onPressed: () => _showQueueSheet(context),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Spacer(flex: 1),
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: theme.colorScheme.surface,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(90),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: (track.artworkUrl != null &&
                                track.artworkUrl!.isNotEmpty)
                            ? Image.network(
                                track.artworkUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _ArtFallback(
                                  color: theme.colorScheme.primary,
                                ),
                              )
                            : _ArtFallback(color: theme.colorScheme.primary),
                      ),
                    ),
                  ),
                  const Spacer(flex: 1),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color:
                                    theme.colorScheme.onSurface.withAlpha(170),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          _isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _isFav ? const Color(0xFFF43F5E) : null,
                        ),
                        onPressed: () async {
                          final fav =
                              await deps.database.toggleFavorite(track);
                          if (mounted) {
                            setState(() => _isFav = fav);
                          }
                        },
                      ),
                      if (isDownloaded)
                        const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.download_done_rounded,
                            color: Color(0xFF34D399),
                          ),
                        )
                      else if (task != null && task.isActive)
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              value: task.progress > 0 ? task.progress : null,
                            ),
                          ),
                        )
                      else if (track.isDownloadable)
                        IconButton(
                          tooltip: '免费下载到本地',
                          icon: const Icon(Icons.download_rounded),
                          onPressed: () {
                            deps.downloads.enqueueDownload(track);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('已开始下载：${track.title}'),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  if (deps.player.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      deps.player.errorMessage!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  StreamBuilder<Duration>(
                    stream: deps.player.positionStream,
                    builder: (context, snapshot) {
                      final total = deps.player.duration;
                      final totalMs = total.inMilliseconds > 0
                          ? total.inMilliseconds.toDouble()
                          : 1.0;
                      final currentPos = snapshot.data ?? deps.player.position;
                      final sliderValue = (_dragMs ??
                              currentPos.inMilliseconds.toDouble())
                          .clamp(0.0, totalMs);

                      return Column(
                        children: [
                          Slider(
                            value: sliderValue,
                            min: 0,
                            max: totalMs,
                            onChanged: (v) => setState(() => _dragMs = v),
                            onChangeEnd: (v) async {
                              await deps.player.seek(
                                Duration(milliseconds: v.round()),
                              );
                              if (mounted) {
                                setState(() => _dragMs = null);
                              }
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(
                                    Duration(milliseconds: sliderValue.round()),
                                  ),
                                  style: theme.textTheme.labelSmall,
                                ),
                                Text(
                                  _formatDuration(total),
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: '随机播放',
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: deps.player.shuffle
                              ? theme.colorScheme.primary
                              : null,
                        ),
                        onPressed: deps.player.toggleShuffle,
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_previous_rounded, size: 36),
                        onPressed: deps.player.skipPrevious,
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: const EdgeInsets.all(18),
                        ),
                        onPressed: deps.player.togglePlayPause,
                        child: deps.player.isBuffering
                            ? SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              )
                            : Icon(
                                deps.player.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 34,
                              ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded, size: 36),
                        onPressed: deps.player.skipNext,
                      ),
                      IconButton(
                        tooltip: '循环模式',
                        icon: Icon(
                          deps.player.repeatMode == PlaybackRepeatMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          color: deps.player.repeatMode == PlaybackRepeatMode.off
                              ? null
                              : theme.colorScheme.primary,
                        ),
                        onPressed: deps.player.cycleRepeatMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final speed in const [0.75, 1.0, 1.25, 1.5])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text('${speed}x'),
                            selected: (deps.player.speed - speed).abs() < 0.05,
                            onSelected: (_) => deps.player.setSpeed(speed),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showQueueSheet(BuildContext context) {
    final deps = AppScope.of(context);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetCtx) {
        return ListenableBuilder(
          listenable: deps.player,
          builder: (context, _) {
            final List<Track> queue = deps.player.queue;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Text(
                        '播放队列 (${queue.length})',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: queue.length,
                    itemBuilder: (_, idx) {
                      final item = queue[idx];
                      final isCur = idx == deps.player.currentIndex;
                      return ListTile(
                        leading: Icon(
                          isCur
                              ? Icons.graphic_eq_rounded
                              : Icons.music_note_rounded,
                          color: isCur
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight:
                                isCur ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                        subtitle: Text(
                          '${item.artist} · ${item.sourceName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => deps.player.removeFromQueue(idx),
                        ),
                        onTap: () {
                          deps.player.playAt(idx);
                          Navigator.pop(sheetCtx);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ArtFallback extends StatelessWidget {
  const _ArtFallback({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withAlpha(65),
            const Color(0xFF161B22),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.album_rounded,
          size: 96,
          color: color.withAlpha(200),
        ),
      ),
    );
  }
}
