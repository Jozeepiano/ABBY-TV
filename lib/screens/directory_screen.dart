import 'package:flutter/material.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import 'player_screen.dart';
import 'sports_screen.dart';
import '../widgets/tv_controls.dart';

enum DirectoryMode { live, categories, favorites, movies, series }

class FavoriteChannels {
  FavoriteChannels._();

  static final Map<String, Channel> _items = <String, Channel>{};

  static List<Channel> get items => _items.values.toList(growable: false);

  static bool contains(Channel channel) => _items.containsKey(channel.id);

  static void toggle(Channel channel) {
    if (_items.containsKey(channel.id)) {
      _items.remove(channel.id);
    } else {
      _items[channel.id] = channel;
    }
  }
}

class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({
    super.key,
    required this.mode,
    this.category,
  });

  final DirectoryMode mode;
  final String? category;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final ChannelRepository _repository = ChannelRepository();
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<Channel>> _channelsFuture;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _channelsFuture = widget.mode == DirectoryMode.favorites
        ? Future<List<Channel>>.value(FavoriteChannels.items)
        : widget.mode == DirectoryMode.movies
            ? _repository.loadRemoteMovies()
            : _repository.loadChannels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _title {
    if (widget.mode == DirectoryMode.categories) return 'Categories';
    if (widget.mode == DirectoryMode.favorites) return 'My Library';
    if (widget.mode == DirectoryMode.movies) return 'Movies';
    if (widget.mode == DirectoryMode.series) return 'Series';
    return widget.category ?? 'Live TV';
  }

  bool _isMovieChannel(Channel channel) {
    final text = '${channel.category} ${channel.name}';
    return RegExp(
      r'\b(movie|movies|film|films|cinema|cinemas)\b',
      caseSensitive: false,
    ).hasMatch(text);
  }

  bool _isSeriesChannel(Channel channel) {
    final text = '${channel.category} ${channel.name}';
    return RegExp(
      r'\b(series|tv show|tv shows|television series|serial|serials|soap opera|soaps)\b',
      caseSensitive: false,
    ).hasMatch(text);
  }

  bool _isSportsChannel(Channel channel) => RegExp(
    r'\bsports?\b',
    caseSensitive: false,
  ).hasMatch(channel.category);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (widget.mode == DirectoryMode.live && widget.category == null)
            IconButton(
              tooltip: 'Sports channels',
              icon: const Icon(Icons.sports_soccer_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SportsScreen()),
              ),
            ),
          const TvExitButton(compact: true),
        ],
      ),
      body: FutureBuilder<List<Channel>>(
        future: _channelsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Channels hazikuweza kupakiwa. Tafadhali jaribu tena.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final channels = snapshot.data ?? const <Channel>[];
          if (widget.mode == DirectoryMode.categories) {
            final categories = channels.map((item) => item.category).toSet().toList()..sort();
            if (categories.isEmpty) {
              return const Center(child: Text('Hakuna categories zilizopatikana.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final count = channels.where((item) => item.category == category).length;
                return Card(
                  child: ListTile(
                    autofocus: index == 0,
                    leading: const Icon(Icons.folder_open_rounded),
                    title: Text(category),
                    subtitle: Text('$count channels'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DirectoryScreen(
                          mode: DirectoryMode.live,
                          category: category,
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }

          final visible = channels.where((channel) {
            final matchesCategory = widget.category == null || channel.category == widget.category;
            final matchesMode = widget.mode == DirectoryMode.movies
                ? _isMovieChannel(channel)
                : widget.mode == DirectoryMode.series
                    ? _isSeriesChannel(channel)
                    : widget.mode == DirectoryMode.live && widget.category == null
                        ? !_isMovieChannel(channel) &&
                            !_isSeriesChannel(channel) &&
                            !_isSportsChannel(channel)
                        : true;
            final query = _search.toLowerCase();
            final matchesSearch = channel.name.toLowerCase().contains(query) ||
                channel.category.toLowerCase().contains(query);
            return matchesCategory && matchesMode && matchesSearch;
          }).toList(growable: false);

          if (widget.mode == DirectoryMode.favorites && visible.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border_rounded, size: 48, color: Color(0xFF8B7CFF)),
                    SizedBox(height: 12),
                    Text('My Library bado haina channels.'),
                    SizedBox(height: 6),
                    Text('Fungua Live TV na bonyeza alama ya bookmark kuhifadhi channel.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60)),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value.trim()),
                  decoration: InputDecoration(
                    hintText: widget.mode == DirectoryMode.movies
                        ? 'Search movie channels...'
                        : widget.mode == DirectoryMode.series
                            ? 'Search series channels...'
                            : 'Search channels...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.isEmpty ? null : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Text(
                            widget.mode == DirectoryMode.movies
                                ? 'Hakuna movie TV channels zilizopatikana kwenye playlist.'
                                : widget.mode == DirectoryMode.series
                                    ? 'Hakuna series TV channels zilizopatikana kwenye playlist.'
                                    : 'Hakuna channel iliyopatikana.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final channel = visible[index];
                          final saved = FavoriteChannels.contains(channel);
                          return Card(
                            child: ListTile(
                              autofocus: index == 0,
                              leading: channel.logoUrl == null
                                  ? const Icon(Icons.live_tv_rounded)
                                  : Image.network(
                                      channel.logoUrl!,
                                      width: 42,
                                      height: 42,
                                      cacheWidth: 84,
                                      cacheHeight: 84,
                                      filterQuality: FilterQuality.low,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.live_tv_rounded),
                                    ),
                              title: Text(channel.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                              subtitle: Text([
                                channel.category,
                                if (channel.nowPlaying != null && channel.nowPlaying!.isNotEmpty)
                                  'Now: ${channel.nowPlaying}',
                                if (channel.nextPlaying != null && channel.nextPlaying!.isNotEmpty)
                                  'Next: ${channel.nextPlaying}',
                              ].join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: IconButton(
                                tooltip: saved ? 'Remove from My Library' : 'Save to My Library',
                                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border_rounded),
                                onPressed: () => setState(() => FavoriteChannels.toggle(channel)),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel)),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
