import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.channel});

  final Channel channel;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final ChannelRepository _repository = ChannelRepository();
  VideoPlayerController? _controller;
  List<ChannelSource> _sources = const [];
  String? _error;
  bool _loading = true;
  int _sourceIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadSourcesAndPlay();
  }

  Future<void> _loadSourcesAndPlay() async {
    try {
      final sources = await _repository.loadChannelSources(widget.channel.id);
      if (!mounted) return;
      setState(() {
        _sources = sources;
        _loading = false;
      });
      if (sources.isEmpty) {
        setState(() => _error =
            'Server haijarudisha channel source inayoweza kuchezwa. Hakiki API access na ruhusa za channel hii.');
        return;
      }
      await _playSource(0);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Imeshindikana kupata channel sources kutoka server.';
        });
      }
    }
  }

  Future<void> _playSource(int index) async {
    if (index < 0 || index >= _sources.length) return;
    final source = _sources[index];
    final url = source.directUrl;
    if (url == null) {
      setState(() => _error = source.hasEmbeddedPlayer
          ? 'Channel hii imerudisha embedded/player URL. Inahitaji player inayounga mkono embed; si direct video URL.'
          : 'Source hii haina direct playback URL.');
      return;
    }

    final oldController = _controller;
    _controller = null;
    await oldController?.dispose();
    if (!mounted) return;

    setState(() {
      _sourceIndex = index;
      _error = null;
      _loading = true;
    });

    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(url),
        httpHeaders: source.headers,
      );
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(false);
      await controller.play();
      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Source imepatikana lakini player imeshindwa kuifungua. Inaweza kuhitaji format/player tofauti au headers maalum.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.channel.name),
        actions: [
          if (_sources.length > 1)
            PopupMenuButton<int>(
              tooltip: 'Chagua source',
              onSelected: _playSource,
              itemBuilder: (context) => [
                for (var i = 0; i < _sources.length; i++)
                  PopupMenuItem(
                    value: i,
                    child: Text(_sources[i].label ?? 'Source ${i + 1}'),
                  ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: controller != null && controller.value.isInitialized
                    ? controller.value.aspectRatio
                    : 16 / 9,
                child: Container(
                  color: Colors.black,
                  alignment: Alignment.center,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : _error != null
                          ? Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                            )
                          : controller == null || !controller.value.isInitialized
                              ? const Text('Source haijaanza.', style: TextStyle(color: Colors.white))
                              : Stack(
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    VideoPlayer(controller),
                                    VideoProgressIndicator(controller, allowScrubbing: true),
                                    Positioned(
                                      bottom: 18,
                                      child: IconButton.filled(
                                        onPressed: () {
                                          setState(() {
                                            controller.value.isPlaying
                                                ? controller.pause()
                                                : controller.play();
                                          });
                                        },
                                        icon: Icon(controller.value.isPlaying
                                            ? Icons.pause
                                            : Icons.play_arrow),
                                      ),
                                    ),
                                  ],
                                ),
                ),
              ),
            ),
          ),
          if (_sources.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Sources zilizopatikana: ${_sources.length} • Source ${_sourceIndex + 1}',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }
}
