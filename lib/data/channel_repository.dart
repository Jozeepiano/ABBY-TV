import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_endpoints.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';

class ChannelRepository {
  Future<List<Channel>> loadChannels() async {
    final playlists = <String>[
      ApiEndpoints.africaPlaylist,
      ApiEndpoints.lgUsPlaylist,
    ];
    final allChannels = <Channel>[];
    for (final playlistUrl in playlists) {
      try {
        final response = await http.get(
          Uri.parse(playlistUrl),
          headers: const {'Accept': 'audio/x-mpegurl, application/vnd.apple.mpegurl, */*'},
        ).timeout(const Duration(seconds: 35));
        if (response.statusCode < 200 || response.statusCode >= 300) continue;
        allChannels.addAll(_parseM3u(response.body));
      } catch (_) {
        // Keep other playlist sources available if one provider is unreachable.
      }
    }
    if (allChannels.isEmpty) {
      throw Exception('Hakuna playlist iliyoweza kupakiwa.');
    }
    return _filterReachableChannels(allChannels);
  }

  Future<List<Channel>> _filterReachableChannels(List<Channel> channels) async {
    final playable = <Channel>[];
    const batchSize = 8;
    for (var start = 0; start < channels.length; start += batchSize) {
      final batch = channels.skip(start).take(batchSize);
      final checks = await Future.wait(batch.map(_isReachable));
      for (var i = 0; i < checks.length; i++) {
        if (checks[i]) playable.add(batch.elementAt(i));
      }
    }
    return playable;
  }

  Future<bool> _isReachable(Channel channel) async {
    final rawUrl = channel.streamUrl;
    if (rawUrl == null || rawUrl.isEmpty) return false;
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(rawUrl))
        ..headers.addAll(const {
          'Range': 'bytes=0-1023',
          'Accept': '*/*',
          'User-Agent': 'ABBY-TV/1.0',
        });
      final response = await client.send(request).timeout(const Duration(seconds: 8));
      final accepted = response.statusCode == 200 || response.statusCode == 206;
      await response.stream.listen((_) {}).cancel();
      return accepted;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  List<Channel> _parseM3u(String content) {
    final lines = const LineSplitter().convert(content);
    final channels = <Channel>[];
    final seenUrls = <String>{};
    String? pendingName;
    String? pendingGroup;
    String? pendingLogo;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTINF:')) {
        final comma = line.lastIndexOf(',');
        final metadata = comma >= 0 ? line.substring(0, comma) : line;
        final displayName = comma >= 0 ? line.substring(comma + 1).trim() : '';
        final attributes = <String, String>{};
        final attributePattern = RegExp(r'([\w-]+)="([^"]*)"');
        for (final match in attributePattern.allMatches(metadata)) {
          attributes[match.group(1)!.toLowerCase()] = match.group(2)!;
        }

        pendingName = displayName.isNotEmpty
            ? displayName
            : (attributes['tvg-name'] ?? attributes['tvg-id'] ?? 'Unknown channel');
        pendingGroup = attributes['group-title']?.trim();
        pendingLogo = attributes['tvg-logo']?.trim();
        continue;
      }

      if (line.startsWith('#')) continue;
      if (pendingName == null) continue;

      final uri = Uri.tryParse(line);
      if (uri == null || !uri.hasScheme ||
          (uri.scheme != 'http' && uri.scheme != 'https')) {
        pendingName = null;
        pendingGroup = null;
        pendingLogo = null;
        continue;
      }

      if (seenUrls.add(line)) {
        channels.add(Channel(
          id: line,
          name: pendingName!,
          category: (pendingGroup == null || pendingGroup!.isEmpty)
              ? 'Other'
              : pendingGroup!,
          logoUrl: pendingLogo == null || pendingLogo!.isEmpty
              ? null
              : pendingLogo,
          streamUrl: line,
          isVerified: false,
        ));
      }

      pendingName = null;
      pendingGroup = null;
      pendingLogo = null;
    }

    return channels;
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
}
