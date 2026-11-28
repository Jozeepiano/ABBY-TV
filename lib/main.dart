import 'package:flutter/material.dart';

void main() {
  runApp(const AbbyTvApp());
}

class AbbyTvApp extends StatelessWidget {
  const AbbyTvApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF080D18);
    return MaterialApp(
      title: 'ABBY TV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF18B6A4),
          brightness: Brightness.dark,
          surface: const Color(0xFF111A2A),
        ),
        fontFamily: 'Roboto',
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
  int selectedTab = 0;
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide) _sideNavigation(),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(wide ? 36 : 20, 24, wide ? 36 : 20, 28),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _topBar(wide),
                        const SizedBox(height: 30),
                        _hero(wide),
                        const SizedBox(height: 30),
                        _sectionTitle(),
                        const SizedBox(height: 14),
                        _emptyChannels(),
                        const SizedBox(height: 28),
                        if (!wide) _mobileNavigation(),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideNavigation() {
    return Container(
      width: 220,
      padding: const EdgeInsets.fromLTRB(22, 28, 14, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF0D1422),
        border: Border(right: BorderSide(color: Color(0xFF1D2A3D))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _brand(),
          const SizedBox(height: 48),
          _navItem(Icons.home_rounded, 'Home', 0),
          _navItem(Icons.live_tv_rounded, 'Live TV', 1),
          _navItem(Icons.category_rounded, 'Categories', 2),
          _navItem(Icons.favorite_rounded, 'Favorites', 3),
          const Spacer(),
          _navItem(Icons.settings_rounded, 'Settings', 4),
          const SizedBox(height: 12),
          const Text('YOUR ENTERTAINMENT. YOUR WORLD.',
              style: TextStyle(color: Color(0xFF718096), fontSize: 9, height: 1.5)),
        ],
      ),
    );
  }

  Widget _brand() => Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(colors: [Color(0xFF18B6A4), Color(0xFF2676D9)]),
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 10),
          const Text('ABBY TV', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ],
      );

  Widget _navItem(IconData icon, String label, int index) {
    final active = selectedTab == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Focus(
        child: Builder(builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return InkWell(
            autofocus: index == 0,
            onTap: () => setState(() => selectedTab = index),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              decoration: BoxDecoration(
                color: active || focused ? const Color(0xFF183B4B) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: focused ? Border.all(color: const Color(0xFF18B6A4), width: 2) : null,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 19, color: active ? const Color(0xFF45D8C6) : const Color(0xFF9AA8BC)),
                  const SizedBox(width: 12),
                  Text(label, style: TextStyle(
                    color: active ? Colors.white : const Color(0xFFB6C1D1),
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  )),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _topBar(bool wide) {
    return Row(
      children: [
        if (!wide) ...[
          _brand(),
          const Spacer(),
        ] else ...[
          const Text('Discover', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
          const Spacer(),
        ],
        SizedBox(
          width: wide ? 270 : 46,
          child: wide
              ? TextField(
                  controller: searchController,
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
                  onPressed: () => setState(() => selectedTab = 2),
                  icon: const Icon(Icons.search_rounded),
                  tooltip: 'Search',
                ),
        ),
      ],
    );
  }

  Widget _hero(bool wide) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(wide ? 34 : 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF123B4B), Color(0xFF172849), Color(0xFF171D32)],
        ),
        border: Border.all(color: const Color(0xFF285064)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFF18B6A4).withValues(alpha: .16), borderRadius: BorderRadius.circular(30)),
            child: const Text('LIVE ENTERTAINMENT', style: TextStyle(color: Color(0xFF65E5D5), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
          ),
          const SizedBox(height: 18),
          Text('YOUR ENTERTAINMENT.\nYOUR WORLD.',
              style: TextStyle(fontSize: wide ? 34 : 27, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: .4)),
          const SizedBox(height: 12),
          const Text('A fresh home for live television on your TV Box, Android TV and phone.',
              style: TextStyle(color: Color(0xFFB6C7D8), fontSize: 14, height: 1.5)),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: () => setState(() => selectedTab = 1),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Explore Live TV'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF18B6A4),
              foregroundColor: const Color(0xFF06131B),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle() => const Row(
        children: [
          Text('Live channels', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Spacer(),
          Text('CHANNEL GUIDE', style: TextStyle(color: Color(0xFF718096), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
        ],
      );

  Widget _emptyChannels() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF202D40)),
      ),
      child: const Column(
        children: [
          Icon(Icons.live_tv_rounded, size: 42, color: Color(0xFF42CDBB)),
          SizedBox(height: 14),
          Text('Your channel guide is being prepared',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          SizedBox(height: 8),
          Text('Channel names, logos and authorized stream links will appear here after verification.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF91A0B4), height: 1.5, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _mobileNavigation() {
    return NavigationBar(
      selectedIndex: selectedTab > 3 ? 3 : selectedTab,
      onDestinationSelected: (value) => setState(() => selectedTab = value),
      backgroundColor: const Color(0xFF111A2A),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.live_tv_rounded), label: 'Live TV'),
        NavigationDestination(icon: Icon(Icons.category_rounded), label: 'Browse'),
        NavigationDestination(icon: Icon(Icons.favorite_rounded), label: 'Saved'),
      ],
    );
  }
}
