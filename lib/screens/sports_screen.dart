import 'package:flutter/material.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import 'player_screen.dart';
import '../widgets/tv_controls.dart';

class SportsScreen extends StatefulWidget {
  const SportsScreen({super.key});

  @override
  State<SportsScreen> createState() => _SportsScreenState();
}

class _SportsScreenState extends State<SportsScreen> {
  final ChannelRepository _repository = ChannelRepository();
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<Channel>> _sportsFuture = _repository.loadSportsChannels();
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sports'),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search sports channels...',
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
                    const Text('INTERNATIONAL SPORTS',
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
                                  MaterialPageRoute(builder: (_) => PlayerScreen(channel: channel)),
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
