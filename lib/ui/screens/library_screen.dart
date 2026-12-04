import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/playlist.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/ui/widgets/track_tile.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<Track> _favorites = const [];
  List<Playlist> _playlists = const [];
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  Future<void> _reload() async {
    final deps = AppScope.of(context);
    final favs = await deps.database.getFavorites();
    final pls = await deps.database.getPlaylists();
    if (mounted) {
      setState(() {
        _favorites = favs;
        _playlists = pls;
        _loading = false;
      });
    }
  }

  Future<void> _createPlaylistDialog() async {
    final controller = TextEditingController();
    final deps = AppScope.of(context);
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建本地歌单'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '例如：深夜助眠、学习纯音乐',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('创建'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (created != null && created.isNotEmpty) {
      await deps.database.createPlaylist(created);
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '我的曲库与歌单',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reload,
          ),
          IconButton(
            tooltip: '新建歌单',
            icon: const Icon(Icons.playlist_add_rounded),
            onPressed: _createPlaylistDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: Row(
                      children: [
                        Text(
                          '自建歌单 (${_playlists.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _createPlaylistDialog,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('新建歌单'),
                        ),
                      ],
                    ),
                  ),
                  if (_playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('暂无自建歌单，点击右上角「+」即可创建并离线管理。'),
                      ),
                    )
                  else
                    for (final pl in _playlists)
                      Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.colorScheme.outline.withAlpha(70),
                          ),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.primary.withAlpha(32),
                            child: Icon(
                              Icons.queue_music_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            pl.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text('${pl.trackCount} 首歌曲'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              await deps.database.deletePlaylist(pl.id);
                              await _reload();
                            },
                          ),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    _PlaylistDetailScreen(playlist: pl),
                              ),
                            );
                            await _reload();
                          },
                        ),
                      ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 6),
                    child: Row(
                      children: [
                        Text(
                          '我喜欢的音乐 (${_favorites.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        if (_favorites.isNotEmpty)
                          TextButton.icon(
                            onPressed: () => deps.player.playQueue(_favorites),
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: const Text('全部播放'),
                          ),
                      ],
                    ),
                  ),
                  if (_favorites.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('还没有收藏歌曲，可在搜歌列表或播放页点击红心收藏。'),
                      ),
                    )
                  else
                    for (var i = 0; i < _favorites.length; i++)
                      TrackTile(
                        track: _favorites[i],
                        onPlay: () => deps.player.playQueue(
                          _favorites,
                          startIndex: i,
                        ),
                      ),
                ],
              ),
            ),
    );
  }
}

class _PlaylistDetailScreen extends StatefulWidget {
  const _PlaylistDetailScreen({required this.playlist});

  final Playlist playlist;

  @override
  State<_PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<_PlaylistDetailScreen> {
  List<Track> _tracks = const [];
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    final deps = AppScope.of(context);
    final list = await deps.database.getPlaylistTracks(widget.playlist.id);
    if (mounted) {
      setState(() {
        _tracks = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist.name),
        actions: [
          if (_tracks.isNotEmpty)
            TextButton.icon(
              onPressed: () => deps.player.playQueue(_tracks),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('全部播放'),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tracks.isEmpty
              ? const Center(child: Text('这个歌单还是空的'))
              : ListView.builder(
                  itemCount: _tracks.length,
                  itemBuilder: (context, index) {
                    final track = _tracks[index];
                    return TrackTile(
                      track: track,
                      onPlay: () => deps.player.playQueue(
                        _tracks,
                        startIndex: index,
                      ),
                      trailingExtra: IconButton(
                        tooltip: '从歌单移除',
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        onPressed: () async {
                          await deps.database.removeTrackFromPlaylist(
                            widget.playlist.id,
                            track.id,
                          );
                          await _load();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
