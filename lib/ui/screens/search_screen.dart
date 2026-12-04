import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/models/track.dart';
import 'package:sound_harbor/sources/source_registry.dart';
import 'package:sound_harbor/ui/app_theme.dart';
import 'package:sound_harbor/ui/widgets/track_tile.dart';

class _BrowseCategory {
  const _BrowseCategory({
    required this.title,
    required this.query,
    required this.colors,
    required this.icon,
  });

  final String title;
  final String query;
  final List<Color> colors;
  final IconData icon;
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  static const List<_BrowseCategory> _categories = [
    _BrowseCategory(
      title: 'Lo-Fi 专注',
      query: 'Lo-Fi Beats',
      colors: [Color(0xFFFF375F), Color(0xFF9F1239)],
      icon: Icons.headphones_rounded,
    ),
    _BrowseCategory(
      title: '古典钢琴',
      query: 'Classical Piano',
      colors: [Color(0xFF5E5CE6), Color(0xFF312E81)],
      icon: Icons.piano_rounded,
    ),
    _BrowseCategory(
      title: '深夜助眠',
      query: 'Ambient Sleep',
      colors: [Color(0xFF0A84FF), Color(0xFF1E3A8A)],
      icon: Icons.nightlight_round,
    ),
    _BrowseCategory(
      title: '爵士蓝调',
      query: 'Jazz',
      colors: [Color(0xFFFF9F0A), Color(0xFF9A3412)],
      icon: Icons.music_note_rounded,
    ),
    _BrowseCategory(
      title: '民谣吉他',
      query: 'Acoustic Guitar',
      colors: [Color(0xFF30D158), Color(0xFF14532D)],
      icon: Icons.audiotrack_rounded,
    ),
    _BrowseCategory(
      title: '合成波电子',
      query: 'Synthwave',
      colors: [Color(0xFFBF5AF2), Color(0xFF581C87)],
      icon: Icons.electric_bolt_rounded,
    ),
    _BrowseCategory(
      title: '自然白噪音',
      query: 'Rain Nature',
      colors: [Color(0xFF32ADE6), Color(0xFF0C4A6E)],
      icon: Icons.water_drop_rounded,
    ),
    _BrowseCategory(
      title: '贝多芬精选',
      query: 'Beethoven',
      colors: [Color(0xFFFF453A), Color(0xFF7F1D1D)],
      icon: Icons.album_rounded,
    ),
  ];

  String? _selectedSourceId;
  bool _searching = false;
  bool _hasSearched = false;
  int _searchRequest = 0;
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
    final request = ++_searchRequest;
    setState(() {
      final selected = _selectedSourceId;
      if (selected != null && !deps.registry.isSourceEnabled(selected)) {
        _selectedSourceId = null;
      }
      _searching = true;
      _hasSearched = true;
    });
    final sourceId = _selectedSourceId;

    await deps.database.saveSearchQuery(query);
    final res = await deps.registry.searchAll(
      query,
      onlySourceId: sourceId,
    );
    final history = await deps.database.getSearchHistory();

    if (mounted && request == _searchRequest) {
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
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);
    final groupSurface = AppTheme.surfaceGroup(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '搜索',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: groupSurface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppTheme.offlineGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '手机直连多音源',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: groupSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _runSearch,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      hintText: '艺人、歌曲、纯音乐或助眠音频',
                      hintStyle: TextStyle(fontSize: 15, color: secondaryText),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: secondaryText,
                        size: 21,
                      ),
                      suffixIcon: _controller.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.cancel_rounded,
                                size: 19,
                                color: secondaryText,
                              ),
                              onPressed: () {
                                _controller.clear();
                                setState(() {
                                  _searchRequest++;
                                  _searching = false;
                                  _hasSearched = false;
                                  _result = null;
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ListenableBuilder(
                listenable: deps.registry,
                builder: (context, _) {
                  final infos = deps.registry.sourceInfos;
                  return SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _SourceFilterPill(
                          label: '全部音源',
                          selected: _selectedSourceId == null,
                          crimson: crimson,
                          onTap: () {
                            setState(() => _selectedSourceId = null);
                            if (_hasSearched) _runSearch(_controller.text);
                          },
                        ),
                        for (final info in infos)
                          if (info.enabled)
                            _SourceFilterPill(
                              label: info.name,
                              selected: _selectedSourceId == info.id,
                              crimson: crimson,
                              onTap: () {
                                setState(() => _selectedSourceId = info.id);
                                if (_hasSearched) _runSearch(_controller.text);
                              },
                            ),
                      ],
                    ),
                  );
                },
              ),
            ),
            ..._buildContentSlivers(context),
            const SliverToBoxAdapter(child: SizedBox(height: 155)),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContentSlivers(BuildContext context) {
    final deps = AppScope.of(context);
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);

    if (_searching) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: crimson),
                const SizedBox(height: 14),
                Text(
                  '正在搜索歌曲…',
                  style: TextStyle(color: secondaryText),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    if (!_hasSearched || _result == null) {
      return [
        if (_history.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
              child: Row(
                children: [
                  const Text(
                    '最近搜索',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () async {
                      await deps.database.clearSearchHistory();
                      if (mounted) {
                        setState(() => _history = const []);
                      }
                    },
                    child: Text('清除', style: TextStyle(color: crimson)),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in _history)
                    ActionChip(
                      label: Text(item),
                      backgroundColor: AppTheme.surfaceGroup(context),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onPressed: () => _runSearch(item),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Text(
              '浏览分类',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.65,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, idx) {
                final cat = _categories[idx];
                return InkWell(
                  onTap: () => _runSearch(cat.query),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: cat.colors,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -8,
                          bottom: -8,
                          child: Icon(
                            cat.icon,
                            size: 62,
                            color: Colors.white.withAlpha(42),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          bottom: 11,
                          right: 12,
                          child: Text(
                            cat.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: _categories.length,
            ),
          ),
        ),
      ];
    }

    final result = _result!;
    final tracks = result.tracks;

    if (tracks.isEmpty) {
      final errors = result.errorsBySource;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off_rounded, size: 48, color: secondaryText),
                  const SizedBox(height: 12),
                  Text(
                    errors.isEmpty ? '未找到相关曲目' : '搜索未返回结果',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    errors.isEmpty
                        ? '试试其他关键词或切换上方音源。'
                        : errors.entries.map((entry) {
                            final name = deps.registry.getById(entry.key)
                                ?.info.name;
                            return '${name ?? entry.key}：${entry.value}';
                          }).join('\n'),
                    style: TextStyle(fontSize: 13, color: secondaryText),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final singlePlayableTracks =
        tracks.where((t) => !t.isCollection).toList(growable: false);

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '最佳匹配 · 共 ${tracks.length} 首',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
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
                    color: Color(0xFFFF9F0A),
                  ),
                ),
            ],
          ),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final Track track = tracks[index];
            return TrackTile(
              track: track,
              showDivider: index < tracks.length - 1,
              onPlay: () {
                if (!track.isCollection) {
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
          childCount: tracks.length,
        ),
      ),
    ];
  }
}

class _SourceFilterPill extends StatelessWidget {
  const _SourceFilterPill({
    required this.label,
    required this.selected,
    required this.crimson,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color crimson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? crimson : AppTheme.surfaceGroup(context),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppTheme.secondaryText(context),
            ),
          ),
        ),
      ),
    );
  }
}
