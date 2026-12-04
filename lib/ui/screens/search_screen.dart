import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/source_registry.dart';
import 'package:sound_harbor/ui/widgets/track_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  static const List<String> _quickKeywords = [
    'Lo-Fi Beats',
    'Classical Piano',
    'Ambient Sleep',
    'Jazz',
    'Acoustic Guitar',
    'Synthwave',
    'Rain Nature',
    'Beethoven',
  ];

  String? _selectedSourceId;
  bool _searching = false;
  bool _hasSearched = false;
  SearchAggregateResult? _result;
  List<String> _history = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final deps = AppScope.of(context);
    final list = await deps.database.getSearchHistory();
    if (mounted) {
      setState(() => _history = list);
    }
  }

  Future<void> _runSearch(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return;

    _focusNode.unfocus();
    _controller.text = query;
    _controller.selection = TextSelection.collapsed(offset: query.length);

    final deps = AppScope.of(context);
    setState(() {
      _searching = true;
      _hasSearched = true;
    });

    await deps.database.saveSearchQuery(query);
    final res = await deps.registry.searchAll(
      query,
      onlySourceId: _selectedSourceId,
    );
    final history = await deps.database.getSearchHistory();

    if (mounted) {
      setState(() {
        _searching = false;
        _result = res;
        _history = history;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.waves_rounded, color: Color(0xFF2DD4BF)),
            SizedBox(width: 8),
            Text(
              '声屿 · 多源搜歌',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(28),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '纯手机直连',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              textInputAction: TextInputAction.search,
              onSubmitted: _runSearch,
              decoration: InputDecoration(
                hintText: '搜索歌名、歌手、曲风或助眠白噪音...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_controller.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 19),
                        onPressed: () {
                          _controller.clear();
                          setState(() {
                            _hasSearched = false;
                            _result = null;
                          });
                        },
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.arrow_forward_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      onPressed: () => _runSearch(_controller.text),
                    ),
                  ],
                ),
                filled: true,
                fillColor: theme.colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withAlpha(90),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline.withAlpha(90),
                  ),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          ListenableBuilder(
            listenable: deps.registry,
            builder: (context, _) {
              final infos = deps.registry.sourceInfos;
              return SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('全部已启用音源'),
                        selected: _selectedSourceId == null,
                        onSelected: (_) {
                          setState(() => _selectedSourceId = null);
                          if (_hasSearched) _runSearch(_controller.text);
                        },
                      ),
                    ),
                    for (final info in infos)
                      if (info.enabled)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(info.name),
                            selected: _selectedSourceId == info.id,
                            onSelected: (_) {
                              setState(() => _selectedSourceId = info.id);
                              if (_hasSearched) _runSearch(_controller.text);
                            },
                          ),
                        ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _buildBody(context),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final deps = AppScope.of(context);

    if (_searching) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('正在手机端并发检索多个免费音乐源...'),
          ],
        ),
      );
    }

    if (!_hasSearched || _result == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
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
                  Icons.phonelink_setup_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    '所有搜索与下载均在你的手机本地直连完成，无需部署任何服务器。点击搜索结果即可试听或免费缓存到本地。',
                    style: TextStyle(fontSize: 13, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '推荐探索关键词',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kw in _quickKeywords)
                ActionChip(
                  avatar: const Icon(Icons.explore_rounded, size: 16),
                  label: Text(kw),
                  onPressed: () => _runSearch(kw),
                ),
            ],
          ),
          if (_history.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Text(
                  '最近搜索',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () async {
                    await deps.database.clearSearchHistory();
                    if (mounted) {
                      setState(() => _history = const []);
                    }
                  },
                  child: const Text('清空'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in _history)
                  ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 16),
                    label: Text(item),
                    onPressed: () => _runSearch(item),
                  ),
              ],
            ),
          ],
        ],
      );
    }

    final result = _result!;
    final tracks = result.tracks;

    if (tracks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.music_off_rounded, size: 46),
              const SizedBox(height: 12),
              const Text('未找到匹配歌曲，建议尝试英文关键词或切换音源。'),
              if (result.errorsBySource.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  result.errorsBySource.entries
                      .map((e) => '${e.key}: ${e.value}')
                      .join(' · '),
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final singlePlayableTracks =
        tracks.where((t) => !t.requiresResolve).toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '找到 ${tracks.length} 条结果 · '
                  '${result.countsBySource.entries.map((e) => '${e.key}(${e.value})').join(' / ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withAlpha(160),
                  ),
                ),
              ),
              if (result.errorsBySource.isNotEmpty)
                Tooltip(
                  message: result.errorsBySource.entries
                      .map((e) => '${e.key}: ${e.value}')
                      .join('\n'),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Color(0xFFF59E0B),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: tracks.length,
            itemBuilder: (context, index) {
              final Track track = tracks[index];
              return TrackTile(
                track: track,
                onPlay: () {
                  if (!track.requiresResolve &&
                      singlePlayableTracks.isNotEmpty) {
                    deps.player.playTrack(
                      track,
                      contextQueue: singlePlayableTracks,
                    );
                  } else {
                    deps.player.playTrack(track);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
