class ChannelSource {
  const ChannelSource({
    this.streamUrl,
    this.url,
    this.m3u8,
    this.manifestUrl,
    this.embedUrl,
    this.playerUrl,
    this.baseUrl,
    this.headers = const {},
    this.embedHeaders = const {},
    this.clientResolve = false,
    this.type,
    this.label,
  });

  final String? streamUrl;
  final String? url;
  final String? m3u8;
  final String? manifestUrl;
  final String? embedUrl;
  final String? playerUrl;
  final String? baseUrl;
  final Map<String, String> headers;
  final Map<String, String> embedHeaders;
  final bool clientResolve;
  final String? type;
  final String? label;

  String? get directUrl {
    for (final value in [streamUrl, url, m3u8, manifestUrl]) {
      final candidate = value?.trim();
      if (candidate != null && candidate.isNotEmpty) return candidate;
    }
    return null;
  }

  bool get hasEmbeddedPlayer =>
      (embedUrl?.trim().isNotEmpty ?? false) ||
      (playerUrl?.trim().isNotEmpty ?? false);

  factory ChannelSource.fromJson(Map<String, dynamic> json) {
    String? stringValue(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    }

    Map<String, String> stringMap(dynamic value) {
      if (value is! Map) return const {};
      return value.map((key, item) =>
          MapEntry(key.toString(), item.toString()));
    }

    return ChannelSource(
      streamUrl: stringValue(['streamUrl', 'stream_url']),
      url: stringValue(['url', 'play_url', 'source_url']),
      m3u8: stringValue(['m3u8', 'hls_url', 'dash_url']),
      manifestUrl: stringValue(['manifest_url', 'playback_url']),
      embedUrl: stringValue(['embed_url', 'embedUrl']),
      playerUrl: stringValue(['player_url', 'playerUrl']),
      baseUrl: stringValue(['base_url', 'baseUrl']),
      headers: stringMap(json['headers'] ?? json['http_headers'] ?? json['request_headers'] ?? json['httpHeaders']),
      embedHeaders: stringMap(json['embed_headers'] ?? json['embedHeaders']),
      clientResolve: json['client_resolve'] == true ||
          json['clientResolve'] == true,
      type: stringValue(['type', 'format', 'protocol', 'mime_type', 'content_type']),
      label: stringValue(['label', 'quality', 'name']),
    );
  }
}
