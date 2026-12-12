import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/channel_repository.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';
import '../widgets/tv_controls.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.channel,
    this.streamfreeCategory,
    this.streamfreeKey,
    this.matchTimestamp,
    this.otvToken,
    this.language = 'sw',
  });

  final Channel channel;
  final String? streamfreeCategory;
  final String? streamfreeKey;
  final String? matchTimestamp;
  final String? otvToken;
  final String language;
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

  String _t(String key) => ({
    'sw': {'source':'Chagua chanzo','notStarted':'Chanzo hakijaanza.','sources':'Vyanzo'},
    'en': {'source':'Choose source','notStarted':'Source has not started.','sources':'Sources'},
    'fr': {'source':'Choisir la source','notStarted':'La source n’a pas démarré.','sources':'Sources'},
    'ar': {'source':'اختر المصدر','notStarted':'لم يبدأ المصدر.','sources':'المصادر'},
    'es': {'source':'Elegir fuente','notStarted':'La fuente no ha iniciado.','sources':'Fuentes'},
    'pt': {'source':'Escolher fonte','notStarted':'A fonte não iniciou.','sources':'Fontes'},
  }[widget.language]?[key] ?? key);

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
                  ChannelSource(streamUrl: widget.channel.streamUrl, headers: widget.channel.httpHeaders, type: widget.channel.streamFormat),
                ]
              : await _repository.loadChannelSources(widget.channel.id);
      if (sources.isEmpty && (widget.channel.streamUrl?.trim().isNotEmpty ?? false)) {
        sources = [
          ChannelSource(
            streamUrl: widget.channel.streamUrl,
            headers: widget.channel.httpHeaders,
            type: widget.channel.streamFormat,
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
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Imeshindikana kupata channel sources kutoka server.';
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
        final controller = VideoPlayerController.networkUrl(
          Uri.parse(directUrl),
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
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Source imepatikana lakini player imeshindwa kuifungua. Hakiki format, URL na headers zinazohitajika.';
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
    final webController = _webController;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.channel.name),
        actions: [
          if (_sources.length > 1)
            PopupMenuButton<int>(
              tooltip: _t('source'),
              onSelected: _playSource,
              itemBuilder: (context) => [
                for (var i = 0; i < _sources.length; i++)
                  PopupMenuItem(
                    value: i,
                    child: Text(_sources[i].label ?? '${_t('source')} ${i + 1}'),
                  ),
              ],
            ),
          const TvExitButton(compact: true),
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
                                  : Text(_t('notStarted'),
                                      style: TextStyle(color: Colors.white)),
                ),
              ),
            ),
          ),
          if (_sources.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${_t('sources')}: ${_sources.length} • ${_t('source')} ${_sourceIndex + 1}',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }
}
