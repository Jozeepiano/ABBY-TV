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
        final channels = await _loadRemoteChannels(baseUrl);
        if (channels.isNotEmpty) return channels;
      } catch (_) {
        // Try the next API node.
      }
    }
    return _loadLocalChannels();
  }

  Future<List<ChannelSource>> loadChannelSources(String channelId) async {
    if (channelId.trim().isEmpty) return const [];
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final base = _cleanBase(baseUrl);
        final uri = Uri.parse(
          '$base${ApiEndpoints.channelSources(Uri.encodeComponent(channelId))}',
        ).replace(queryParameters: const {'platform': 'android_tv'});
        final response = await http.get(uri, headers: const {
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) continue;
        final rows = _extractSourceRows(jsonDecode(response.body));
        final sources = rows
            .whereType<Map>()
            .map((row) => ChannelSource.fromJson(Map<String, dynamic>.from(row)))
            .where((source) => source.directUrl != null || source.hasEmbeddedPlayer)
            .toList(growable: false);
        if (sources.isNotEmpty) return sources;
      } catch (_) {
        // Continue to secondary node.
      }
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> loadStreamfreeStreams({String? category}) async {
    Object? lastError;
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final query = <String, String>{};
        if (category != null && category.trim().isNotEmpty) {
          query['category'] = category.trim();
        }
        final uri = Uri.parse(
          '${_cleanBase(baseUrl)}${ApiEndpoints.streamfreeStreams}',
        ).replace(queryParameters: query.isEmpty ? null : query);
        final response = await http.get(uri, headers: const {
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 20));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = 'HTTP ${response.statusCode}';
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
    throw Exception('Streamfree streams hazikupatikana: $lastError');
  }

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
        final uri = Uri.parse(
          '${_cleanBase(baseUrl)}${ApiEndpoints.streamfreePlay}',
        ).replace(queryParameters: query);
        final response = await http.get(uri, headers: const {
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 25));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = 'HTTP ${response.statusCode}: ${response.body}';
          continue;
        }
        final decoded = jsonDecode(response.body);
        final data = _unwrapObject(decoded);
        if (data == null) {
          lastError = 'Muundo wa majibu ya API hautambuliki';
          continue;
        }
        final source = ChannelSource.fromJson(data);
        if (source.directUrl != null || source.hasEmbeddedPlayer) return source;
        lastError = 'Majibu hayana m3u8, embed_url au player_url';
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('Streamfree haikuweza kupata playback source: $lastError');
  }

  Future<Map<String, dynamic>> loadStreamfreeConfig() async {
    Object? lastError;
    for (final baseUrl in ApiEndpoints.apiBases) {
      try {
        final uri = Uri.parse(
          '${_cleanBase(baseUrl)}${ApiEndpoints.streamfreeConfig}',
        );
        final response = await http.get(uri, headers: const {
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = 'HTTP ${response.statusCode}';
          continue;
        }
        final data = _unwrapObject(jsonDecode(response.body));
        if (data != null) return data;
        lastError = 'Muundo wa config hautambuliki';
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception('Streamfree config haipatikani: $lastError');
  }

  String _cleanBase(String value) => value.replaceFirst(RegExp(r'/+$'), '');

  Map<String, dynamic>? _unwrapObject(dynamic value) {
    if (value is! Map) return null;
    final map = Map<String, dynamic>.from(value);
    if (map['success'] == false) return null;
    for (final key in const ['data', 'stream', 'source', 'result']) {
      final nested = map[key];
      if (nested is Map) return _unwrapObject(nested) ?? Map<String, dynamic>.from(nested);
    }
    return map;
  }

  Future<List<Channel>> _loadRemoteChannels(String apiBaseUrl) async {
    final uri = Uri.parse(
      '${_cleanBase(apiBaseUrl)}${ApiEndpoints.channels}',
    ).replace(queryParameters: const {'platform': 'android_tv'});
    final response = await http.get(uri, headers: const {
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Channel catalogue HTTP ${response.statusCode}');
    }
    return _extractRows(jsonDecode(response.body))
        .whereType<Map>()
        .map((row) => Channel.fromJson(Map<String, dynamic>.from(row)))
        .where((channel) => channel.id.isNotEmpty && channel.name != 'Unknown channel')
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
      if (const ['streamUrl', 'stream_url', 'url', 'm3u8', 'embed_url', 'player_url']
          .any(value.containsKey)) {
        return [value];
      }
      for (final key in const ['data', 'sources', 'items', 'results', 'list', 'source']) {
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
