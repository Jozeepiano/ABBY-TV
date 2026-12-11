class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.category,
    this.logoUrl,
    this.streamUrl,
    this.tvgId,
    this.nowPlaying,
    this.nextPlaying,
    this.isVerified = false,
    this.httpHeaders = const {},
    this.streamFormat,
  });

  final String id;
  final String name;
  final String category;
  final String? logoUrl;
  final String? streamUrl;
  final String? tvgId;
  final String? nowPlaying;
  final String? nextPlaying;
  final bool isVerified;
  final Map<String, String> httpHeaders;
  final String? streamFormat;

  static Map<String, String> _headersFromJson(dynamic value) {
    if (value is! Map) return const {};
    return value.map((key, item) => MapEntry(key.toString(), item.toString()));
  }

  factory Channel.fromJson(Map<String, dynamic> json) {
    final categoryValue = json['category'];
    final categoryName = categoryValue is Map
        ? (categoryValue['name'] ?? categoryValue['title'])?.toString()
        : categoryValue?.toString();

    return Channel(
      id: (json['id'] ?? json['channel_id'] ?? json['uuid'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? json['channel_name'] ?? 'Unknown channel').toString(),
      category: (categoryName ??
              json['category_name'] ??
              json['category_title'] ??
              'Other')
          .toString(),
      logoUrl: (json['logoUrl'] ??
              json['logo_url'] ??
              json['logo'] ??
              json['thumbnail_url'])
          ?.toString(),
      streamUrl: (json['streamUrl'] ??
              json['stream_url'] ??
              json['url'] ??
              json['play_url'])
          ?.toString(),
      tvgId: (json['tvgId'] ?? json['tvg_id'])?.toString(),
      nowPlaying: json['nowPlaying']?.toString(),
      nextPlaying: json['nextPlaying']?.toString(),
      isVerified: json['isVerified'] == true || json['is_verified'] == true,
      httpHeaders: _headersFromJson(json['headers'] ?? json['http_headers']),
      streamFormat: (json['streamFormat'] ?? json['stream_format'] ?? json['format'])?.toString(),
    );
  }
}
