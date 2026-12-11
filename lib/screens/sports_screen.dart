import 'package:flutter/material.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import 'player_screen.dart';
import '../widgets/tv_controls.dart';

class SportsScreen extends StatefulWidget {
  const SportsScreen({super.key, this.language = 'sw'});
  final String language;

  @override
  State<SportsScreen> createState() => _SportsScreenState();
}

class _SportsScreenState extends State<SportsScreen> {
  final ChannelRepository _repository = ChannelRepository();
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<Channel>> _sportsFuture = _repository.loadSportsChannels();
  late final Future<List<Map<String, dynamic>>> _streamfreeFuture =
      _repository.loadStreamfreeStreams();
  String _search = '';

  String _t(String key) => ({
    'sw': {'sports':'Michezo','search':'Tafuta chaneli za michezo...'},
    'en': {'sports':'Sports','search':'Search sports channels...'},
    'fr': {'sports':'Sports','search':'Rechercher des chaînes sportives...'},
    'ar': {'sports':'الرياضة','search':'ابحث عن القنوات الرياضية...'},
    'es': {'sports':'Deportes','search':'Buscar canales deportivos...'},
    'pt': {'sports':'Desporto','search':'Pesquisar canais desportivos...'},
  }[widget.language]?[key] ?? key);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _liveEvents() => FutureBuilder<List<Map<String, dynamic>>>(
    future: _streamfreeFuture,
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <Map<String, dynamic>>[];
      if (snapshot.connectionState == ConnectionState.waiting || events.isEmpty) {
        return const SizedBox.shrink();
      }
      return SizedBox(
        height: 154,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Row(children: [
                Icon(Icons.bolt_rounded, color: Color(0xFF42CDBB), size: 20),
                SizedBox(width: 8),
                Text('LIVE SPORTS EVENTS',
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .8)),
              ]),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: events.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final event = events[index];
                  final category = (event['category'] ?? '').toString();
                  final key = (event['stream_key'] ?? event['key'] ?? '').toString();
                  final title = (event['name'] ?? event['title'] ??
                    [event['team1'], event['team2']]
                      .where((value) => value != null && value.toString().isNotEmpty)
                      .join(' vs ')).toString();
                  final league = (event['league'] ?? category).toString();
                  final timestamp = event['match_timestamp']?.toString();
                  final enabled = category.isNotEmpty && key.isNotEmpty;
                  return SizedBox(
                    width: 260,
                    child: Card(
                      color: const Color(0xFF111725),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: !enabled ? null : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => PlayerScreen(
                            channel: Channel(
                              id: key,
                              name: title.isEmpty ? 'Live sports event' : title,
                              category: league,
                            ),
                            streamfreeCategory: category,
                            streamfreeKey: key,
                            matchTimestamp: timestamp,
                            language: widget.language,
                          )),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Icon(Icons.sports_soccer_rounded,
                                  color: Color(0xFF42CDBB), size: 18),
                                const SizedBox(width: 7),
                                Expanded(child: Text(league,
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Color(0xFF42CDBB),
                                    fontSize: 10, fontWeight: FontWeight.w800))),
                                if (event['viewers'] != null)
                                  Text('${event['viewers']} watching',
                                    style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 9)),
                              ]),
                              const Spacer(),
                              Text(title.isEmpty ? 'Live match' : title,
                                maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                              const SizedBox(height: 7),
                              Text(enabled ? '▶  PLAY LIVE' : 'SOURCE UNAVAILABLE',
                                style: TextStyle(color: enabled ? const Color(0xFF42CDBB) : Colors.orangeAccent,
                                  fontSize: 9, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('sports')),
        actions: [
          const TvExitButton(compact: true),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('ESPOIR TV', style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              )),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Channel>>(
        future: _sportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Imeshindikana kusoma sports playlist.'));
          }
          final channels = snapshot.data ?? const <Channel>[];
          final filtered = channels.where((channel) =>
            channel.name.toLowerCase().contains(_search.toLowerCase()) ||
            channel.category.toLowerCase().contains(_search.toLowerCase())
          ).toList(growable: false);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _liveEvents(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value.trim()),
                  decoration: InputDecoration(
                    hintText: _t('search'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.isEmpty ? null : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _search = '');
                      },
                      icon: const Icon(Icons.close),
                    ),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: Row(
                  children: [
                    const Icon(Icons.sports, color: Color(0xFF42CDBB)),
                    const SizedBox(width: 9),
                    const Text('INTERNATIONAL SPORTS CHANNELS',
                      style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .8)),
                    const Spacer(),
                    Text('${filtered.length} channels',
                      style: const TextStyle(color: Color(0xFF91A0B4))),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                  ? const Center(child: Text('No sports channels found.'))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 1100 ? 5
                          : constraints.maxWidth >= 760 ? 4
                          : constraints.maxWidth >= 500 ? 3 : 2;
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: filtered.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.35,
                          ),
                          itemBuilder: (context, index) {
                            final channel = filtered[index];
                            return Card(
                              color: const Color(0xFF111725),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                autofocus: index == 0,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel, language: widget.language)),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.sports, color: Color(0xFF42CDBB), size: 24),
                                      const Spacer(),
                                      Text(channel.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          const Icon(Icons.play_circle_outline, size: 14, color: Color(0xFF8B7CFF)),
                                          const SizedBox(width: 5),
                                          Expanded(child: Text(channel.category,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: Color(0xFF91A0B4), fontSize: 10))),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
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
