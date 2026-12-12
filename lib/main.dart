import 'package:flutter/material.dart';

import 'data/channel_repository.dart';
import 'models/channel.dart';
import 'screens/player_screen.dart';
import 'screens/directory_screen.dart';
import 'screens/sports_screen.dart';
import 'screens/live_tv_browse_screen.dart';
import 'widgets/tv_controls.dart';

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
        scaffoldBackgroundColor: const Color(0xFF080B14),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF111725),
        ),
      ),
      builder: (context, child) => TvFocusScope(child: child ?? const SizedBox.shrink()),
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
    'sw': {'home':'Mwanzo','live':'TV Mubashara','sports':'Michezo','news':'Habari','movies':'Filamu','shows':'Vipindi','entertainment':'Burudani','countries':'Nchi','categories':'Makundi','favorites':'Vipendwa','discover':'Gundua','search':'Tafuta chaneli, filamu na vipindi','watch':'Tazama TV Mubashara','byCountry':'Kwa Nchi / Bara','africa':'Afrika','europe':'Ulaya','americas':'Amerika','asia':'Asia','oceania':'Oceania','allCountries':'Nchi Zote','liveChannels':'Chaneli za TV Mubashara','language':'Lugha','searchNext':'Tafuta chaneli unayoipenda','searchHint':'Tafuta chaneli, nchi au aina...','moviesCinema':'Filamu na Sinema','updatedOnline':'Filamu husasishwa mtandaoni kupitia M3U.','liveSports':'Michezo Mubashara','liveEvents':'Fuatilia michezo na fungua matangazo yanayopatikana.','yourWorld':'Burudani yako, kila mahali.','menu':'MENYU','all':'Zote'},
    'en': {'home':'Home','live':'Live TV','sports':'Sports','news':'News','movies':'Movies','shows':'TV Shows','entertainment':'Entertainment','countries':'By Country','categories':'Categories','favorites':'Favorites','discover':'Discover','search':'Search channels, movies and shows','watch':'Watch Live TV','byCountry':'By Country / Continent','africa':'Africa','europe':'Europe','americas':'Americas','asia':'Asia','oceania':'Oceania','allCountries':'All Countries','liveChannels':'Live TV Channels','language':'Language','searchNext':'Find your next favourite channel','searchHint':'Search channels, countries or genres...','moviesCinema':'Movies & Cinema','updatedOnline':'Movies are updated online from M3U playlists.','liveSports':'Live Sports','liveEvents':'Follow the action and open available live events.','yourWorld':'Your world of entertainment.','menu':'MENU','all':'All'},
    'fr': {'home':'Accueil','live':'TV en direct','sports':'Sports','news':'Actualités','movies':'Films','shows':'Séries TV','entertainment':'Divertissement','countries':'Par pays','categories':'Catégories','favorites':'Favoris','discover':'Découvrir','search':'Rechercher chaînes, films et séries','watch':'Regarder en direct','byCountry':'Par pays / continent','africa':'Afrique','europe':'Europe','americas':'Amériques','asia':'Asie','oceania':'Océanie','allCountries':'Tous les pays','liveChannels':'Chaînes TV en direct','language':'Langue','searchNext':'Trouvez votre prochaine chaîne préférée','searchHint':'Rechercher chaînes, pays ou genres...','moviesCinema':'Films et cinéma','updatedOnline':'Les films sont actualisés en ligne via des listes M3U.','liveSports':'Sports en direct','liveEvents':'Suivez les matchs et ouvrez les directs disponibles.','yourWorld':'Votre univers de divertissement.','menu':'MENU','all':'Tout'},
    'ar': {'home':'الرئيسية','live':'بث مباشر','sports':'الرياضة','news':'الأخبار','movies':'أفلام','shows':'مسلسلات','entertainment':'ترفيه','countries':'حسب الدولة','categories':'التصنيفات','favorites':'المفضلة','discover':'اكتشف','search':'ابحث عن القنوات والأفلام','watch':'شاهد البث المباشر','byCountry':'حسب الدولة / القارة','africa':'أفريقيا','europe':'أوروبا','americas':'الأمريكتان','asia':'آسيا','oceania':'أوقيانوسيا','allCountries':'كل الدول','liveChannels':'قنوات البث المباشر','language':'اللغة','searchNext':'ابحث عن قناتك المفضلة','searchHint':'ابحث عن القنوات أو الدول...','moviesCinema':'الأفلام والسينما','updatedOnline':'يتم تحديث الأفلام عبر قوائم M3U.','liveSports':'رياضة مباشرة','liveEvents':'تابع المباريات والبث المتاح.','yourWorld':'عالمك من الترفيه.','menu':'القائمة','all':'الكل'},
    'es': {'home':'Inicio','live':'TV en directo','sports':'Deportes','news':'Noticias','movies':'Películas','shows':'Series','entertainment':'Entretenimiento','countries':'Por país','categories':'Categorías','favorites':'Favoritos','discover':'Descubrir','search':'Buscar canales, películas y series','watch':'Ver TV en directo','byCountry':'Por país / continente','africa':'África','europe':'Europa','americas':'Américas','asia':'Asia','oceania':'Oceanía','allCountries':'Todos los países','liveChannels':'Canales de TV en directo','language':'Idioma','searchNext':'Encuentra tu próximo canal favorito','searchHint':'Buscar canales, países o géneros...','moviesCinema':'Películas y cine','updatedOnline':'Películas actualizadas en línea mediante listas M3U.','liveSports':'Deportes en directo','liveEvents':'Sigue la acción y abre eventos disponibles.','yourWorld':'Tu mundo de entretenimiento.','menu':'MENÚ','all':'Todos'},
    'pt': {'home':'Início','live':'TV ao vivo','sports':'Desporto','news':'Notícias','movies':'Filmes','shows':'Séries','entertainment':'Entretenimento','countries':'Por país','categories':'Categorias','favorites':'Favoritos','discover':'Descobrir','search':'Pesquisar canais, filmes e séries','watch':'Ver TV ao vivo','byCountry':'Por país / continente','africa':'África','europe':'Europa','americas':'Américas','asia':'Ásia','oceania':'Oceânia','allCountries':'Todos os países','liveChannels':'Canais de TV ao vivo','language':'Idioma','searchNext':'Encontre o seu próximo canal favorito','searchHint':'Pesquisar canais, países ou géneros...','moviesCinema':'Filmes e cinema','updatedOnline':'Filmes atualizados online através de listas M3U.','liveSports':'Desporto ao vivo','liveEvents':'Acompanhe a ação e abra eventos disponíveis.','yourWorld':'O seu mundo de entretenimento.','menu':'MENU','all':'Todos'}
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
                        padding: EdgeInsets.fromLTRB(wide ? 36 : 20, 24, wide ? 36 : 20, 14),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _topBar(wide),
                            const SizedBox(height: 28),
                            _hero(),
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
                              _message('No channels found. Try another search or category.'),
                          ]),
                        ),
                      ),
                      if (snapshot.connectionState == ConnectionState.done &&
                          !snapshot.hasError && filtered.isNotEmpty)
                        SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 20),
                          sliver: _channelGridSliver(filtered, wide),
                        ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(wide ? 36 : 20, 30, wide ? 36 : 20, 28),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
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

    Widget _sideNavigation() => Focus(
    onFocusChange: (focused) {
      if (_sidebarExpanded != focused) setState(() => _sidebarExpanded = focused);
    },
    child: MouseRegion(
      onEnter: (_) => setState(() => _sidebarExpanded = true),
      onExit: (_) => setState(() => _sidebarExpanded = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: _sidebarExpanded ? 220 : 76,
        padding: EdgeInsets.fromLTRB(_sidebarExpanded ? 18 : 12, 24, 12, 18),
        decoration: const BoxDecoration(
          color: Color(0xFF0C111D),
          border: Border(right: BorderSide(color: Color(0xFF202B3D))),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _brand(compact: !_sidebarExpanded),
          SizedBox(height: _sidebarExpanded ? 34 : 28),
          if (_sidebarExpanded) ...[
            const Padding(
              padding: EdgeInsets.only(left: 10),
              child: Text('MENU', style: TextStyle(color: Color(0xFF8290A6), fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
          ],
          _navItem(Icons.grid_view_rounded, 'Discover', 0, showLabel: _sidebarExpanded),
          _navItem(Icons.live_tv_rounded, _tr('live'), 1, showLabel: _sidebarExpanded),
          _navItem(Icons.movie_creation_outlined, _tr('movies'), 2, showLabel: _sidebarExpanded),
          _navItem(Icons.video_library_outlined, _tr('shows'), 3, showLabel: _sidebarExpanded),
          _navItem(Icons.sports_soccer_rounded, _tr('sports'), 4, showLabel: _sidebarExpanded),
          _navItem(Icons.explore_outlined, _tr('categories'), 5, showLabel: _sidebarExpanded),
          _navItem(Icons.bookmark_border_rounded, _tr('favorites'), 6, showLabel: _sidebarExpanded),
          const Spacer(),
          if (_sidebarExpanded) ...[
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(color: const Color(0xFF141C2B), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF29354A))),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.public_rounded, color: Color(0xFF8B7CFF), size: 22),
                SizedBox(height: 10),
                Text('Entertainment without borders.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, height: 1.4)),
                SizedBox(height: 5),
                Text('Discover more. Watch anywhere.', style: TextStyle(color: Color(0xFF8D9AAF), fontSize: 9)),
              ]),
            ),
            const SizedBox(height: 14),
            const Text('ESPOIR TV  •  YOUR WORLD', style: TextStyle(color: Color(0xFF566277), fontSize: 8, letterSpacing: .5)),
          ] else
            const Center(child: Icon(Icons.public_rounded, color: Color(0xFF8B7CFF), size: 20)),
        ]),
      ),
    ),
  );

  Widget _brand({bool compact = false}) => Row(
    mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
    children: [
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
      if (!compact) ...[
        const SizedBox(width: 11),
        const Text('ESPOIR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        const SizedBox(width: 5),
        const Text('TV', style: TextStyle(fontSize: 16, color: Color(0xFF8B7CFF), fontWeight: FontWeight.w900, letterSpacing: 1.2)),
      ],
    ],
  );

  Future<void> _openTab(int index) async {
    if (index == 0) {
      setState(() => _selectedTab = 0);
      return;
    }

    setState(() => _selectedTab = index);
    final Widget page;
    switch (index) {
      case 1:
        page = LiveTvBrowseScreen(language: _language);
        break;
      case 2:
        page = DirectoryScreen(mode: DirectoryMode.movies, language: _language);
        break;
      case 3:
        page = DirectoryScreen(mode: DirectoryMode.series, language: _language);
        break;
      case 4:
        page = SportsScreen(language: _language);
        break;
      case 5:
        page = DirectoryScreen(mode: DirectoryMode.categories, language: _language);
        break;
      default:
        page = DirectoryScreen(mode: DirectoryMode.favorites, language: _language);
    }

    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() => _selectedTab = 0);
  }

  Widget _navItem(IconData icon, String label, int index, {bool showLabel = true}) {
    final active = _selectedTab == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Tooltip(
        message: label,
        child: InkWell(
          autofocus: index == 0,
          onTap: () => _openTab(index),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: showLabel ? 12 : 0, vertical: 13),
            decoration: BoxDecoration(
              color: active ? const Color(0xFF183B4B) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: showLabel ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: active ? const Color(0xFF45D8C6) : const Color(0xFF9AA8BC)),
                if (showLabel) ...[
                  const SizedBox(width: 12),
                  Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: active ? Colors.white : const Color(0xFFB6C1D1), fontWeight: active ? FontWeight.w700 : FontWeight.w500))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(bool wide) => Row(children: [
    if (!wide) ...[_brand(), const Spacer()]
    else ...[
      Text(_tr('discover'), style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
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
            onPressed: () => _openTab(1),
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
          ),
    ),
    const SizedBox(width: 8),
    _languageMenu(),
    const SizedBox(width: 6),
    const TvExitButton(compact: true),
  ]);

  Widget _hero() => ClipRRect(
    borderRadius: BorderRadius.circular(25),
    child: Semantics(
      label: 'ESPOIR TV home screen cover',
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.asset(
          'assets/branding/espoir_tv_home.png',
          cacheWidth: 1280,
          cacheHeight: 720,
          fit: BoxFit.cover,
        ),
      ),
    ),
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

  SliverGrid _channelGridSliver(List<Channel> channels, bool wide) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final availableWidth = screenWidth - (wide ? 230 : 0) - (wide ? 72 : 40);
    final columns = availableWidth >= 1100 ? 5 : availableWidth >= 760 ? 4 : availableWidth >= 500 ? 3 : 2;
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 13,
        mainAxisSpacing: 13,
        childAspectRatio: 1.12,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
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
                          child: Image.network(channel.logoUrl!, width: 96, height: 64, cacheWidth: 96, cacheHeight: 64, filterQuality: FilterQuality.low, fit: BoxFit.contain,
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
        childCount: channels.length,
      ),
    );
  }

  Widget _mobileNavigation() => NavigationBar(
    selectedIndex: _selectedTab == 1 ? 1 : _selectedTab == 5 ? 2 : _selectedTab == 6 ? 3 : 0,
    onDestinationSelected: (index) => _openTab([0, 1, 5, 6][index]),
    backgroundColor: const Color(0xFF111A2A),
    destinations: const [
      NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.live_tv_rounded), label: 'Live TV'),
      NavigationDestination(icon: Icon(Icons.category_rounded), label: 'Browse'),
      NavigationDestination(icon: Icon(Icons.favorite_rounded), label: 'Saved'),
    ],
  );
}
