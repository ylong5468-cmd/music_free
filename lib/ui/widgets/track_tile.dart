import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/download_task.dart';
import 'package:sound_harbor/models/playlist.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/ui/app_theme.dart';
import 'package:sound_harbor/ui/widgets/archive_tracks_sheet.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onPlay,
    this.isPlaying = false,
    this.onDeleteDownload,
    this.trailingExtra,
  });

  final Track track;
  final VoidCallback onPlay;
  final bool isPlaying;
  final VoidCallback? onDeleteDownload;
  final Widget? trailingExtra;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final sourceColor = AppTheme.sourceBadgeColor(track.sourceId);

    return ListenableBuilder(
      listenable: Listenable.merge([deps.downloads, deps.player]),
      builder: (context, _) {
        final isDownloaded =
            track.isDownloaded || deps.downloads.isDownloaded(track.id);
        final task = deps.downloads.getTask(track.id);
        final isCurrent = deps.player.currentTrack?.id == track.id;

        return InkWell(
          onTap: () {
            if (track.requiresResolve &&
                track.sourceId == 'internet_archive') {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => ArchiveTracksSheet(collectionItem: track),
              );
            } else {
              onPlay();
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isCurrent
                  ? theme.colorScheme.primary.withAlpha(24)
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isCurrent
                    ? theme.colorScheme.primary.withAlpha(110)
                    : theme.colorScheme.outline.withAlpha(70),
              ),
            ),
            child: Row(
              children: [
                _TrackArtwork(
                  artworkUrl: track.artworkUrl,
                  isCurrent: isCurrent,
                  sourceColor: sourceColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w600,
                          color: isCurrent ? theme.colorScheme.primary : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withAlpha(170),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _BadgeChip(
                            label: track.sourceName,
                            color: sourceColor,
                          ),
                          if (isDownloaded)
                            const _BadgeChip(
                              label: '已离线',
                              color: Color(0xFF34D399),
                            )
                          else if (track.requiresResolve)
                            const _BadgeChip(
                              label: '合集 · 点击展开曲目',
                              color: Color(0xFF38BDF8),
                            )
                          else if (!track.isDownloadable)
                            const _BadgeChip(
                              label: '仅在线',
                              color: Color(0xFF9CA3AF),
                            ),
                          if (track.durationMs != null &&
                              track.durationMs! > 0)
                            Text(
                              track.formattedDuration,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color:
                                    theme.colorScheme.onSurface.withAlpha(150),
                              ),
                            ),
                          if (track.formattedSize.isNotEmpty)
                            Text(
                              track.formattedSize,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color:
                                    theme.colorScheme.onSurface.withAlpha(140),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                _DownloadActionButton(
                  track: track,
                  isDownloaded: isDownloaded,
                  task: task,
                  onDeleteDownload: onDeleteDownload,
                ),
                trailingExtra ??
                    _TrackMoreMenu(
                      track: track,
                      onPlay: onPlay,
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TrackArtwork extends StatelessWidget {
  const _TrackArtwork({
    required this.artworkUrl,
    required this.isCurrent,
    required this.sourceColor,
  });

  final String? artworkUrl;
  final bool isCurrent;
  final Color sourceColor;

  @override
  Widget build(BuildContext context) {
    final hasArt = artworkUrl != null && artworkUrl!.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 52,
        height: 52,
        color: sourceColor.withAlpha(32),
        child: hasArt
            ? Image.network(
                artworkUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  isCurrent ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                  color: sourceColor,
                ),
              )
            : Icon(
                isCurrent ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                color: sourceColor,
              ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withAlpha(32),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _DownloadActionButton extends StatelessWidget {
  const _DownloadActionButton({
    required this.track,
    required this.isDownloaded,
    required this.task,
    this.onDeleteDownload,
  });

  final Track track;
  final bool isDownloaded;
  final DownloadTask? task;
  final VoidCallback? onDeleteDownload;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    if (onDeleteDownload != null && isDownloaded) {
      return IconButton(
        tooltip: '删除本地文件',
        icon: const Icon(Icons.delete_outline_rounded, size: 20),
        onPressed: onDeleteDownload,
      );
    }
    if (isDownloaded) {
      return const Padding(
        padding: EdgeInsets.all(8),
        child: Icon(
          Icons.download_done_rounded,
          color: Color(0xFF34D399),
          size: 20,
        ),
      );
    }
    if (task != null && task!.isActive) {
      return IconButton(
        tooltip: '取消下载',
        onPressed: () => deps.downloads.cancelDownload(track.id),
        icon: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            value: task!.progress > 0 ? task!.progress : null,
          ),
        ),
      );
    }
    if (!track.isDownloadable) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: track.requiresResolve ? '展开并下载音频' : '免费下载到本地',
      icon: const Icon(Icons.download_rounded, size: 21),
      onPressed: () {
        if (track.requiresResolve && track.sourceId == 'internet_archive') {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => ArchiveTracksSheet(collectionItem: track),
          );
        } else {
          deps.downloads.enqueueDownload(track);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已加入本地下载队列：${track.title}')),
          );
        }
      },
    );
  }
}

class _TrackMoreMenu extends StatelessWidget {
  const _TrackMoreMenu({
    required this.track,
    required this.onPlay,
  });

  final Track track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      onSelected: (value) async {
        switch (value) {
          case 'play':
            onPlay();
          case 'queue':
            final resolved = track.requiresResolve
                ? await deps.registry.resolvePlayableTrack(track)
                : track;
            deps.player.addToQueue(resolved);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('已添加到播放队列：${resolved.title}')),
              );
            }
          case 'favorite':
            final resolved = track.requiresResolve
                ? await deps.registry.resolvePlayableTrack(track)
                : track;
            final liked = await deps.database.toggleFavorite(resolved);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(liked ? '已收藏到我的喜欢' : '已取消喜欢')),
              );
            }
          case 'playlist':
            final resolved = track.requiresResolve
                ? await deps.registry.resolvePlayableTrack(track)
                : track;
            if (context.mounted) {
              await _showAddToPlaylistDialog(context, resolved);
            }
          case 'inspect':
            if (context.mounted) {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => ArchiveTracksSheet(collectionItem: track),
              );
            }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'play', child: Text('立即播放')),
        if (track.requiresResolve && track.sourceId == 'internet_archive')
          const PopupMenuItem(value: 'inspect', child: Text('查看合集全部音轨')),
        const PopupMenuItem(value: 'queue', child: Text('加入下一首队列')),
        const PopupMenuItem(value: 'favorite', child: Text('收藏 / 取消收藏')),
        const PopupMenuItem(value: 'playlist', child: Text('添加到自建歌单')),
      ],
    );
  }

  Future<void> _showAddToPlaylistDialog(
    BuildContext context,
    Track track,
  ) async {
    final deps = AppScope.of(context);
    final playlists = await deps.database.getPlaylists();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('添加到歌单'),
        content: playlists.isEmpty
            ? const Text('还没有自建歌单，请先在「曲库」页面创建歌单。')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: playlists.length,
                  itemBuilder: (_, idx) {
                    final Playlist pl = playlists[idx];
                    return ListTile(
                      leading: const Icon(Icons.queue_music_rounded),
                      title: Text(pl.name),
                      subtitle: Text('${pl.trackCount} 首歌曲'),
                      onTap: () async {
                        await deps.database.addTrackToPlaylist(pl.id, track);
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('已添加到「${pl.name}」')),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}
