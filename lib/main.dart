import 'package:flutter/material.dart';

import 'data/channel_repository.dart';
import 'models/channel.dart';
import 'screens/player_screen.dart';

void main() => runApp(const AbbyTvApp());

class AbbyTvApp extends StatelessWidget {
  const AbbyTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
}

class AbbyHomePage extends StatefulWidget {
  const AbbyHomePage({super.key});

  @override
  State<AbbyHomePage> createState() => _AbbyHomePageState();
}

class _AbbyHomePageState extends State<AbbyHomePage> {
  final _repository = ChannelRepository();
  final _searchController = TextEditingController();
  int _selectedTab = 0;
  String _search = '';
  String _selectedCategory = 'All';
  late final Future<List<Channel>> _channelsFuture;
  late final Future<List<Map<String, dynamic>>> _streamfreeFuture;

  @override
  void initState() {
    super.initState();
    _channelsFuture = _repository.loadChannels();
    _streamfreeFuture = _repository.loadStreamfreeStreams();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide) _sideNavigation(),
            Expanded(
              child: FutureBuilder<List<Channel>>(
                future: _channelsFuture,
                builder: (context, snapshot) {
                  final channels = snapshot.data ?? const <Channel>[];
                  final categories = ['All', ...channels.map((c) => c.category).toSet().toList()..sort()];
                  final filtered = channels.where((channel) {
                    final matchesSearch = channel.name.toLowerCase().contains(_search.toLowerCase()) ||
                        channel.category.toLowerCase().contains(_search.toLowerCase());
                    final matchesCategory = _selectedCategory == 'All' || channel.category == _selectedCategory;
                    return matchesSearch && matchesCategory;
                  }).toList();
                  return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(wide ? 36 : 20, 24, wide ? 36 : 20, 28),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _topBar(wide),
                            const SizedBox(height: 28),
                            _hero(wide),
                            const SizedBox(height: 28),
                            _sectionTitle(filtered.length),
                            const SizedBox(height: 16),
                            _searchSection(),
                            const SizedBox(height: 14),
                            _categoryFilters(categories),
                            const SizedBox(height: 14),
                            if (snapshot.connectionState == ConnectionState.waiting)
                              const Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(child: CircularProgressIndicator()),
                              )
                            else if (snapshot.hasError)
                              _message('Imeshindikana kusoma channel guide. Tafadhali jaribu tena.')
                            else if (filtered.isEmpty)
                              _message('Bado hakuna channel zilizothibitishwa. Tutaongeza channel names na stream links halali baada ya uhakiki.')
                            else
                              _channelGrid(filtered, wide),
                            const SizedBox(height: 30),
                            _streamfreeSection(wide),
                            if (!wide) ...[
                              const SizedBox(height: 24),
                              _mobileNavigation(),
                            ],
                          ]),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _streamfreeSection(bool wide) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _streamfreeFuture,
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <Map<String, dynamic>>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('STREAMFREE LIVE', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            const Icon(Icons.circle, color: Color(0xFFE85D5D), size: 9),
            const Spacer(),
            Text(snapshot.connectionState == ConnectionState.waiting
                ? 'Inatafuta mechi…' : '${events.length} events',
              style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          const Text('Chagua mechi ili ABBY TV iombe stream halisi kutoka API.',
            style: TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          const SizedBox(height: 14),
          if (snapshot.connectionState == ConnectionState.waiting)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (snapshot.hasError)
            _message('Streamfree haipatikani kwa sasa: ${snapshot.error}')
          else if (events.isEmpty)
            _message('Hakuna mechi za Streamfree zilizorudishwa na server kwa sasa.')
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: events.map((event) {
                final category = (event['category'] ?? '').toString();
                final key = (event['stream_key'] ?? event['key'] ?? '').toString();
                final title = (event['name'] ?? event['title'] ??
                    [event['team1'], event['team2']].where((v) => v != null && v.toString().isNotEmpty).join(' vs ')).toString();
                final timestamp = event['match_timestamp']?.toString();
                final league = (event['league'] ?? category).toString();
                final enabled = category.isNotEmpty && key.isNotEmpty;
                return SizedBox(
                  width: wide ? 250 : 215,
                  child: InkWell(
                    onTap: !enabled ? null : () {
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(
                        channel: Channel(id: key, name: title.isEmpty ? 'Streamfree Live' : title,
                          category: league),
                        streamfreeCategory: category,
                        streamfreeKey: key,
                        matchTimestamp: timestamp,
                      )));
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF101827),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF26364D)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.sports_soccer_rounded, color: Color(0xFF42CDBB), size: 22),
                          const SizedBox(width: 8),
                          Expanded(child: Text(league, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF42CDBB), fontSize: 11, fontWeight: FontWeight.w700))),
                          if (event['viewers'] != null)
                            Text('${event['viewers']} watching', style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 9)),
                        ]),
                        const SizedBox(height: 13),
                        Text(title.isEmpty ? 'Live match' : title, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 12),
                        Row(children: [
                          Icon(enabled ? Icons.play_circle_fill_rounded : Icons.info_outline,
                            color: enabled ? const Color(0xFF42CDBB) : Colors.orangeAccent, size: 18),
                          const SizedBox(width: 7),
                          Text(enabled ? 'PLAY LIVE' : 'SOURCE DATA INCOMPLETE',
                            style: TextStyle(color: enabled ? const Color(0xFF42CDBB) : Colors.orangeAccent,
                              fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .5)),
                        ]),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      );
    },
  );

  Widget _sideNavigation() => Container(
    width: 218,
    padding: const EdgeInsets.fromLTRB(20, 28, 14, 20),
    decoration: const BoxDecoration(
      color: Color(0xFF0D1422),
      border: Border(right: BorderSide(color: Color(0xFF1D2A3D))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _brand(),
        const SizedBox(height: 46),
        _navItem(Icons.home_rounded, 'Home', 0),
        _navItem(Icons.live_tv_rounded, 'Live TV', 1),
        _navItem(Icons.category_rounded, 'Categories', 2),
        _navItem(Icons.favorite_rounded, 'Favorites', 3),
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

  Widget _navItem(IconData icon, String label, int index) {
    final active = _selectedTab == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        autofocus: index == 0,
        onTap: () => setState(() => _selectedTab = index),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF183B4B) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(icon, size: 19, color: active ? const Color(0xFF45D8C6) : const Color(0xFF9AA8BC)),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(color: active ? Colors.white : const Color(0xFFB6C1D1), fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }

  Widget _topBar(bool wide) => Row(children: [
    if (!wide) ...[_brand(), const Spacer()]
    else ...[
      const Text('Discover', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      const Spacer(),
    ],
    SizedBox(
      width: wide ? 270 : 48,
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
        : IconButton(
            onPressed: () => setState(() => _selectedTab = 2),
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
          ),
    ),
  ]);

  Widget _hero(bool wide) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(wide ? 34 : 24),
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
      const SizedBox(height: 18),
      Text('YOUR ENTERTAINMENT.\nYOUR WORLD.',
        style: TextStyle(fontSize: wide ? 34 : 27, height: 1.12, fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      const Text('Live television on your TV Box, Android TV and phone.',
        style: TextStyle(color: Color(0xFFB6C7D8), fontSize: 14, height: 1.5)),
      const SizedBox(height: 20),
      FilledButton.icon(
        onPressed: () => setState(() => _selectedTab = 1),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Explore Live TV'),
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF18B6A4), foregroundColor: const Color(0xFF06131B)),
      ),
    ]),
  );

  Widget _searchSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Tafuta channel',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (value) => setState(() => _search = value.trim()),
        decoration: InputDecoration(
          hintText: 'Andika jina la channel au category...',
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF42CDBB)),
          suffixIcon: _search.isEmpty ? null : IconButton(
            tooltip: 'Futa utafutaji',
            onPressed: () {
              _searchController.clear();
              setState(() => _search = '');
            },
            icon: const Icon(Icons.close_rounded),
          ),
          filled: true,
          fillColor: const Color(0xFF111A2A),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF26364D)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF26364D)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF18B6A4), width: 1.5),
          ),
        ),
      ),
    ],
  );

  Widget _sectionTitle(int count) => Row(children: [
    const Text('Channel catalogue', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
    const SizedBox(width: 9),
    Text('$count', style: const TextStyle(color: Color(0xFF42CDBB), fontWeight: FontWeight.w800)),
    const Spacer(),
    const Text('SOURCES PENDING', style: TextStyle(color: Color(0xFFE2B45B), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
  ]);

  Widget _categoryFilters(List<String> categories) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(children: categories.map((category) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(category),
        selected: _selectedCategory == category,
        onSelected: (_) => setState(() => _selectedCategory = category),
      ),
    )).toList()),
  );

  Widget _message(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
    decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF202D40))),
    child: Column(children: [
      const Icon(Icons.live_tv_rounded, size: 42, color: Color(0xFF42CDBB)),
      const SizedBox(height: 14),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB6C1D1), height: 1.5, fontSize: 14)),
    ]),
  );

  Widget _channelGrid(List<Channel> channels, bool wide) => Wrap(
    spacing: 12, runSpacing: 12,
    children: channels.map((channel) => SizedBox(
      width: wide ? 190 : 145,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel))),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF202D40))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.live_tv_rounded, size: 30, color: Color(0xFF42CDBB)),
            const SizedBox(height: 14),
            Text(channel.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(channel.category, style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
            const SizedBox(height: 8),
            const Text('Source pending', style: TextStyle(color: Color(0xFFE2B45B), fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    )).toList(),
  );

  Widget _mobileNavigation() => NavigationBar(
    selectedIndex: _selectedTab > 3 ? 3 : _selectedTab,
    onDestinationSelected: (value) => setState(() => _selectedTab = value),
    backgroundColor: const Color(0xFF111A2A),
    destinations: const [
      NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.live_tv_rounded), label: 'Live TV'),
      NavigationDestination(icon: Icon(Icons.category_rounded), label: 'Browse'),
      NavigationDestination(icon: Icon(Icons.favorite_rounded), label: 'Saved'),
    ],
  );
}
