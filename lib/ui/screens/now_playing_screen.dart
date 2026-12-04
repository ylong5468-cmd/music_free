import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/services/player_service.dart';
import 'package:sound_harbor/ui/app_theme.dart';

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
    final totalSec = d.inSeconds.abs();
    final hours = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    final secs = totalSec % 60;
    final mm = mins.toString().padLeft(2, '0');
    final ss = secs.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  void _cycleSpeed(PlayerService player) {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final current = player.speed;
    var nextIdx = 1;
    for (var i = 0; i < speeds.length; i++) {
      if ((speeds[i] - current).abs() < 0.05) {
        nextIdx = (i + 1) % speeds.length;
        break;
      }
    }
    player.setSpeed(speeds[nextIdx]);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final disableAnimations = MediaQuery.of(context).disableAnimations;

    return ListenableBuilder(
      listenable: Listenable.merge([deps.player, deps.downloads]),
      builder: (context, _) {
        final track = deps.player.currentTrack;
        if (track == null) {
          return Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            body: const Center(
              child: Text(
                '当前没有正在播放的歌曲',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        _syncFavorite(track.id);
        final isDownloaded =
            track.isDownloaded || deps.downloads.isDownloaded(track.id);
        final task = deps.downloads.getTask(track.id);
        final grad = AppTheme.artworkGradient(track.id);
        final hasArt =
            track.artworkUrl != null && track.artworkUrl!.isNotEmpty;
        final artScale = deps.player.isPlaying ? 1.0 : 0.86;

        return Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 450) {
                Navigator.of(context).pop();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Full-bleed atmospheric artwork backdrop
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: grad,
                    ),
                  ),
                  child: hasArt
                      ? Image.network(
                          track.artworkUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        )
                      : null,
                ),
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withAlpha(110),
                          Colors.black.withAlpha(155),
                          Colors.black.withAlpha(215),
                        ],
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        // Apple Music top drag grabber
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 38,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(95),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        const Spacer(flex: 2),

                        // Hero Square Album Artwork with play/pause spring scale
                        AnimatedScale(
                          scale: artScale,
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: grad,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(
                                      deps.player.isPlaying ? 150 : 80,
                                    ),
                                    blurRadius:
                                        deps.player.isPlaying ? 38 : 18,
                                    offset: const Offset(0, 18),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: hasArt
                                    ? Image.network(
                                        track.artworkUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const _HeroArtFallback(),
                                      )
                                    : const _HeroArtFallback(),
                              ),
                            ),
                          ),
                        ),

                        const Spacer(flex: 2),

                        // Title, Artist & Circular Glass Action Buttons
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.4,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white.withAlpha(190),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _GlassCircleButton(
                              tooltip: '喜欢',
                              icon: _isFav
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              iconColor: _isFav
                                  ? AppTheme.darkCrimson
                                  : Colors.white,
                              onPressed: () async {
                                final fav =
                                    await deps.database.toggleFavorite(track);
                                if (mounted) {
                                  setState(() => _isFav = fav);
                                }
                              },
                            ),
                            const SizedBox(width: 10),
                            if (isDownloaded)
                              const _GlassCircleButton(
                                tooltip: '已离线缓存',
                                icon: Icons.check_rounded,
                                iconColor: AppTheme.offlineGreen,
                              )
                            else if (task != null && task.isActive)
                              Container(
                                width: 38,
                                height: 38,
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(32),
                                  shape: BoxShape.circle,
                                ),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                  value:
                                      task.progress > 0 ? task.progress : null,
                                ),
                              )
                            else if (track.isDownloadable)
                              _GlassCircleButton(
                                tooltip: '免费下载到本地',
                                icon: Icons.arrow_downward_rounded,
                                iconColor: Colors.white,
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
                            style: const TextStyle(
                              color: Color(0xFFFF6961),
                              fontSize: 12.5,
                            ),
                          ),
                        ],

                        const SizedBox(height: 18),

                        // Sleek Apple Music Scrubber
                        StreamBuilder<Duration>(
                          stream: deps.player.positionStream,
                          builder: (context, snapshot) {
                            final total = deps.player.duration;
                            final totalMs = total.inMilliseconds > 0
                                ? total.inMilliseconds.toDouble()
                                : 1.0;
                            final currentPos =
                                snapshot.data ?? deps.player.position;
                            final sliderValue = (_dragMs ??
                                    currentPos.inMilliseconds.toDouble())
                                .clamp(0.0, totalMs);
                            final remaining = Duration(
                              milliseconds:
                                  (totalMs - sliderValue).clamp(0, totalMs).round(),
                            );

                            return Column(
                              children: [
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    activeTrackColor:
                                        Colors.white.withAlpha(235),
                                    inactiveTrackColor:
                                        Colors.white.withAlpha(55),
                                    thumbColor: Colors.white,
                                    overlayColor: Colors.white.withAlpha(35),
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 6,
                                    ),
                                  ),
                                  child: Slider(
                                    value: sliderValue,
                                    min: 0,
                                    max: totalMs,
                                    onChanged: (v) =>
                                        setState(() => _dragMs = v),
                                    onChangeEnd: (v) async {
                                      await deps.player.seek(
                                        Duration(milliseconds: v.round()),
                                      );
                                      if (mounted) {
                                        setState(() => _dragMs = null);
                                      }
                                    },
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _formatDuration(
                                          Duration(
                                            milliseconds: sliderValue.round(),
                                          ),
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          color: Colors.white.withAlpha(170),
                                        ),
                                      ),
                                      Text(
                                        '-${_formatDuration(remaining)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          color: Colors.white.withAlpha(170),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        const Spacer(flex: 1),

                        // Sculptural Frameless Transport Controls
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              iconSize: 44,
                              color: Colors.white,
                              icon: const Icon(Icons.fast_rewind_rounded),
                              onPressed: deps.player.skipPrevious,
                            ),
                            IconButton(
                              iconSize: 64,
                              color: Colors.white,
                              onPressed: deps.player.togglePlayPause,
                              icon: deps.player.isBuffering
                                  ? const SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      deps.player.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                    ),
                            ),
                            IconButton(
                              iconSize: 44,
                              color: Colors.white,
                              icon: const Icon(Icons.fast_forward_rounded),
                              onPressed: deps.player.skipNext,
                            ),
                          ],
                        ),

                        const Spacer(flex: 1),

                        // Subtle Audio Source Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(24),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            isDownloaded
                                ? '本地离线无损直读 · ${track.format?.toUpperCase() ?? "MP3"}'
                                : '${track.sourceName} · ${track.license ?? "开放音频"}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withAlpha(205),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Bottom Utility Bar (Speed, Shuffle, Repeat, Up Next Queue)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () => _cycleSpeed(deps.player),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                              child: Text(
                                '${deps.player.speed}x',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: '随机播放',
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: deps.player.shuffle
                                    ? AppTheme.darkCrimson
                                    : Colors.white.withAlpha(185),
                              ),
                              onPressed: deps.player.toggleShuffle,
                            ),
                            IconButton(
                              tooltip: '循环模式',
                              icon: Icon(
                                deps.player.repeatMode ==
                                        PlaybackRepeatMode.one
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: deps.player.repeatMode ==
                                        PlaybackRepeatMode.off
                                    ? Colors.white.withAlpha(185)
                                    : AppTheme.darkCrimson,
                              ),
                              onPressed: deps.player.cycleRepeatMode,
                            ),
                            IconButton(
                              tooltip: '待播清单',
                              icon: Icon(
                                Icons.queue_music_rounded,
                                color: Colors.white.withAlpha(220),
                              ),
                              onPressed: () => _showQueueSheet(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ],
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
      backgroundColor: const Color(0xFF1C1C1E),
      builder: (sheetCtx) {
        return ListenableBuilder(
          listenable: deps.player,
          builder: (context, _) {
            final List<Track> queue = deps.player.queue;
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(70),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                  child: Row(
                    children: [
                      Text(
                        '待播清单 (${queue.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 0.5, color: Color(0xFF38383A)),
                Expanded(
                  child: ListView.builder(
                    itemCount: queue.length,
                    itemBuilder: (_, idx) {
                      final item = queue[idx];
                      final isCur = idx == deps.player.currentIndex;
                      return ListTile(
                        leading: Icon(
                          isCur
                              ? Icons.equalizer_rounded
                              : Icons.music_note_rounded,
                          color: isCur ? AppTheme.darkCrimson : Colors.white70,
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:
                                isCur ? AppTheme.darkCrimson : Colors.white,
                            fontWeight:
                                isCur ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        subtitle: Text(
                          '${item.artist} · ${item.sourceName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF98989F)),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Color(0xFF98989F),
                          ),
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

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(32),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: 20,
        icon: Icon(icon, color: iconColor),
        onPressed: onPressed,
      ),
    );
  }
}

class _HeroArtFallback extends StatelessWidget {
  const _HeroArtFallback();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.music_note_rounded,
        size: 96,
        color: Colors.white.withAlpha(220),
      ),
    );
  }
}
