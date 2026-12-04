import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/track.dart';

class ArchiveTracksSheet extends StatefulWidget {
  const ArchiveTracksSheet({
    super.key,
    required this.collectionItem,
  });

  final Track collectionItem;

  @override
  State<ArchiveTracksSheet> createState() => _ArchiveTracksSheetState();
}

class _ArchiveTracksSheetState extends State<ArchiveTracksSheet> {
  Future<List<Track>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.of(context).registry.resolveTracks(widget.collectionItem);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.collectionItem.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.collectionItem.artist} · Internet Archive',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withAlpha(160),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<Track>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('正在直连 Internet Archive 解析音轨列表...'),
                        ],
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 42),
                            const SizedBox(height: 12),
                            Text(
                              '解析失败：${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _future = deps.registry
                                      .resolveTracks(widget.collectionItem);
                                });
                              },
                              child: const Text('重试'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final tracks = snapshot.data ?? const [];
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Text(
                              '共 ${tracks.length} 首可用音频',
                              style: theme.textTheme.labelLarge,
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: tracks.isEmpty
                                  ? null
                                  : () {
                                      deps.player.playQueue(tracks);
                                      Navigator.pop(context);
                                    },
                              icon: const Icon(Icons.play_arrow_rounded, size: 18),
                              label: const Text('全部播放'),
                            ),
                            TextButton.icon(
                              onPressed: tracks.isEmpty
                                  ? null
                                  : () {
                                      for (final t in tracks.take(15)) {
                                        deps.downloads.enqueueDownload(t);
                                      }
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '已将 ${tracks.take(15).length} 首加入离线下载队列',
                                          ),
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.download_rounded, size: 18),
                              label: const Text('批量下载'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListenableBuilder(
                          listenable: deps.downloads,
                          builder: (context, _) {
                            return ListView.separated(
                              controller: scrollController,
                              itemCount: tracks.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1, indent: 16),
                              itemBuilder: (context, index) {
                                final track = tracks[index];
                                final isDone =
                                    deps.downloads.isDownloaded(track.id);
                                final task = deps.downloads.getTask(track.id);
                                return ListTile(
                                  leading: CircleAvatar(
                                    radius: 16,
                                    backgroundColor:
                                        theme.colorScheme.primary.withAlpha(32),
                                    child: Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    [
                                      if (track.format != null)
                                        track.format!.toUpperCase(),
                                      track.formattedDuration,
                                      if (track.formattedSize.isNotEmpty)
                                        track.formattedSize,
                                    ].join(' · '),
                                  ),
                                  trailing: isDone
                                      ? const Icon(
                                          Icons.download_done_rounded,
                                          color: Color(0xFF34D399),
                                        )
                                      : (task != null && task.isActive)
                                          ? SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                value: task.progress > 0
                                                    ? task.progress
                                                    : null,
                                              ),
                                            )
                                          : IconButton(
                                              icon: const Icon(
                                                Icons.download_rounded,
                                              ),
                                              onPressed: () {
                                                deps.downloads
                                                    .enqueueDownload(track);
                                              },
                                            ),
                                  onTap: () {
                                    deps.player.playQueue(
                                      tracks,
                                      startIndex: index,
                                    );
                                    Navigator.pop(context);
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
