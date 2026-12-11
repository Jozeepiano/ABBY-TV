import 'package:flutter/material.dart';

import 'data/channel_repository.dart';
import 'models/channel.dart';
import 'screens/player_screen.dart';
import 'screens/sports_screen.dart';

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
        scaffoldBackgroundColor: const Color(0xFF080B14),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF111725),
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
  late final Future<List<Channel>> _moviesFuture;
  late final Future<List<Map<String, dynamic>>> _streamfreeFuture;

  @override
  void initState() {
    super.initState();
    _channelsFuture = _repository.loadChannels();
    _moviesFuture = _repository.loadRemoteMovies();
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
                              _message('Unable to load the channel guide. Please try again.')
                            else if (filtered.isEmpty)
                              _message('No channels found. Try another search or category.')
                            else
                              _channelGrid(filtered, wide),
                            const SizedBox(height: 30),
                            _moviesSection(wide),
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

  Widget _moviesSection(bool wide) => FutureBuilder<List<Channel>>(
    future: _moviesFuture,
    builder: (context, snapshot) {
      final movies = snapshot.data ?? const <Channel>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('MOVIES', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            const Icon(Icons.movie_creation_outlined, color: Color(0xFF42CDBB), size: 18),
            const Spacer(),
            Text(snapshot.connectionState == ConnectionState.waiting
                ? 'Loading…' : '${movies.length} titles',
              style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          const Text('Movies are updated online from M3U playlists.',
            style: TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          const SizedBox(height: 14),
          if (snapshot.connectionState == ConnectionState.waiting)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (snapshot.hasError)
            _message('Movies could not be loaded. Please check the remote playlist settings.')
          else if (movies.isEmpty)
            _message('No movie playlists configured yet. Add an M3U URL under movies.playlists in the remote config.')
          else
            _channelGrid(movies, wide),
        ],
      );
    },
  );

  Widget _streamfreeSection(bool wide) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _streamfreeFuture,
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <Map<String, dynamic>>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('LIVE SPORTS', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            const Icon(Icons.circle, color: Color(0xFFE85D5D), size: 9),
            const Spacer(),
            Text(snapshot.connectionState == ConnectionState.waiting
                ? 'Loading events…' : '${events.length} events',
              style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          const Text('Follow the action and open available live events.',
            style: TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          const SizedBox(height: 14),
          if (snapshot.connectionState == ConnectionState.waiting)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else if (snapshot.hasError)
            _message('Streamfree haipatikani kwa sasa: ${snapshot.error}')
          else if (events.isEmpty)
            _message('No live events are available right now.')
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
    width: 230,
    padding: const EdgeInsets.fromLTRB(22, 28, 16, 20),
    decoration: const BoxDecoration(
      color: Color(0xFF0C111D),
      border: Border(right: BorderSide(color: Color(0xFF202B3D))),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _brand(),
      const SizedBox(height: 48),
      const Text('MENU', style: TextStyle(color: Color(0xFF8290A6), fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      _navItem(Icons.grid_view_rounded, 'Discover', 0),
      _navItem(Icons.live_tv_rounded, 'Live TV', 1),
      _navItem(Icons.explore_outlined, 'Categories', 2),
      _navItem(Icons.bookmark_border_rounded, 'My Library', 3),
      _navItem(Icons.sports_rounded, 'Sports', 4),
      const Spacer(),
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: const Color(0xFF141C2B), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF29354A))),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.public_rounded, color: Color(0xFF8B7CFF), size: 22),
          SizedBox(height: 12),
          Text('Entertainment without borders.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, height: 1.4)),
          SizedBox(height: 5),
          Text('Discover more. Watch anywhere.', style: TextStyle(color: Color(0xFF8D9AAF), fontSize: 10)),
        ]),
      ),
      const SizedBox(height: 18),
      const Text('ABBY TV  •  YOUR WORLD', style: TextStyle(color: Color(0xFF566277), fontSize: 9, letterSpacing: .7)),
    ]),
  );

  Widget _brand() => Row(children: [
    Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF8B7CFF), Color(0xFF4FBAE8)],
        ),
      ),
      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 29),
    ),
    const SizedBox(width: 11),
    const Text('ABBY', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
    const SizedBox(width: 5),
    const Text('TV', style: TextStyle(fontSize: 19, color: Color(0xFF8B7CFF), fontWeight: FontWeight.w900, letterSpacing: 1.2)),
  ]);

  Widget _navItem(IconData icon, String label, int index) {
    final active = _selectedTab == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        autofocus: index == 0,
        onTap: () {
          setState(() => _selectedTab = index);
          if (index == 4) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SportsScreen()));
          }
        },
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
    padding: EdgeInsets.all(wide ? 34 : 23),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(25),
      gradient: const LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF29244F), Color(0xFF191F3A), Color(0xFF101A2B)],
      ),
      border: Border.all(color: const Color(0xFF39365F)),
    ),
    child: Stack(children: [
      Positioned(right: -18, top: -45,
        child: Icon(Icons.live_tv_rounded, size: wide ? 205 : 135, color: Colors.white.withOpacity(.055))),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 570),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFF56E0C0).withOpacity(.12), borderRadius: BorderRadius.circular(30)),
            child: const Text('YOUR WORLD OF ENTERTAINMENT',
              style: TextStyle(color: Color(0xFF56E0C0), fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 19),
          Text('ENTERTAINMENT.\nWITHOUT LIMITS.',
            style: TextStyle(fontSize: wide ? 37 : 29, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -.7)),
          const SizedBox(height: 12),
          const Text('Discover live television and channels from across the world.',
            style: TextStyle(color: Color(0xFFB8C1D5), fontSize: 13, height: 1.55)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => setState(() => _selectedTab = 1),
            icon: const Icon(Icons.play_arrow_rounded, size: 19),
            label: const Text('Explore live TV'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8B7CFF), foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14)),
          ),
        ]),
      ),
    ]),
  );

  Widget _searchSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Find your next favourite channel',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (value) => setState(() => _search = value.trim()),
        decoration: InputDecoration(
          hintText: 'Search channels or genres...',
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
    const Text('Explore channels', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
    const SizedBox(width: 9),
    Text('$count', style: const TextStyle(color: Color(0xFF42CDBB), fontWeight: FontWeight.w800)),
    const Spacer(),
    const Text('GLOBAL CHANNEL GUIDE', style: TextStyle(color: Color(0xFFE2B45B), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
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

  Widget _channelGrid(List<Channel> channels, bool wide) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 1100 ? 5 : constraints.maxWidth >= 760 ? 4 : constraints.maxWidth >= 500 ? 3 : 2;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: channels.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns, crossAxisSpacing: 13, mainAxisSpacing: 13, childAspectRatio: 1.12,
        ),
        itemBuilder: (context, index) {
          final channel = channels[index];
          return InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel))),
            borderRadius: BorderRadius.circular(17),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF111725), borderRadius: BorderRadius.circular(17),
                border: Border.all(color: const Color(0xFF29354A))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Container(
                    height: 43,
                    decoration: BoxDecoration(color: const Color(0xFF1A2436), borderRadius: BorderRadius.circular(12)),
                    child: channel.logoUrl != null && channel.logoUrl!.isNotEmpty
                      ? ClipRRect(borderRadius: BorderRadius.circular(12),
                          child: Image.network(channel.logoUrl!, fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(Icons.live_tv_rounded, color: Color(0xFF8B7CFF))))
                      : const Icon(Icons.live_tv_rounded, color: Color(0xFF8B7CFF), size: 22),
                  )),
                  const SizedBox(width: 7),
                  const Icon(Icons.more_horiz_rounded, color: Color(0xFF8290A6), size: 19),
                ]),
                const Spacer(),
                Text(channel.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.25)),
                if (channel.nowPlaying != null && channel.nowPlaying!.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Row(children: [
                    const Icon(Icons.graphic_eq_rounded, size: 11, color: Color(0xFF56E0C0)),
                    const SizedBox(width: 4),
                    Expanded(child: Text(channel.nowPlaying!, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF56E0C0), fontSize: 9, fontWeight: FontWeight.w700))),
                  ]),
                ],
                if (channel.nextPlaying != null && channel.nextPlaying!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text('NEXT  ${channel.nextPlaying!}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF8290A6), fontSize: 8.5)),
                ],
                const SizedBox(height: 6),
                Row(children: [
                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF56E0C0), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(channel.category, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF8D9AAF), fontSize: 10))),
                  const Icon(Icons.arrow_forward_rounded, size: 14, color: Color(0xFF8B7CFF)),
                ]),
              ]),
            ),
          );
        },
      );
    },
  );

  Widget _mobileNavigation() => NavigationBar(
    selectedIndex: _selectedTab > 4 ? 4 : _selectedTab,
    onDestinationSelected: (value) {
      setState(() => _selectedTab = value);
      if (value == 4) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SportsScreen()));
      }
    },
    backgroundColor: const Color(0xFF111A2A),
    destinations: const [
      NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.live_tv_rounded), label: 'Live TV'),
      NavigationDestination(icon: Icon(Icons.category_rounded), label: 'Browse'),
      NavigationDestination(icon: Icon(Icons.favorite_rounded), label: 'Saved'),
      NavigationDestination(icon: Icon(Icons.sports_rounded), label: 'Sports'),
    ],
  );
}
