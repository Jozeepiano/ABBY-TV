Map<String, String> _stringHeaders(dynamic value) {
  if (value is! Map) return const {};
  return value.map((key, item) => MapEntry(key.toString(), item.toString()));
}

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.category,
    this.logoUrl,
    this.streamUrl,
    this.headers = const {},
    this.streamType,
    this.tvgId,
    this.nowPlaying,
    this.nextPlaying,
    this.isVerified = false,
  });

  final String id;
  final String name;
  final String category;
  final String? logoUrl;
  final String? streamUrl;
  final Map<String, String> headers;
  final String? streamType;
  final String? tvgId;
  final String? nowPlaying;
  final String? nextPlaying;
  final bool isVerified;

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
      headers: _stringHeaders(json['headers'] ?? json['http_headers']),
      streamType: (json['streamType'] ?? json['stream_type'] ?? json['format'] ?? json['type'])?.toString(),
      tvgId: (json['tvgId'] ?? json['tvg_id'])?.toString(),
      nowPlaying: json['nowPlaying']?.toString(),
      nextPlaying: json['nextPlaying']?.toString(),
      isVerified: json['isVerified'] == true || json['is_verified'] == true,
    );
  }
}
