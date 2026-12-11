import 'package:flutter/material.dart';

import 'data/channel_repository.dart';
import 'models/channel.dart';
import 'screens/player_screen.dart';
import 'screens/sports_screen.dart';

void main() => runApp(const EspoirTvApp());

class EspoirTvApp extends StatelessWidget {
  const EspoirTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESPOIR TV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF05060A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF111725),
        ),
      ),
      home: const EspoirHomePage(),
    );
  }
}

class EspoirHomePage extends StatefulWidget {
  const EspoirHomePage({super.key});

  @override
  State<EspoirHomePage> createState() => _EspoirHomePageState();
}

class _EspoirHomePageState extends State<EspoirHomePage> {
  final _repository = ChannelRepository();
  final _searchController = TextEditingController();
  int _selectedTab = 0;
  bool _sidebarExpanded = false;
  String _search = '';

  String _language = 'sw';
  static const Map<String, Map<String, String>> _translations = {
    'sw': {'home':'Mwanzo','live':'TV Mubashara','sports':'Michezo','news':'Habari','movies':'Filamu','shows':'Vipindi','entertainment':'Burudani','countries':'Nchi','categories':'Makundi','favorites':'Vipendwa','discover':'Gundua','search':'Tafuta chaneli, filamu na vipindi','watch':'Tazama TV Mubashara','byCountry':'Kwa Nchi / Bara','africa':'Afrika','europe':'Ulaya','americas':'Amerika','asia':_tr('asia'),'oceania':_tr('oceania'),'allCountries':'Nchi Zote','liveChannels':'Chaneli za TV Mubashara','language':'Lugha','chooseLanguage':'Chagua Lugha','searchNext':'Tafuta chaneli unayoipenda','searchHint':'Tafuta chaneli, nchi au aina...','moviesCinema':'Filamu na Sinema','updatedOnline':'Filamu husasishwa mtandaoni kupitia M3U.','liveSports':'Michezo Mubashara','liveEvents':'Fuatilia michezo na fungua matangazo yanayopatikana.','yourWorld':'Burudani yako, kila mahali.','menu':'MENYU','all':'Zote'},
    'en': {'home':_tr('home'),'live':_tr('live'),'sports':_tr('sports'),'news':_tr('news'),'movies':_tr('movies'),'shows':_tr('shows'),'entertainment':_tr('entertainment'),'countries':_tr('countries'),'categories':_tr('categories'),'favorites':_tr('favorites'),'discover':_tr('discover'),'search':_tr('search'),'watch':_tr('watch'),'byCountry':_tr('byCountry'),'africa':_tr('africa'),'europe':_tr('europe'),'americas':_tr('americas'),'asia':_tr('asia'),'oceania':_tr('oceania'),'allCountries':_tr('allCountries'),'liveChannels':_tr('liveChannels'),'language':'Language','chooseLanguage':'Choose Language','searchNext':_tr('searchNext'),'searchHint':_tr('searchHint'),'moviesCinema':_tr('moviesCinema'),'updatedOnline':_tr('updatedOnline'),'liveSports':_tr('liveSports'),'liveEvents':_tr('liveEvents'),'yourWorld':_tr('yourWorld'),'menu':_tr('menu'),'all':'All'},
    'fr': {'home':'Accueil','live':'TV en direct','sports':_tr('sports'),'news':'Actualités','movies':'Films','shows':'Séries TV','entertainment':'Divertissement','countries':'Par pays','categories':'Catégories','favorites':'Favoris','discover':'Découvrir','search':'Rechercher chaînes, films et séries','watch':'Regarder en direct','byCountry':'Par pays / continent','africa':'Afrique','europe':_tr('europe'),'americas':'Amériques','asia':'Asie','oceania':'Océanie','allCountries':'Tous les pays','liveChannels':'Chaînes TV en direct','language':'Langue','chooseLanguage':'Choisir la langue','searchNext':'Trouvez votre prochaine chaîne préférée','searchHint':'Rechercher chaînes, pays ou genres...','moviesCinema':'Films et cinéma','updatedOnline':'Les films sont actualisés en ligne via des listes M3U.','liveSports':'Sports en direct','liveEvents':'Suivez les matchs et ouvrez les directs disponibles.','yourWorld':'Votre univers de divertissement.','menu':_tr('menu'),'all':'Tout'},
    'ar': {'home':'الرئيسية','live':'بث مباشر','sports':'الرياضة','news':'الأخبار','movies':'أفلام','shows':'مسلسلات','entertainment':'ترفيه','countries':'حسب الدولة','categories':'التصنيفات','favorites':'المفضلة','discover':'اكتشف','search':'ابحث عن القنوات والأفلام','watch':'شاهد البث المباشر','byCountry':'حسب الدولة / القارة','africa':'أفريقيا','europe':'أوروبا','americas':'الأمريكتان','asia':'آسيا','oceania':'أوقيانوسيا','allCountries':'كل الدول','liveChannels':'قنوات البث المباشر','language':'اللغة','chooseLanguage':'اختر اللغة','searchNext':'ابحث عن قناتك المفضلة','searchHint':'ابحث عن القنوات أو الدول...','moviesCinema':'الأفلام والسينما','updatedOnline':'يتم تحديث الأفلام عبر قوائم M3U.','liveSports':'رياضة مباشرة','liveEvents':'تابع المباريات والبث المتاح.','yourWorld':'عالمك من الترفيه.','menu':'القائمة','all':'الكل'},
    'es': {'home':'Inicio','live':'TV en directo','sports':'Deportes','news':'Noticias','movies':'Películas','shows':'Series','entertainment':'Entretenimiento','countries':'Por país','categories':'Categorías','favorites':'Favoritos','discover':'Descubrir','search':'Buscar canales, películas y series','watch':'Ver TV en directo','byCountry':'Por país / continente','africa':'África','europe':'Europa','americas':'Américas','asia':_tr('asia'),'oceania':'Oceanía','allCountries':'Todos los países','liveChannels':'Canales de TV en directo','language':'Idioma','chooseLanguage':'Elegir idioma','searchNext':'Encuentra tu próximo canal favorito','searchHint':'Buscar canales, países o géneros...','moviesCinema':'Películas y cine','updatedOnline':'Películas actualizadas en línea mediante listas M3U.','liveSports':'Deportes en directo','liveEvents':'Sigue la acción y abre eventos disponibles.','yourWorld':'Tu mundo de entretenimiento.','menu':'MENÚ','all':'Todos'},
    'pt': {'home':'Início','live':'TV ao vivo','sports':'Desporto','news':'Notícias','movies':'Filmes','shows':'Séries','entertainment':'Entretenimento','countries':'Por país','categories':'Categorias','favorites':'Favoritos','discover':'Descobrir','search':'Pesquisar canais, filmes e séries','watch':'Ver TV ao vivo','byCountry':'Por país / continente','africa':'África','europe':'Europa','americas':'Américas','asia':'Ásia','oceania':'Oceânia','allCountries':'Todos os países','liveChannels':'Canais de TV ao vivo','language':'Idioma','chooseLanguage':'Escolher idioma','searchNext':'Encontre o seu próximo canal favorito','searchHint':'Pesquisar canais, países ou géneros...','moviesCinema':'Filmes e cinema','updatedOnline':'Filmes atualizados online através de listas M3U.','liveSports':'Desporto ao vivo','liveEvents':'Acompanhe a ação e abra eventos disponíveis.','yourWorld':'O seu mundo de entretenimento.','menu':_tr('menu'),'all':'Todos'}
  };
  String _tr(String key) => _translations[_language]?[key] ?? _translations['en']![key] ?? key;
  String get _languageLabel => const {'sw':'Kiswahili','en':'English','fr':'Français','ar':'العربية','es':'Español','pt':'Português'}[_language]!;
  Widget _languageMenu() => PopupMenuButton<String>(
    tooltip: _tr('language'),
    initialValue: _language,
    onSelected: (value) => setState(() => _language = value),
    itemBuilder: (context) => const [
      PopupMenuItem(value:'sw', child:Text('🇹🇿  Kiswahili')),
      PopupMenuItem(value:'en', child:Text('🇬🇧  English')),
      PopupMenuItem(value:'fr', child:Text('🇫🇷  Français')),
      PopupMenuItem(value:'ar', child:Text('🇸🇦  العربية')),
      PopupMenuItem(value:'es', child:Text('🇪🇸  Español')),
      PopupMenuItem(value:'pt', child:Text('🇵🇹  Português')),
    ],
    child: Padding(padding: const EdgeInsets.symmetric(horizontal:10, vertical:8),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.translate_rounded, size:19, color:Color(0xFF8B9BFF)),
        const SizedBox(width:6),
        Text(_languageLabel, style: const TextStyle(fontSize:11, fontWeight:FontWeight.w700)),
        const Icon(Icons.arrow_drop_down, size:17),
      ])),
  );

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
                        padding: EdgeInsets.fromLTRB(wide ? 28 : 18, 22, wide ? 30 : 18, 28),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _topBar(wide),
                            const SizedBox(height: 28),
                            _hero(wide),
                            const SizedBox(height: 22),
                            _categoryTiles(categories, wide),
                            const SizedBox(height: 28),
                            _continentsSection(wide),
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
                            if (wide) ...[
                              const SizedBox(height: 24),
                              _remoteHints(),
                            ],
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
            const Text(_tr('moviesCinema'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            const Icon(Icons.movie_creation_outlined, color: Color(0xFF42CDBB), size: 18),
            const Spacer(),
            Text(snapshot.connectionState == ConnectionState.waiting
                ? 'Loading…' : '${movies.length} titles',
              style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          const Text(_tr('updatedOnline'),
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
            const Text(_tr('liveSports'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            const Icon(Icons.circle, color: Color(0xFFE85D5D), size: 9),
            const Spacer(),
            Text(snapshot.connectionState == ConnectionState.waiting
                ? 'Loading events…' : '${events.length} events',
              style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 12)),
          ]),
          const SizedBox(height: 8),
          const Text(_tr('liveEvents'),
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

  Widget _sideNavigation() => AnimatedContainer(
    duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic,
    width: _sidebarExpanded ? 224 : 82,
    padding: EdgeInsets.fromLTRB(_sidebarExpanded ? 17 : 12, 22, _sidebarExpanded ? 14 : 12, 18),
    decoration: const BoxDecoration(color: Color(0xFF10121A),
      border: Border(right: BorderSide(color: Color(0xFF242638)))),
    child: Column(crossAxisAlignment: _sidebarExpanded ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
      _brand(compact: !_sidebarExpanded),
      const SizedBox(height: 22),
      Align(alignment: _sidebarExpanded ? Alignment.centerRight : Alignment.center,
        child: IconButton(autofocus: true, tooltip: _sidebarExpanded ? 'Collapse menu' : 'Expand menu',
          onPressed: () => setState(() => _sidebarExpanded = !_sidebarExpanded),
          icon: Icon(_sidebarExpanded ? Icons.keyboard_double_arrow_left_rounded : Icons.menu_rounded,
            color: const Color(0xFFB7B9D0), size: 23))),
      if (_sidebarExpanded) ...[
        const SizedBox(height: 10),
        const Align(alignment: Alignment.centerLeft, child: Text(_tr('menu'),
          style: TextStyle(color: Color(0xFF8588A0), fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800))),
      ],
      const SizedBox(height: 14),
      _navItem(Icons.home_rounded, _tr('home'), 0),
      _navItem(Icons.live_tv_rounded, _tr('live'), 1),
      _navItem(Icons.sports_soccer_rounded, _tr('sports'), 4),
      _navItem(Icons.newspaper_rounded, _tr('news'), 5),
      _navItem(Icons.movie_creation_outlined, _tr('movies'), 6),
      _navItem(Icons.video_library_outlined, _tr('shows'), 7),
      _navItem(Icons.auto_awesome_rounded, _tr('entertainment'), 8),
      _navItem(Icons.public_rounded, _tr('countries'), 9),
      _navItem(Icons.category_rounded, _tr('categories'), 2),
      _navItem(Icons.favorite_border_rounded, _tr('favorites'), 3),
      const Spacer(),
      if (_sidebarExpanded) Container(width: double.infinity, padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: const Color(0xFF1A1B2B), borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF303149))),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.public_rounded, color: Color(0xFF8B5CF6), size: 21), SizedBox(height: 9),
          Text(_tr('yourWorld'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, height: 1.35)),
        ])),
      const SizedBox(height: 12),
      if (_sidebarExpanded) const Text('ESPOIR TV  •  YOUR WORLD',
        style: TextStyle(color: Color(0xFF62657B), fontSize: 8, letterSpacing: .6)),
    ]),
  );

  Widget _brand({bool compact = false}) => Row(
    mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
    children: [
      Container(width: 42, height: 42,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(13),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF2F6BFF), Color(0xFF8B5CF6)]),
          boxShadow: const [BoxShadow(color: Color(0x552F6BFF), blurRadius: 16, offset: Offset(0, 5))]),
        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30)),
      if (!compact) ...[
        const SizedBox(width: 10),
        const Text('ESPOIR', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        const SizedBox(width: 4),
        const Text('TV', style: TextStyle(fontSize: 17, color: Color(0xFF8B5CF6), fontWeight: FontWeight.w900)),
      ],
    ],
  );

  Widget _navItem(IconData icon, String label, int index) {
    final active = _selectedTab == index;
    final expanded = _sidebarExpanded;
    return Padding(padding: const EdgeInsets.only(bottom: 6),
      child: Tooltip(message: label, child: InkWell(
        onTap: () {
          setState(() => _selectedTab = index);
          if (index == 4) {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SportsScreen()));
          } else if (index >= 5 && index <= 8) {
            final term = const {5:'news',6:'movie',7:'series',8:'entertainment'}[index]!;
            setState(() { _search = term; _searchController.text = term; });
          } else {
            setState(() { _search = ''; _searchController.clear(); _selectedCategory = 'All'; });
          }
        },
        borderRadius: BorderRadius.circular(12), focusColor: const Color(0x553F66FF),
        hoverColor: const Color(0x332F6BFF),
        child: AnimatedContainer(duration: const Duration(milliseconds: 150), width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 0, vertical: 13),
          decoration: BoxDecoration(
            gradient: active ? const LinearGradient(colors: [Color(0xFF263D78), Color(0xFF38265F)]) : null,
            color: active ? null : Colors.transparent, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? const Color(0xFF5369B8) : Colors.transparent)),
          child: Row(mainAxisAlignment: expanded ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
            Icon(icon, size: 20, color: active ? Colors.white : const Color(0xFFA7A9C0)),
            if (expanded) ...[
              const SizedBox(width: 12),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: active ? Colors.white : const Color(0xFFC1C2D3),
                  fontWeight: active ? FontWeight.w800 : FontWeight.w500, fontSize: 12))),
            ],
          ]),
        ),
      )),
    );
  }

  Widget _topBar(bool wide) => Row(children: [
    if (!wide) ...[_brand(), const Spacer()]
    else ...[
      const Text(_tr('discover'), style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      const Spacer(),
    ],
    _languageMenu(),
    const SizedBox(width: 8),
    SizedBox(
      width: wide ? 270 : 48,
      child: wide
        ? TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _search = value),
            decoration: InputDecoration(
              hintText: _tr('search'),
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
        colors: [Color(0xFF172B62), Color(0xFF29204F), Color(0xFF111522)],
      ),
      border: Border.all(color: const Color(0xFF41436E)),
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
            child: const Text('DIVERTISSEMENT  •  INFORMATION  •  INSPIRATION',
              style: TextStyle(color: Color(0xFF56E0C0), fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 19),
          Text('ESPOIR TV\nVOTRE TÉLÉVISION\nEN UN SEUL ENDROIT',
            style: TextStyle(fontSize: wide ? 37 : 29, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -.7)),
          const SizedBox(height: 12),
          const Text('Live TV, sports, news, movies and entertainment from around the world.',
            style: TextStyle(color: Color(0xFFB8C1D5), fontSize: 13, height: 1.55)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => setState(() => _selectedTab = 1),
            icon: const Icon(Icons.play_arrow_rounded, size: 19),
            label: const Text(_tr('watch')),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8B7CFF), foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14)),
          ),
        ]),
      ),
    ]),
  );

  Widget _categoryTiles(List<String> categories, bool wide) {
    final tiles = <({String title, String subtitle, IconData icon, List<Color> colors, String term})>[
      (title: _tr('live'), subtitle: 'All live channels', icon: Icons.live_tv_rounded, colors: [Color(0xFF1F65C8), Color(0xFF283A86)], term: ''),
      (title: _tr('sports'), subtitle: 'Live & replay', icon: Icons.sports_soccer_rounded, colors: [Color(0xFF167B65), Color(0xFF174D50)], term: 'sports'),
      (title: _tr('news'), subtitle: 'World updates', icon: Icons.newspaper_rounded, colors: [Color(0xFFB13B48), Color(0xFF6C263E)], term: 'news'),
      (title: _tr('movies'), subtitle: 'Movies on demand', icon: Icons.movie_creation_rounded, colors: [Color(0xFF7042B9), Color(0xFF3D2A78)], term: 'movie'),
      (title: _tr('shows'), subtitle: 'Series & episodes', icon: Icons.video_library_rounded, colors: [Color(0xFFB27A20), Color(0xFF70451E)], term: 'series'),
      (title: _tr('entertainment'), subtitle: 'Culture & lifestyle', icon: Icons.auto_awesome_rounded, colors: [Color(0xFF148A9B), Color(0xFF205B7D)], term: 'entertainment'),
    ];
    return SizedBox(height: 112, child: ListView.separated(
      scrollDirection: Axis.horizontal, itemCount: tiles.length,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        final item = tiles[index];
        return SizedBox(width: wide ? 176 : 148, child: InkWell(
          autofocus: false, focusColor: Colors.white24, borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (index == 1) {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SportsScreen()));
            } else if (item.term.isEmpty) {
              setState(() { _search = ''; _searchController.clear(); _selectedCategory = 'All'; });
            } else {
              final found = categories.where((c) => c.toLowerCase().contains(item.term)).toList();
              setState(() {
                _search = found.isEmpty ? item.term : '';
                _searchController.text = _search;
                if (found.isNotEmpty) _selectedCategory = found.first;
              });
            }
          },
          child: Ink(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: item.colors),
            borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(.15)),
            boxShadow: [BoxShadow(color: item.colors.first.withOpacity(.18), blurRadius: 14, offset: const Offset(0, 5))]),
            child: Padding(padding: const EdgeInsets.all(13),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Icon(item.icon, color: Colors.white, size: 25),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 9)),
                ]),
              ])),
          ),
        ));
      },
    ));
  }

  Widget _continentsSection(bool wide) {
    const regions = <({String name, String detail, IconData icon})>[
      (name: _tr('africa'), detail: 'African channels', icon: Icons.wb_sunny_rounded),
      (name: _tr('europe'), detail: 'European channels', icon: Icons.location_city_rounded),
      (name: _tr('americas'), detail: 'North & South America', icon: Icons.apartment_rounded),
      (name: _tr('asia'), detail: 'Asian channels', icon: Icons.temple_buddhist_rounded),
      (name: _tr('oceania'), detail: 'Pacific channels', icon: Icons.sailing_rounded),
      (name: _tr('allCountries'), detail: 'Browse worldwide', icon: Icons.public_rounded),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 4, height: 23, decoration: BoxDecoration(color: const Color(0xFF2F6BFF), borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 10),
        const Text(_tr('byCountry'), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 13),
      SizedBox(height: 82, child: ListView.separated(
        scrollDirection: Axis.horizontal, itemCount: regions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final region = regions[index];
          return SizedBox(width: wide ? 155 : 132, child: InkWell(
            focusColor: const Color(0x553F66FF), borderRadius: BorderRadius.circular(14),
            onTap: () {
              setState(() {
                _search = region.name == _tr('allCountries') ? '' : region.name.toLowerCase();
                _searchController.text = _search; _selectedCategory = 'All';
              });
            },
            child: Ink(decoration: BoxDecoration(color: const Color(0xFF151725),
              borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF303149))),
              child: Padding(padding: const EdgeInsets.all(11), child: Row(children: [
                Icon(region.icon, color: const Color(0xFF8B9BFF), size: 25), const SizedBox(width: 9),
                Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(region.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                  const SizedBox(height: 3),
                  Text(region.detail, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF9698B0), fontSize: 8)),
                ])),
              ])),
            ),
          ));
        },
      )),
    ]);
  }

  Widget _searchSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(_tr('searchNext'),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (value) => setState(() => _search = value.trim()),
        decoration: InputDecoration(
          hintText: _tr('searchHint'),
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
    const Text(_tr('liveChannels'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
    const SizedBox(width: 9),
    Text('$count', style: const TextStyle(color: Color(0xFF42CDBB), fontWeight: FontWeight.w800)),
    const Spacer(),
    const Text('WORLDWIDE ENTERTAINMENT', style: TextStyle(color: Color(0xFFE2B45B), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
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
          crossAxisCount: columns, crossAxisSpacing: 13, mainAxisSpacing: 13, childAspectRatio: 1.32,
        ),
        itemBuilder: (context, index) {
          final channel = channels[index];
          return InkWell(
            autofocus: false,
            focusColor: const Color(0x553F66FF),
            hoverColor: const Color(0x332F6BFF),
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

  Widget _remoteHints() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF10121A),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFF292A40)),
    ),
    child: Row(children: [
      const Icon(Icons.gamepad_rounded, color: Color(0xFF8B9BFF), size: 19),
      const SizedBox(width: 8),
      const Text('Navigate', style: TextStyle(color: Color(0xFFC2C4D6), fontSize: 10)),
      const SizedBox(width: 22),
      const Icon(Icons.radio_button_checked_rounded, color: Color(0xFF8B9BFF), size: 16),
      const SizedBox(width: 7),
      const Text('OK  Select', style: TextStyle(color: Color(0xFFC2C4D6), fontSize: 10)),
      const SizedBox(width: 22),
      const Icon(Icons.keyboard_return_rounded, color: Color(0xFF8B9BFF), size: 16),
      const SizedBox(width: 7),
      const Text('Back', style: TextStyle(color: Color(0xFFC2C4D6), fontSize: 10)),
      const Spacer(),
      const Text('ESPOIR TV', style: TextStyle(color: Color(0xFF8B9BFF), fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 10)),
    ]),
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
      NavigationDestination(icon: Icon(Icons.home_rounded), label: _tr('home')),
      NavigationDestination(icon: Icon(Icons.live_tv_rounded), label: _tr('live')),
      NavigationDestination(icon: Icon(Icons.category_rounded), label: 'Browse'),
      NavigationDestination(icon: Icon(Icons.favorite_rounded), label: 'Saved'),
      NavigationDestination(icon: Icon(Icons.sports_rounded), label: _tr('sports')),
    ],
  );
}
