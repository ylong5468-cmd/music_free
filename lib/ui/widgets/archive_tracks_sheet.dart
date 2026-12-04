import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/ui/app_theme.dart';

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
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);
    final grad = AppTheme.artworkGradient(widget.collectionItem.id);
    final hasArt = widget.collectionItem.artworkUrl != null &&
        widget.collectionItem.artworkUrl!.isNotEmpty;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4.5,
              decoration: BoxDecoration(
                color: AppTheme.separator(context),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(colors: grad),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(70),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: hasArt
                          ? Image.network(
                              widget.collectionItem.artworkUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.album_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                            )
                          : const Icon(
                              Icons.album_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.collectionItem.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.collectionItem.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: crimson,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Internet Archive · 免费公有领域合集',
                          style: TextStyle(fontSize: 12, color: secondaryText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Track>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: crimson),
                          const SizedBox(height: 12),
                          Text(
                            '正在解析合集音轨列表...',
                            style: TextStyle(color: secondaryText),
                          ),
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
                            Icon(
                              Icons.error_outline_rounded,
                              size: 42,
                              color: secondaryText,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '解析失败：${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _future = deps.registry
                                      .resolveTracks(widget.collectionItem);
                                });
                              },
                              child: const Text('重新获取'),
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
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: crimson,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: tracks.isEmpty
                                    ? null
                                    : () {
                                        deps.player.playQueue(tracks);
                                        Navigator.pop(context);
                                      },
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
                                  backgroundColor:
                                      AppTheme.surfaceGroup(context),
                                  foregroundColor: crimson,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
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
                                icon: const Icon(Icons.cloud_download_outlined),
                                label: Text(
                                  '全部下载 (${tracks.length})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 0.5),
                      Expanded(
                        child: ListenableBuilder(
                          listenable: deps.downloads,
                          builder: (context, _) {
                            return ListView.separated(
                              controller: scrollController,
                              itemCount: tracks.length,
                              separatorBuilder: (_, __) => const Padding(
                                padding: EdgeInsets.only(left: 52, right: 16),
                                child: Divider(height: 0.5),
                              ),
                              itemBuilder: (context, index) {
                                final track = tracks[index];
                                final isDone =
                                    deps.downloads.isDownloaded(track.id);
                                final task = deps.downloads.getTask(track.id);
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 2,
                                  ),
                                  leading: SizedBox(
                                    width: 24,
                                    child: Text(
                                      '${index + 1}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  subtitle: Text(
                                    [
                                      if (track.format != null)
                                        track.format!.toUpperCase(),
                                      track.formattedDuration,
                                      if (track.formattedSize.isNotEmpty)
                                        track.formattedSize,
                                    ].join(' · '),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: secondaryText,
                                    ),
                                  ),
                                  trailing: isDone
                                      ? const Icon(
                                          Icons.check_circle_rounded,
                                          color: AppTheme.offlineGreen,
                                          size: 20,
                                        )
                                      : (task != null && task.isActive)
                                          ? SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: crimson,
                                                value: task.progress > 0
                                                    ? task.progress
                                                    : null,
                                              ),
                                            )
                                          : IconButton(
                                              icon: Icon(
                                                Icons.cloud_download_outlined,
                                                color: crimson,
                                                size: 20,
                                              ),
                                              onPressed: () => deps.downloads
                                                  .enqueueDownload(track),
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
