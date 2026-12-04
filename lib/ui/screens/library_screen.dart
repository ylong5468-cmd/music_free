import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/playlist.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/ui/app_theme.dart';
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
        title: const Text('新建歌单'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '例如：深夜纯音乐、通勤歌单',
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
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);
    final separatorColor = AppTheme.separator(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _loading
            ? Center(child: CircularProgressIndicator(color: crimson))
            : RefreshIndicator(
                color: crimson,
                onRefresh: _reload,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                        child: Row(
                          children: [
                            Text(
                              '资料库',
                              style: Theme.of(context).textTheme.headlineLarge,
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _createPlaylistDialog,
                              icon: Icon(Icons.add_rounded, color: crimson),
                              label: Text(
                                '新建歌单',
                                style: TextStyle(
                                  color: crimson,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => _FavoritesScreen(
                                      tracks: _favorites,
                                    ),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.favorite_rounded,
                                      color: crimson,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 14),
                                    const Expanded(
                                      child: Text(
                                        '我喜欢的音乐',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${_favorites.length}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: secondaryText,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: secondaryText,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Divider(
                              height: 0.5,
                              thickness: 0.5,
                              indent: 38,
                              color: separatorColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 22, 16, 12),
                        child: Text(
                          '自建歌单',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                    ),
                    if (_playlists.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceGroup(context),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '暂无自建歌单，点击右上角「新建歌单」即可整理你的专属曲库。',
                              style: TextStyle(color: secondaryText),
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 14,
                            childAspectRatio: 0.78,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final pl = _playlists[index];
                              final grad = AppTheme.artworkGradient(
                                'pl_${pl.id}_${pl.name}',
                              );
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          _PlaylistDetailScreen(playlist: pl),
                                    ),
                                  );
                                  await _reload();
                                },
                                onLongPress: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('删除歌单'),
                                      content: Text('确定删除「${pl.name}」吗？'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: const Text('取消'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: const Text('删除'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    await deps.database.deletePlaylist(pl.id);
                                    await _reload();
                                  }
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 1,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: grad,
                                          ),
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.queue_music_rounded,
                                            size: 46,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      pl.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${pl.trackCount} 首歌曲',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            childCount: _playlists.length,
                          ),
                        ),
                      ),
                    if (_favorites.isNotEmpty) ...[
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 26, 16, 8),
                          child: Text(
                            '最近喜欢',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => TrackTile(
                            track: _favorites[index],
                            showDivider: index < _favorites.length - 1,
                            onPlay: () => deps.player.playQueue(
                              _favorites,
                              startIndex: index,
                            ),
                          ),
                          childCount: _favorites.length,
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 155)),
                  ],
                ),
              ),
      ),
    );
  }
}

class _FavoritesScreen extends StatelessWidget {
  const _FavoritesScreen({required this.tracks});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final crimson = AppTheme.crimson(context);

    return Scaffold(
      appBar: AppBar(title: const Text('我喜欢的音乐')),
      body: tracks.isEmpty
          ? const Center(child: Text('还没有收藏歌曲'))
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.surfaceGroup(context),
                              foregroundColor: crimson,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => deps.player.playQueue(tracks),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('播放'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.surfaceGroup(context),
                              foregroundColor: crimson,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              final shuffled = List.of(tracks)
                                ..shuffle(Random());
                              deps.player.playQueue(shuffled);
                            },
                            icon: const Icon(Icons.shuffle_rounded, size: 20),
                            label: const Text('随机播放'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => TrackTile(
                      track: tracks[index],
                      showDivider: index < tracks.length - 1,
                      onPlay: () => deps.player.playQueue(
                        tracks,
                        startIndex: index,
                      ),
                    ),
                    childCount: tracks.length,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 60)),
              ],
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
    final crimson = AppTheme.crimson(context);
    final grad = AppTheme.artworkGradient(
      'pl_${widget.playlist.id}_${widget.playlist.name}',
    );

    return Scaffold(
      appBar: AppBar(title: Text(widget.playlist.name)),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: crimson))
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
                    child: Column(
                      children: [
                        Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: grad,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(80),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.queue_music_rounded,
                              size: 68,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.playlist.name,
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_tracks.length} 首歌曲 · 本地歌单',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.secondaryText(context),
                          ),
                        ),
                        if (_tracks.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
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
                                  onPressed: () =>
                                      deps.player.playQueue(_tracks),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('播放'),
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
                                  onPressed: () {
                                    final shuffled = List.of(_tracks)
                                      ..shuffle(Random());
                                    deps.player.playQueue(shuffled);
                                  },
                                  icon: const Icon(
                                    Icons.shuffle_rounded,
                                    size: 20,
                                  ),
                                  label: const Text('随机播放'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_tracks.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: Text('这个歌单还是空的')),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final track = _tracks[index];
                        return TrackTile(
                          track: track,
                          showDivider: index < _tracks.length - 1,
                          onPlay: () => deps.player.playQueue(
                            _tracks,
                            startIndex: index,
                          ),
                          trailingExtra: IconButton(
                            tooltip: '从歌单移除',
                            icon: Icon(
                              Icons.remove_circle_outline_rounded,
                              color: AppTheme.secondaryText(context),
                            ),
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
                      childCount: _tracks.length,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 60)),
              ],
            ),
    );
  }
}
