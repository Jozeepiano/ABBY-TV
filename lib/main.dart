import 'package:flutter/material.dart';

import 'data/channel_repository.dart';
import 'models/channel.dart';
import 'screens/player_screen.dart';

void main() => runApp(const AbbyTvApp());

class AbbyTvApp extends StatelessWidget {
  const AbbyTvApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ABBY TV',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF080D18),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF18B6A4),
            brightness: Brightness.dark,
            surface: const Color(0xFF111A2A),
          ),
        ),
        home: const AbbyHomePage(),
      );
}

class AbbyHomePage extends StatefulWidget {
  const AbbyHomePage({super.key});

  @override
  State<AbbyHomePage> createState() => _AbbyHomePageState();
}

class _AbbyHomePageState extends State<AbbyHomePage> {
  final _repository = ChannelRepository();
  final _searchController = TextEditingController();
  late Future<List<Channel>> _channelsFuture;
  String _search = '';
  String _selectedCategory = 'All';
  bool _loadingPlaylist = false;

  @override
  void initState() {
    super.initState();
    _channelsFuture = _repository.loadChannels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() => _channelsFuture = _repository.loadChannels());
  }

  Future<void> _openPlaylistSettings() async {
    final controller = TextEditingController(text: await _repository.getPlaylistUrl());
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Playlist ya ABBY TV'),
        content: SizedBox(
          width: 520,
          child: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'M3U / M3U8 playlist URL',
                hintText: 'https://example.com/playlist.m3u',
                helperText: 'Tumia playlist unayomiliki au uliyoidhinishwa kutumia.',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return null;
                final uri = Uri.tryParse(text);
                if (uri == null || !uri.hasAuthority ||
                    (uri.scheme != 'https' && uri.scheme != 'http')) {
                  return 'URL lazima ianze na https:// au http://';
                }
                return null;
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ghairi'),
          ),
          TextButton(
            onPressed: () {
              controller.clear();
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Ondoa playlist'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Hifadhi'),
          ),
        ],
      ),
    );
    if (saved == true) {
      try {
        await _repository.savePlaylistUrl(controller.text);
        _reload();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Playlist imehifadhiwa. Inapakia channel...')),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Imeshindikana kuhifadhi: $error')),
          );
        }
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Channel>>(
          future: _channelsFuture,
          builder: (context, snapshot) {
            final channels = snapshot.data ?? const <Channel>[];
            final categories = ['All', ...channels.map((c) => c.category).toSet().toList()..sort()];
            final filtered = channels.where((channel) {
              final query = _search.toLowerCase();
              final matchesSearch = channel.name.toLowerCase().contains(query) ||
                  channel.category.toLowerCase().contains(query);
              final matchesCategory = _selectedCategory == 'All' || channel.category == _selectedCategory;
              return matchesSearch && matchesCategory;
            }).toList();

            return Row(
              children: [
                if (wide) _sideNavigation(),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(wide ? 36 : 18, 22, wide ? 36 : 18, 28),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _topBar(wide),
                            const SizedBox(height: 26),
                            _hero(wide),
                            const SizedBox(height: 26),
                            Row(
                              children: [
                                const Text('Channels', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                                const SizedBox(width: 10),
                                Text('${channels.length}', style: const TextStyle(color: Color(0xFF42CDBB), fontWeight: FontWeight.w800)),
                                const Spacer(),
                                Text(
                                  snapshot.hasError ? 'PLAYLIST ERROR' : (channels.any((c) => c.streamUrl != null) ? 'PLAYABLE SOURCES' : 'CATALOGUE ONLY'),
                                  style: TextStyle(
                                    color: snapshot.hasError ? Colors.redAccent : const Color(0xFFE2B45B),
                                    fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (channels.isNotEmpty) _categoryFilters(categories),
                            const SizedBox(height: 14),
                            if (snapshot.connectionState == ConnectionState.waiting)
                              const Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(child: CircularProgressIndicator()),
                              )
                            else if (snapshot.hasError)
                              _message('Imeshindikana kupakia playlist. Hakiki URL na internet kisha bonyeza Refresh.\n\n${snapshot.error}')
                            else if (filtered.isEmpty)
                              _message('Hakuna channel zinazolingana na utafutaji wako.')
                            else
                              _channelGrid(filtered, wide),
                            if (!wide) ...[
                              const SizedBox(height: 22),
                              _mobileNavigation(),
                            ],
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sideNavigation() => Container(
        width: 210,
        padding: const EdgeInsets.fromLTRB(20, 28, 14, 20),
        decoration: const BoxDecoration(
          color: Color(0xFF0D1422),
          border: Border(right: BorderSide(color: Color(0xFF1D2A3D))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _brand(),
            const SizedBox(height: 42),
            const ListTile(leading: Icon(Icons.home_rounded), title: Text('Home')),
            const ListTile(leading: Icon(Icons.live_tv_rounded), title: Text('Live TV')),
            const ListTile(leading: Icon(Icons.category_rounded), title: Text('Categories')),
            const Spacer(),
            const Text('YOUR ENTERTAINMENT. YOUR WORLD.',
                style: TextStyle(color: Color(0xFF718096), fontSize: 9, height: 1.5)),
          ],
        ),
      );

  Widget _brand() => Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(colors: [Color(0xFF18B6A4), Color(0xFF2676D9)]),
          ),
          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
        ),
        const SizedBox(width: 10),
        const Text('ABBY TV', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1)),
      ]);

  Widget _topBar(bool wide) => Row(children: [
        if (!wide) ...[_brand(), const Spacer()]
        else ...[
          const Text('Discover', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const Spacer(),
        ],
        SizedBox(
          width: wide ? 260 : 46,
          child: wide
              ? TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search channels',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: const Color(0xFF111A2A),
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                )
              : IconButton(onPressed: () => _showSearch(), icon: const Icon(Icons.search_rounded)),
        ),
        IconButton(
          tooltip: 'Playlist settings',
          onPressed: _openPlaylistSettings,
          icon: const Icon(Icons.playlist_add_rounded),
        ),
        IconButton(
          tooltip: 'Refresh channels',
          onPressed: _reload,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ]);

  void _showSearch() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tafuta channel'),
        content: TextField(
          autofocus: true,
          onChanged: (value) => setState(() => _search = value),
          decoration: const InputDecoration(hintText: 'Andika jina la channel'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Funga'))],
      ),
    );
  }

  Widget _hero(bool wide) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(wide ? 32 : 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF123B4B), Color(0xFF172849), Color(0xFF171D32)],
          ),
          border: Border.all(color: const Color(0xFF285064)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('LIVE ENTERTAINMENT', style: TextStyle(color: Color(0xFF65E5D5), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
          const SizedBox(height: 16),
          Text('YOUR ENTERTAINMENT.\nYOUR WORLD.', style: TextStyle(fontSize: wide ? 34 : 26, height: 1.12, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          const Text('Live television on your TV Box, Android TV and phone.',
              style: TextStyle(color: Color(0xFFB6C7D8), fontSize: 14, height: 1.5)),
          const SizedBox(height: 18),
          Wrap(spacing: 10, children: [
            FilledButton.icon(
              onPressed: _openPlaylistSettings,
              icon: const Icon(Icons.add_link_rounded),
              label: const Text('Add playlist'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF18B6A4), foregroundColor: const Color(0xFF06131B)),
            ),
            OutlinedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh'),
            ),
          ]),
        ]),
      );

  Widget _categoryFilters(List<String> categories) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: categories.map((category) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category),
              selected: _selectedCategory == category,
              onSelected: (_) => setState(() => _selectedCategory = category),
            ),
          )).toList(),
        ),
      );

  Widget _message(String message) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
        decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF202D40))),
        child: Column(children: [
          const Icon(Icons.live_tv_rounded, size: 42, color: Color(0xFF42CDBB)),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB6C1D1), height: 1.5, fontSize: 13)),
          const SizedBox(height: 14),
          OutlinedButton.icon(onPressed: _openPlaylistSettings, icon: const Icon(Icons.playlist_add), label: const Text('Playlist settings')),
        ]),
      );

  Widget _channelGrid(List<Channel> channels, bool wide) => Wrap(
        spacing: 12,
        runSpacing: 12,
        children: channels.map((channel) => SizedBox(
          width: wide ? 190 : 145,
          child: InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel))),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF202D40))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (channel.logoUrl != null && channel.logoUrl!.isNotEmpty)
                  SizedBox(height: 38, child: Image.network(channel.logoUrl!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.live_tv, size: 30, color: Color(0xFF42CDBB))))
                else
                  const Icon(Icons.live_tv_rounded, size: 30, color: Color(0xFF42CDBB)),
                const SizedBox(height: 12),
                Text(channel.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(channel.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 11)),
                const SizedBox(height: 8),
                Text(
                  channel.streamUrl != null ? 'PLAY' : 'NO STREAM SOURCE',
                  style: TextStyle(color: channel.streamUrl != null ? const Color(0xFF42CDBB) : const Color(0xFFE2B45B), fontSize: 9, fontWeight: FontWeight.w800),
                ),
              ]),
            ),
          ),
        )).toList(),
      );

  Widget _mobileNavigation() => const SizedBox.shrink();
}
