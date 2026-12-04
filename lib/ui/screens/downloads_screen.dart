import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/download_task.dart';
import 'package:sound_harbor/ui/app_theme.dart';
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
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);
    final groupSurface = AppTheme.surfaceGroup(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      '已下载',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                    child: Text(
                      '已缓存 ${downloaded.length} 首 · ${_formatBytes(totalBytes)} · 无网可听',
                      style: TextStyle(fontSize: 13.5, color: secondaryText),
                    ),
                  ),
                ),
                if (downloaded.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: groupSurface,
                                foregroundColor: crimson,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => deps.player.playQueue(downloaded),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text(
                                '播放',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: groupSurface,
                                foregroundColor: crimson,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                final shuffled = List.of(downloaded)
                                  ..shuffle(Random());
                                deps.player.playQueue(shuffled);
                              },
                              icon: const Icon(Icons.shuffle_rounded, size: 20),
                              label: const Text(
                                '随机播放',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (tasks.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Text(
                        '下载队列',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _DownloadTaskCard(task: tasks[index]),
                      childCount: tasks.length,
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                ],
                if (downloaded.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(28, 24, 28, 120),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_circle_down_outlined,
                              size: 56,
                              color: secondaryText,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              '暂无已下载的歌曲',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '在「搜索」页找到喜欢的音乐，点击云朵下载按钮即可保存到手机离线播放。',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: secondaryText,
                              ),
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
                          showDivider: index < downloaded.length - 1,
                          onPlay: () => deps.player.playQueue(
                            downloaded,
                            startIndex: index,
                          ),
                          onDeleteDownload: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('移除下载'),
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
                const SliverToBoxAdapter(child: SizedBox(height: 155)),
              ],
            );
          },
        ),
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
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);

    final statusText = switch (task.status) {
      DownloadStatus.queued => '准备下载...',
      DownloadStatus.downloading => task.totalBytes > 0
          ? '${(task.progress * 100).toStringAsFixed(0)}% · '
              '${(task.receivedBytes / (1024 * 1024)).toStringAsFixed(1)} / '
              '${(task.totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
          : '已接收 ${(task.receivedBytes / 1024).toStringAsFixed(0)} KB',
      DownloadStatus.failed => task.errorMessage ?? '下载失败',
      DownloadStatus.canceled => '已取消',
      DownloadStatus.completed => '已完成',
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceGroup(context),
        borderRadius: BorderRadius.circular(12),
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
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: task.status == DownloadStatus.failed
                            ? Theme.of(context).colorScheme.error
                            : secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              if (task.isActive)
                IconButton(
                  tooltip: '取消',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => deps.downloads.cancelDownload(task.track.id),
                )
              else ...[
                IconButton(
                  tooltip: '重试',
                  icon: Icon(Icons.refresh_rounded, color: crimson, size: 20),
                  onPressed: () => deps.downloads.enqueueDownload(task.track),
                ),
                IconButton(
                  tooltip: '移除',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  onPressed: () => deps.downloads.dismissTask(task.track.id),
                ),
              ],
            ],
          ),
          if (task.isActive) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: task.progress > 0 ? task.progress : null,
                color: crimson,
                minHeight: 3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
