import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/download_task.dart';
import 'package:sound_harbor/models/playlist.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/ui/app_theme.dart';
import 'package:sound_harbor/ui/widgets/archive_tracks_sheet.dart';

/// Frameless Apple Music track row with rounded-square cover art, clean
/// two-line typography, subtle status icons, and an indented 0.5px divider.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onPlay,
    this.isPlaying = false,
    this.onDeleteDownload,
    this.trailingExtra,
    this.showDivider = true,
  });

  final Track track;
  final VoidCallback onPlay;
  final bool isPlaying;
  final VoidCallback? onDeleteDownload;
  final Widget? trailingExtra;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);
    final separatorColor = AppTheme.separator(context);

    return ListenableBuilder(
      listenable: Listenable.merge([deps.downloads, deps.player]),
      builder: (context, _) {
        final isDownloaded =
            track.isDownloaded || deps.downloads.isDownloaded(track.id);
        final task = deps.downloads.getTask(track.id);
        final isCurrent = deps.player.currentTrack?.id == track.id;

        final subtitleParts = <String>[
          track.artist,
          track.sourceName,
          if (track.durationMs != null && track.durationMs! > 0)
            track.formattedDuration,
        ];

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () {
                if (track.requiresResolve &&
                    track.sourceId == 'internet_archive') {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: AppTheme.canvas(context),
                    builder: (_) => ArchiveTracksSheet(collectionItem: track),
                  );
                } else {
                  onPlay();
                }
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(
                  children: [
                    _AppleArtworkThumb(
                      track: track,
                      isCurrent: isCurrent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (isCurrent) ...[
                                Icon(
                                  Icons.equalizer_rounded,
                                  size: 16,
                                  color: crimson,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isCurrent
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    letterSpacing: -0.2,
                                    color: isCurrent ? crimson : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              if (isDownloaded) ...[
                                const Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 13,
                                  color: AppTheme.offlineGreen,
                                ),
                                const SizedBox(width: 3),
                              ] else if (track.requiresResolve) ...[
                                Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: crimson.withAlpha(28),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '合集',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: crimson,
                                    ),
                                  ),
                                ),
                              ] else if (!track.isDownloadable) ...[
                                Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: secondaryText.withAlpha(32),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '仅在线',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: secondaryText,
                                    ),
                                  ),
                                ),
                              ],
                              Expanded(
                                child: Text(
                                  subtitleParts.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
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
            ),
            if (showDivider)
              Padding(
                padding: const EdgeInsets.only(left: 80, right: 16),
                child: Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: separatorColor,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AppleArtworkThumb extends StatelessWidget {
  const _AppleArtworkThumb({
    required this.track,
    required this.isCurrent,
  });

  final Track track;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final grad = AppTheme.artworkGradient(track.id);
    final hasArt = track.artworkUrl != null && track.artworkUrl!.isNotEmpty;

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.separator(context).withAlpha(110),
          width: 0.5,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: grad,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7.5),
        child: hasArt
            ? Image.network(
                track.artworkUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.music_note_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              )
            : Icon(
                isCurrent ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                color: Colors.white,
                size: 24,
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
    final crimson = AppTheme.crimson(context);

    if (onDeleteDownload != null && isDownloaded) {
      return IconButton(
        tooltip: '删除本地文件',
        icon: Icon(
          Icons.delete_outline_rounded,
          size: 20,
          color: AppTheme.secondaryText(context),
        ),
        onPressed: onDeleteDownload,
      );
    }
    if (isDownloaded) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: Icon(
          Icons.check_circle_rounded,
          color: AppTheme.offlineGreen,
          size: 18,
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
            color: crimson,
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
      icon: Icon(
        Icons.cloud_download_outlined,
        size: 20,
        color: crimson,
      ),
      onPressed: () {
        if (track.requiresResolve && track.sourceId == 'internet_archive') {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: AppTheme.canvas(context),
            builder: (_) => ArchiveTracksSheet(collectionItem: track),
          );
        } else {
          deps.downloads.enqueueDownload(track);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已加入本地下载：${track.title}')),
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
      icon: Icon(
        Icons.more_horiz_rounded,
        size: 20,
        color: AppTheme.secondaryText(context),
      ),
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
                SnackBar(content: Text('已添加到待播队列：${resolved.title}')),
              );
            }
          case 'favorite':
            final resolved = track.requiresResolve
                ? await deps.registry.resolvePlayableTrack(track)
                : track;
            final liked = await deps.database.toggleFavorite(resolved);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(liked ? '已添加到「我喜欢的音乐」' : '已取消喜欢')),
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
                backgroundColor: AppTheme.canvas(context),
                builder: (_) => ArchiveTracksSheet(collectionItem: track),
              );
            }
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'play', child: Text('立即播放')),
        if (track.requiresResolve && track.sourceId == 'internet_archive')
          const PopupMenuItem(value: 'inspect', child: Text('查看专辑全部音轨')),
        const PopupMenuItem(value: 'queue', child: Text('插播到待播队列')),
        const PopupMenuItem(value: 'favorite', child: Text('喜欢 / 取消喜欢')),
        const PopupMenuItem(value: 'playlist', child: Text('添加到歌单')),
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
            ? const Text('还没有自建歌单，请先在「资料库」页面右上角新建歌单。')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: playlists.length,
                  itemBuilder: (_, idx) {
                    final Playlist pl = playlists[idx];
                    return ListTile(
                      leading: Icon(
                        Icons.queue_music_rounded,
                        color: AppTheme.crimson(context),
                      ),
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
