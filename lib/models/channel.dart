class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.category,
    this.logoUrl,
    this.streamUrl,
    this.isVerified = false,
  });

  final String id;
  final String name;
  final String category;
  final String? logoUrl;
  final String? streamUrl;
  final bool isVerified;

  factory Channel.fromJson(Map<String, dynamic> json) {
    return Channel(
      id: json['id'] as String,
      name: json['name'] as String,
      category: (json['category'] as String?) ?? 'Other',
      logoUrl: json['logoUrl'] as String?,
      streamUrl: json['streamUrl'] as String?,
      isVerified: (json['isVerified'] as bool?) ?? false,
    );
  }
}
