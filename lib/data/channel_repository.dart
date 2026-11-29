import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../config/api_endpoints.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';

class ChannelRepository {
  Future<List<Channel>> loadChannels() async {
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final remoteChannels = await _loadRemoteChannels(baseUrl);
        if (remoteChannels.isNotEmpty) return remoteChannels;
      } catch (_) {
        // Try the secondary API node, then the bundled catalogue.
      }
    }
    return _loadLocalChannels();
  }

  Future<List<ChannelSource>> loadChannelSources(String channelId) async {
    if (channelId.trim().isEmpty) return const [];
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final base = baseUrl.replaceFirst(RegExp(r'/+$'), '');
        // Orizon's ApiService requires platform=android_tv for source lookup.
        final uri = Uri.parse(
          '$base${ApiEndpoints.channelSources(Uri.encodeComponent(channelId))}',
        ).replace(queryParameters: const {'platform': 'android_tv'});
        final response = await http
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        final rows = _extractSourceRows(decoded);
        final sources = rows
            .whereType<Map>()
            .map((row) =>
                ChannelSource.fromJson(Map<String, dynamic>.from(row)))
            .where((source) =>
                source.directUrl != null || source.hasEmbeddedPlayer)
            .toList(growable: false);
        if (sources.isNotEmpty) return sources;
      } catch (_) {
        // Continue to the next API node.
      }
    }
    return const [];
  }

  /// Loads Streamfree events. The API returns stream metadata, not necessarily
  /// a playable URL; playback must go through resolveStreamfreePlay().
  Future<List<Map<String, dynamic>>> loadStreamfreeStreams({String? category}) async {
    Object? lastError;
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final query = <String, String>{};
        if (category != null && category.trim().isNotEmpty) {
          query['category'] = category.trim();
        }
        final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+
    final base = apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base${ApiEndpoints.channels}').replace(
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
        .where((channel) =>
            channel.id.isNotEmpty && channel.name != 'Unknown channel')
        .toList(growable: false);
  }

  List<dynamic> _extractRows(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      for (final key in const ['data', 'channels', 'streams', 'items', 'results', 'list']) {
        if (value.containsKey(key)) {
          final rows = _extractRows(value[key]);
          if (rows.isNotEmpty) return rows;
        }
      }
    }
    return const [];
  }

  List<dynamic> _extractSourceRows(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      // Some APIs return one source object instead of an array.
      if (const [
        'streamUrl', 'stream_url', 'url', 'm3u8', 'embed_url', 'player_url'
      ].any(value.containsKey)) {
        return [value];
      }
      for (final key in const [
        'data', 'sources', 'items', 'results', 'list', 'source'
      ]) {
        if (value.containsKey(key)) {
          final rows = _extractSourceRows(value[key]);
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
), '')}${ApiEndpoints.streamfreeStreams}')
            .replace(queryParameters: query.isEmpty ? null : query);
        final response = await http.get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 20));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = Exception('Streamfree streams HTTP ${response.statusCode}');
          continue;
        }
        final rows = _extractRows(jsonDecode(response.body));
        return rows.whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList(growable: false);
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('Streamfree streams hazikupatikana kwenye API nodes: $lastError');
  }

  /// Resolves one Streamfree event using the API's documented query fields.
  /// No playback token is fabricated; pass the valid OTV token when available.
  Future<ChannelSource> resolveStreamfreePlay({
    required String category,
    required String key,
    String quality = '1080p',
    String? matchTimestamp,
    String? otvToken,
  }) async {
    Object? lastError;
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final query = <String, String>{
          'category': category,
          'key': key,
          'quality': quality,
          if (matchTimestamp != null && matchTimestamp.isNotEmpty)
            'match_timestamp': matchTimestamp,
          if (otvToken != null && otvToken.isNotEmpty) 'otv_token': otvToken,
        };
        final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+
    final base = apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base${ApiEndpoints.channels}').replace(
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
        .where((channel) =>
            channel.id.isNotEmpty && channel.name != 'Unknown channel')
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

  List<dynamic> _extractSourceRows(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      // Some APIs return one source object instead of an array.
      if (const [
        'streamUrl', 'stream_url', 'url', 'm3u8', 'embed_url', 'player_url'
      ].any(value.containsKey)) {
        return [value];
      }
      for (final key in const [
        'data', 'sources', 'items', 'results', 'list', 'source'
      ]) {
        if (value.containsKey(key)) {
          final rows = _extractSourceRows(value[key]);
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
), '')}${ApiEndpoints.streamfreePlay}')
            .replace(queryParameters: query);
        final response = await http.get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 25));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = Exception('Streamfree play HTTP ${response.statusCode}: ${response.body}');
          continue;
        }
        final decoded = jsonDecode(response.body);
        final data = decoded is Map && decoded['data'] is Map
            ? Map<String, dynamic>.from(decoded['data'] as Map)
            : decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
        if (decoded is Map && decoded['success'] == false) {
          lastError = Exception(decoded['message']?.toString() ?? 'Streamfree resolve failed');
          continue;
        }
        final source = ChannelSource.fromJson(data);
        if (source.directUrl != null || source.hasEmbeddedPlayer) return source;
        lastError = Exception('API imejibu bila m3u8, embed_url au player_url');
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('Streamfree haikuweza ku-resolve stream: $lastError');
  }

  Future<Map<String, dynamic>> loadStreamfreeConfig() async {
    Object? lastError;
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+
    final base = apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base${ApiEndpoints.channels}').replace(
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
        .where((channel) =>
            channel.id.isNotEmpty && channel.name != 'Unknown channel')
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

  List<dynamic> _extractSourceRows(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      // Some APIs return one source object instead of an array.
      if (const [
        'streamUrl', 'stream_url', 'url', 'm3u8', 'embed_url', 'player_url'
      ].any(value.containsKey)) {
        return [value];
      }
      for (final key in const [
        'data', 'sources', 'items', 'results', 'list', 'source'
      ]) {
        if (value.containsKey(key)) {
          final rows = _extractSourceRows(value[key]);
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
), '')}${ApiEndpoints.streamfreeConfig}');
        final response = await http.get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = Exception('Streamfree config HTTP ${response.statusCode}');
          continue;
        }
        final decoded = jsonDecode(response.body);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
        lastError = Exception('Unexpected Streamfree config response');
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('Streamfree config haipatikani: $lastError');
  }

  Future<List<Channel>> _loadRemoteChannels(String apiBaseUrl) async {
    final base = apiBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base${ApiEndpoints.channels}').replace(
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
        .where((channel) =>
            channel.id.isNotEmpty && channel.name != 'Unknown channel')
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

  List<dynamic> _extractSourceRows(dynamic value) {
    if (value is List) return value;
    if (value is Map) {
      // Some APIs return one source object instead of an array.
      if (const [
        'streamUrl', 'stream_url', 'url', 'm3u8', 'embed_url', 'player_url'
      ].any(value.containsKey)) {
        return [value];
      }
      for (final key in const [
        'data', 'sources', 'items', 'results', 'list', 'source'
      ]) {
        if (value.containsKey(key)) {
          final rows = _extractSourceRows(value[key]);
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
