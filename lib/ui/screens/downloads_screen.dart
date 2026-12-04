import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/download_task.dart';
import 'package:sound_harbor/ui/widgets/track_tile.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '本地下载与离线曲库',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          ListenableBuilder(
            listenable: deps.downloads,
            builder: (context, _) {
              final tracks = deps.downloads.downloadedTracks;
              if (tracks.isEmpty) return const SizedBox.shrink();
              return TextButton.icon(
                onPressed: () => deps.player.playQueue(tracks),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('全部离线播放'),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: deps.downloads,
        builder: (context, _) {
          final tasks = deps.downloads.tasks
              .where((t) => t.status != DownloadStatus.completed)
              .toList(growable: false);
          final downloaded = deps.downloads.downloadedTracks;
          final totalBytes = deps.downloads.totalStorageBytes;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.outline.withAlpha(80),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sd_storage_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '已缓存 ${downloaded.length} 首本地歌曲',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '占用手机空间 ${_formatBytes(totalBytes)} · 无网也能听',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withAlpha(160),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (tasks.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                    child: Text(
                      '下载任务 (${tasks.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final task = tasks[index];
                      return _DownloadTaskCard(task: task);
                    },
                    childCount: tasks.length,
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                  child: Text(
                    '离线歌曲 (${downloaded.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (downloaded.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.download_for_offline_outlined, size: 52),
                          SizedBox(height: 12),
                          Text('还没有下载任何歌曲'),
                          SizedBox(height: 4),
                          Text(
                            '去「搜歌」页找到喜欢的音乐，点击右侧下载按钮即可保存到手机。',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final track = downloaded[index];
                      return TrackTile(
                        track: track,
                        onPlay: () => deps.player.playQueue(
                          downloaded,
                          startIndex: index,
                        ),
                        onDeleteDownload: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('删除离线文件'),
                              content: Text('确定从手机删除「${track.title}」吗？'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('取消'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('删除'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await deps.downloads.deleteDownloadedTrack(track);
                          }
                        },
                      );
                    },
                    childCount: downloaded.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          );
        },
      ),
    );
  }
}

class _DownloadTaskCard extends StatelessWidget {
  const _DownloadTaskCard({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    final statusText = switch (task.status) {
      DownloadStatus.queued => '等待下载...',
      DownloadStatus.downloading => task.totalBytes > 0
          ? '${(task.progress * 100).toStringAsFixed(0)}% · '
              '${(task.receivedBytes / (1024 * 1024)).toStringAsFixed(1)} / '
              '${(task.totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
          : '正在下载 ${(task.receivedBytes / 1024).toStringAsFixed(0)} KB...',
      DownloadStatus.failed => task.errorMessage ?? '下载失败',
      DownloadStatus.canceled => '已取消',
      DownloadStatus.completed => '已完成',
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: task.status == DownloadStatus.failed
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurface.withAlpha(165),
                      ),
                    ),
                  ],
                ),
              ),
              if (task.isActive)
                IconButton(
                  tooltip: '取消',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => deps.downloads.cancelDownload(task.track.id),
                )
              else ...[
                IconButton(
                  tooltip: '重试',
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () => deps.downloads.enqueueDownload(task.track),
                ),
                IconButton(
                  tooltip: '移除记录',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => deps.downloads.dismissTask(task.track.id),
                ),
              ],
            ],
          ),
          if (task.isActive) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: task.progress > 0 ? task.progress : null,
            ),
          ],
        ],
      ),
    );
  }
}
