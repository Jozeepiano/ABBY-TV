import 'package:flutter/material.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import '../widgets/tv_controls.dart';
import 'player_screen.dart';

class LiveTvBrowseScreen extends StatefulWidget {
  const LiveTvBrowseScreen({super.key, this.language = 'en'});
  final String language;

  @override
  State<LiveTvBrowseScreen> createState() => _LiveTvBrowseScreenState();
}

class _LiveTvBrowseScreenState extends State<LiveTvBrowseScreen> {
  final ChannelRepository _repository = ChannelRepository();
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<Channel>> _future;
  String _genre = 'All';
  String _country = 'All';
  String _query = '';
  Channel? _selected;
  bool _searchOpen = false;
  final Set<String> _favorites = <String>{};

  static const _genres = ['All', 'Sports', 'General', 'Religious', 'News', 'Entertainment', 'Music', 'Culture', 'Kids', 'Movies', 'Documentary'];
  static const _countries = ['All', 'USA', 'France', 'Nigeria', 'Kenya', 'UK', 'Romania', 'Russia', 'Uganda', 'South Africa', 'UAE', 'Cameroon', 'Ivory Coast', 'Italy', 'DR Congo'];

  @override
  void initState() {
    super.initState();
    _future = _repository.loadChannels();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _countryOf(Channel c) {
    final parts = c.category.split(RegExp(r'\\s*[•|/]\\s*'));
    return parts.length > 1 ? parts.first.trim() : '';
  }

  String _genreOf(Channel c) {
    final parts = c.category.split(RegExp(r'\\s*[•|/]\\s*'));
    return parts.length > 1 ? parts.sublist(1).join(' ').trim() : c.category.trim();
  }

  List<Channel> _filter(List<Channel> channels) => channels.where((c) {
    final q = _query.toLowerCase();
    final matchesText = q.isEmpty || c.name.toLowerCase().contains(q) || c.category.toLowerCase().contains(q);
    final matchesGenre = _genre == 'All' || _genreOf(c).toLowerCase().contains(_genre.toLowerCase());
    final matchesCountry = _country == 'All' || _countryOf(c).toLowerCase() == _country.toLowerCase();
    return matchesText && matchesGenre && matchesCountry;
  }).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      backgroundColor: const Color(0xFF07080D),
      body: SafeArea(child: Row(children: [
        _rail(),
        Expanded(child: FutureBuilder<List<Channel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('Unable to load channels. ${snapshot.error}'));
            }
            final all = snapshot.data ?? const <Channel>[];
            final visible = _filter(all);
            if (_selected == null && visible.isNotEmpty) _selected = visible.first;
            if (_selected != null && !visible.any((c) => c.id == _selected!.id)) {
              _selected = visible.isEmpty ? null : visible.first;
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 22, 24, 8),
                child: Row(children: [
                  const Text('Live TV', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
                  const Spacer(),
                  if (_searchOpen)
                    SizedBox(width: 250, child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      onChanged: (v) => setState(() => _query = v.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search channels',
                        filled: true,
                        fillColor: const Color(0xFF191A25),
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      ),
                    ))
                  else
                    FilledButton.icon(
                      onPressed: () => setState(() => _searchOpen = true),
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Search channels'),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF191A25), foregroundColor: Colors.white),
                    ),
                  const SizedBox(width: 12),
                  const TvExitButton(compact: true),
                ]),
              ),
              _filterRow(_genres, _genre, (v) => setState(() => _genre = v)),
              _filterRow(_countries, _country, (v) => setState(() => _country = v)),
              Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 22, 12, 14),
                    child: Text('${visible.length} channels', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  Expanded(child: visible.isEmpty
                    ? const Center(child: Text('No channels found for these filters.'))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(32, 0, 20, 24),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: wide ? 4 : 2,
                          crossAxisSpacing: 18,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.22,
                        ),
                        itemCount: visible.length,
                        itemBuilder: (context, index) => _channelCard(visible[index], index == 0),
                      )),
                ])),
                if (wide) SizedBox(width: 270, child: _detailPanel()),
              ])),
            ]);
          },
        )),
      ])),
    );
  }

  Widget _rail() => Container(
    width: 66,
    color: const Color(0xFF10111B),
    child: Column(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Container(
        width: 34, height: 34, decoration: BoxDecoration(color: const Color(0xFF635BEB), borderRadius: BorderRadius.circular(11)),
        child: const Center(child: Text('E', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
      )),
      const SizedBox(height: 12),
      ...[
        Icons.home_outlined, Icons.tv_outlined, Icons.grid_view_rounded,
        Icons.live_tv_outlined, Icons.emoji_events_outlined, Icons.apps_rounded,
        Icons.favorite_border, Icons.search, Icons.settings_brightness_outlined,
      ].asMap().entries.map((entry) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Container(
          width: 50, height: 43,
          decoration: BoxDecoration(color: entry.key == 1 ? const Color(0xFF202231) : Colors.transparent, borderRadius: BorderRadius.circular(13)),
          child: Icon(entry.value, color: entry.key == 1 ? Colors.white : const Color(0xFF9CA0B2), size: 21),
        ),
      )),
    ]),
  );

  Widget _filterRow(List<String> values, String selected, ValueChanged<String> onSelect) =>
    SizedBox(height: 43, child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 3),
      scrollDirection: Axis.horizontal,
      itemCount: values.length,
      separatorBuilder: (_, __) => const SizedBox(width: 9),
      itemBuilder: (context, i) {
        final value = values[i];
        final active = value == selected;
        return ChoiceChip(
          label: Text(value, style: TextStyle(fontSize: 13, color: active ? Colors.white : const Color(0xFFB1B4C3))),
          selected: active,
          onSelected: (_) => onSelect(value),
          showCheckmark: false,
          backgroundColor: const Color(0xFF191A26),
          selectedColor: const Color(0xFF3267F6),
          side: BorderSide.none,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        );
      },
    ));

  Widget _channelCard(Channel channel, bool autofocus) {
    final selected = _selected?.id == channel.id;
    final palette = [
      const [Color(0xFF9A4C16), Color(0xFF111B0A)],
      const [Color(0xFF477A12), Color(0xFF101B0B)],
      const [Color(0xFF174F9C), Color(0xFF171126)],
      const [Color(0xFF80620B), Color(0xFF1A160D)],
      const [Color(0xFF76209B), Color(0xFF1B1024)],
      const [Color(0xFF0E8390), Color(0xFF101B2B)],
    ][channel.name.hashCode.abs() % 6];
    return InkWell(
      autofocus: autofocus,
      onFocusChange: (v) { if (v) setState(() => _selected = channel); },
      onTap: () => setState(() => _selected = channel),
      onDoubleTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel, language: widget.language))),
      borderRadius: BorderRadius.circular(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: palette),
            borderRadius: BorderRadius.circular(15),
            border: selected ? Border.all(color: const Color(0xFF5E78FF), width: 2) : null,
          ),
          child: Stack(children: [
            Positioned(left: 0, top: 0, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFE74859), borderRadius: BorderRadius.circular(7)),
              child: const Text('● LIVE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800)),
            )),
            if (channel.logoUrl != null && channel.logoUrl!.isNotEmpty)
              Positioned(right: 0, top: 0, child: Container(
                width: 36, height: 36, padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                child: Image.network(channel.logoUrl!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.tv, color: Colors.black)),
              )),
            Positioned(left: 0, bottom: 0, right: 0, child: Text(channel.name, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white))),
          ]),
        )),
        const SizedBox(height: 7),
        Text(channel.category, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFA8A9B8), fontSize: 11)),
      ]),
    );
  }

  Widget _detailPanel() {
    final channel = _selected;
    if (channel == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 0, 20, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF11121D), borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF9A4C16), Color(0xFF15170D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Stack(children: [
            const Positioned(left: 10, top: 10, child: Text('● LIVE', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800))),
            Positioned(left: 12, bottom: 12, right: 12, child: Text(channel.name, maxLines: 2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ]),
        )),
        const SizedBox(height: 12),
        Text('CH ${channel.id} · ${channel.category}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(channel.nowPlaying ?? 'Programme guide appears once an EPG source is connected',
          style: const TextStyle(color: Color(0xFF9EA2B4), height: 1.45, fontSize: 12)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel, language: widget.language))),
            icon: const Icon(Icons.play_arrow), label: const Text('Watch'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF665BEB)),
          )),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'Favorite',
            onPressed: () => setState(() {
              if (!_favorites.add(channel.id)) _favorites.remove(channel.id);
            }),
            icon: Icon(_favorites.contains(channel.id) ? Icons.favorite : Icons.favorite_border),
          ),
        ]),
        const SizedBox(height: 12),
        const Text('Related channels', style: TextStyle(color: Color(0xFF9EA2B4), fontSize: 12)),
        const SizedBox(height: 12),
        Text(channel.category, style: const TextStyle(color: Color(0xFFB8B8C7), fontSize: 12)),
      ]),
    );
  }
}
