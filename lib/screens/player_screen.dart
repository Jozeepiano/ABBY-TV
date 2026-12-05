import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.channel,
    this.streamfreeCategory,
    this.streamfreeKey,
    this.matchTimestamp,
    this.otvToken,
  });

  final Channel channel;
  final String? streamfreeCategory;
  final String? streamfreeKey;
  final String? matchTimestamp;
  final String? otvToken;
  bool get isStreamfree => streamfreeKey != null && streamfreeCategory != null;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final ChannelRepository _repository = ChannelRepository();
  VideoPlayerController? _controller;
  WebViewController? _webController;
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
      var sources = widget.isStreamfree
          ? <ChannelSource>[
              await _repository.resolveStreamfreePlay(
                category: widget.streamfreeCategory!,
                key: widget.streamfreeKey!,
                quality: '1080p',
                matchTimestamp: widget.matchTimestamp,
                otvToken: widget.otvToken,
              ),
            ]
          : (widget.channel.streamUrl?.trim().isNotEmpty ?? false)
              ? <ChannelSource>[
                  ChannelSource(
                    streamUrl: widget.channel.streamUrl,
                    headers: widget.channel.headers,
                    type: widget.channel.streamType,
                  ),
                ]
              : await _repository.loadChannelSources(widget.channel.id);
      if (sources.isEmpty && (widget.channel.streamUrl?.trim().isNotEmpty ?? false)) {
        sources = [
          ChannelSource(
            streamUrl: widget.channel.streamUrl,
            headers: widget.channel.headers,
            type: widget.channel.streamType,
          ),
        ];
      }
      if (!mounted) return;
      setState(() {
        _sources = sources;
        _loading = false;
      });
      if (sources.isEmpty) {
        setState(() => _error =
            widget.isStreamfree ? 'Streamfree haijarudisha playable source kwa mechi hii. Hakiki token, match timestamp na ruhusa ya stream.' : 'Server haijarudisha channel source. Hakiki API access na ruhusa za channel hii.');
        return;
      }
      await _playSource(0);
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Imeshindikana kupata channel sources: ${_safeError(error)}';
        });
      }
    }
  }

  String? _makeAbsolute(String? value, String? base) {
    final raw = value?.trim();
    if (raw == null || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    if (uri.hasScheme) return uri.toString();
    final baseUri = base == null ? null : Uri.tryParse(base);
    if (baseUri == null || !baseUri.hasScheme) return null;
    return baseUri.resolveUri(uri).toString();
  }

  Future<void> _playSource(int index) async {
    if (index < 0 || index >= _sources.length) return;
    final source = _sources[index];
    final directUrl = _makeAbsolute(source.directUrl, source.baseUrl);
    final embedUrl = _makeAbsolute(source.embedUrl ?? source.playerUrl, source.baseUrl);

    final oldController = _controller;
    _controller = null;
    _webController = null;
    await oldController?.dispose();
    if (!mounted) return;

    setState(() {
      _sourceIndex = index;
      _error = null;
      _loading = true;
    });

    try {
      if (directUrl != null) {
        final streamUri = Uri.parse(directUrl);
        final streamType = (source.type ?? widget.channel.streamType ?? '').toLowerCase();
        final formatHint = streamType.contains('hls') ||
                streamType.contains('m3u8') ||
                streamUri.path.toLowerCase().endsWith('.m3u8')
            ? VideoFormat.hls
            : null;
        final controller = VideoPlayerController.networkUrl(
          streamUri,
          formatHint: formatHint,
          httpHeaders: source.headers,
        );
        _controller = controller;
        await controller.initialize();
        await controller.setLooping(false);
        await controller.play();
      } else if (embedUrl != null) {
        final webController = WebViewController();
        await webController.setJavaScriptMode(JavaScriptMode.unrestricted);
        await webController.setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {},
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
            },
            onWebResourceError: (error) {
              if (mounted && error.isForMainFrame == true) {
                setState(() {
                  _loading = false;
                  _error = 'Embedded player imeshindwa kufunguka: ${error.description}';
                });
              }
            },
          ),
        );
        _webController = webController;
        if (mounted) setState(() {});
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          try {
            await webController.loadRequest(
              Uri.parse(embedUrl),
              headers: source.embedHeaders.isNotEmpty
                  ? source.embedHeaders
                  : source.headers,
            );
          } catch (_) {
            if (mounted) {
              setState(() {
                _loading = false;
                _error = 'Imeshindikana kuanzisha embedded player.';
              });
            }
          }
        });
      } else {
        throw Exception('No supported playback URL in source');
      }
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Player imeshindwa kufungua source (${source.type ?? widget.channel.streamType ?? 'format haijatajwa'}): ${_safeError(error)}';
        });
      }
    }
  }

  String _safeError(Object error) {
    final value = error.toString();
    // Avoid exposing credentials if a provider includes them in a URL or error.
    return value.replaceAll(RegExp(r'(?i)(token|key|auth|password)=([^&\s]+)'), r'$1=[hidden]');
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final webController = _webController;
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
                  child: _error != null
                          ? Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(_error!, textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white)),
                            )
                          : webController != null
                              ? Stack(
                                  children: [
                                    WebViewWidget(controller: webController),
                                    if (_loading)
                                      const Center(child: CircularProgressIndicator()),
                                  ],
                                )
                              : _loading
                                  ? const CircularProgressIndicator()
                                  : controller != null && controller.value.isInitialized
                                  ? Stack(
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
                                    )
                                  : const Text('Source haijaanza.',
                                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ),
          if (_sources.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Sources: ${_sources.length} • Source ${_sourceIndex + 1}',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }
}
