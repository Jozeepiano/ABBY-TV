import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/channel.dart';

class ChannelRepository {
  static const List<String> _apiBaseUrls = [
    String.fromEnvironment(
      'ABBY_API_BASE_URL',
      defaultValue: 'https://api3.aoneroom.com',
    ),
    'https://api6.aoneroom.com',
  ];

  Future<List<Channel>> loadChannels() async {
    for (final baseUrl in _apiBaseUrls) {
      try {
        final remoteChannels = await _loadRemoteChannels(baseUrl);
        if (remoteChannels.isNotEmpty) return remoteChannels;
      } catch (_) {
        // Try the next configured API host, then use the bundled catalogue.
      }
    }
    return _loadLocalChannels();
  }

  Future<List<Channel>> _loadRemoteChannels(String apiBaseUrl) async {
    final base = apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/v1/otv/channels').replace(
      queryParameters: const {'platform': 'android_tv'},
    );

    final response = await http
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Channel catalogue request failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    final rows = _extractRows(decoded);
    return rows
        .whereType<Map>()
        .map((row) => Channel.fromJson(Map<String, dynamic>.from(row)))
        .where((channel) => channel.id.isNotEmpty && channel.name != 'Unknown channel')
        .toList(growable: false);
  }

  List<dynamic> _extractRows(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      for (final key in const ['data', 'channels', 'items', 'results', 'list']) {
        if (value.containsKey(key)) {
          final rows = _extractRows(value[key]);
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  Future<List<Channel>> _loadLocalChannels() async {
    final raw = await rootBundle.loadString('assets/channels.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Channel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
