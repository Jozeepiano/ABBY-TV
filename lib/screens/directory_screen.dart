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
    this.language = 'sw',
  });

  final DirectoryMode mode;
  final String? category;
  final String language;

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

  String _tr(String key) => ({
    'sw': {'live':'TV Mubashara','movies':'Filamu','series':'Vipindi','categories':'Makundi','favorites':'Vipendwa','search':'Tafuta chaneli...','movieSearch':'Tafuta filamu...'},
    'en': {'live':'Live TV','movies':'Movies','series':'Series','categories':'Categories','favorites':'My Library','search':'Search channels...','movieSearch':'Search movies...'},
    'fr': {'live':'TV en direct','movies':'Films','series':'Séries','categories':'Catégories','favorites':'Ma bibliothèque','search':'Rechercher des chaînes...','movieSearch':'Rechercher des films...'},
    'ar': {'live':'بث مباشر','movies':'أفلام','series':'مسلسلات','categories':'التصنيفات','favorites':'مكتبتي','search':'ابحث عن القنوات...','movieSearch':'ابحث عن الأفلام...'},
    'es': {'live':'TV en directo','movies':'Películas','series':'Series','categories':'Categorías','favorites':'Mi biblioteca','search':'Buscar canales...','movieSearch':'Buscar películas...'},
    'pt': {'live':'TV ao vivo','movies':'Filmes','series':'Séries','categories':'Categorias','favorites':'Minha biblioteca','search':'Pesquisar canais...','movieSearch':'Pesquisar filmes...'},
  }[language]?[key] ?? key);

  String get _title {
    if (widget.mode == DirectoryMode.categories) return _tr('categories');
    if (widget.mode == DirectoryMode.favorites) return _tr('favorites');
    if (widget.mode == DirectoryMode.movies) return _tr('movies');
    if (widget.mode == DirectoryMode.series) return _tr('series');
    return widget.category ?? _tr('live');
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
                          language: widget.language,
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
                        ? _tr('movieSearch')
                        : _tr('search'),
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
                                MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel, language: widget.language)),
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
