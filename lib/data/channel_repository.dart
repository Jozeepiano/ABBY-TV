import 'dart:convert';
import 'dart:io' show gzip;

import 'package:http/http.dart' as http;
import 'package:flutter/services.dart' show rootBundle;
import 'package:xml/xml.dart';

import '../config/api_endpoints.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';

class ChannelRepository {
  Future<List<Channel>> loadSportsChannels() async {
    final playlist = await rootBundle.loadString('assets/sports.m3u');
    final channels = _parseM3u(playlist);
    final guideUrl = await _loadSportsEpgUrl(playlist);
    final guide = await _loadEpg(sourceUrl: guideUrl);
    return _attachEpg(channels, guide);
  }


  /// Loads movie entries from M3U playlists declared in the online remote config.
  /// Movie playlists are intentionally not bundled into the APK.
  Future<List<Channel>> loadRemoteMovies() async {
    final config = await _loadRemoteConfig();
    final movies = config['movies'];
    if (movies is! Map || movies['enabled'] == false) return const [];

    final rawPlaylists = movies['playlists'];
    if (rawPlaylists is! List) return const [];

    final result = <Channel>[];
    final seenUrls = <String>{};
    for (final item in rawPlaylists) {
      if (item is! Map || item['enabled'] == false) continue;
      final url = item['url']?.toString().trim();
      final uri = url == null ? null : Uri.tryParse(url);
      if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) continue;

      try {
        final response = await http.get(
          uri,
          headers: const {'Accept': 'audio/x-mpegurl, application/vnd.apple.mpegurl, */*'},
        ).timeout(const Duration(seconds: 35));
        if (response.statusCode < 200 || response.statusCode >= 300) continue;

        final overrideCategory = item['category']?.toString().trim();
        for (final channel in _parseM3u(response.body)) {
          final stream = channel.streamUrl;
          if (stream == null || !seenUrls.add(stream)) continue;
          result.add(Channel(
            id: channel.id,
            name: channel.name,
            category: overrideCategory != null && overrideCategory.isNotEmpty
                ? overrideCategory
                : channel.category,
            logoUrl: channel.logoUrl,
            streamUrl: channel.streamUrl,
            tvgId: channel.tvgId,
            isVerified: channel.isVerified,
            httpHeaders: channel.httpHeaders,
            streamFormat: channel.streamFormat,
          ));
        }
      } catch (_) {
        // One unavailable movie playlist must not block other configured lists.
      }
    }
    return result;
  }

  Future<Map<String, dynamic>> _loadRemoteConfig() async {
    try {
      final response = await http.get(
        Uri.parse(ApiEndpoints.sportsRemoteConfig),
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 12));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Keep the app usable when remote configuration is temporarily offline.
    }
    return const <String, dynamic>{};
  }

  Future<String?> _loadSportsEpgUrl(String playlist) async {
    // Remote config lets guide providers be changed without replacing the APK.
    try {
      final config = await _loadRemoteConfig();
      final value = config['sportsEpgUrl']?.toString().trim();
      final uri = value == null ? null : Uri.tryParse(value);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        return value;
      }
    } catch (_) {
      // Fall back to the x-tvg-url declared by the bundled sports playlist.
    }
    final match = RegExp(r'x-tvg-url=\"([^\"]+)\"', caseSensitive: false)
        .firstMatch(playlist);
    return match?.group(1);
  }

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
    final guideFuture = _loadEpg();
    final guide = await guideFuture;
    return _attachEpg(allChannels, guide);
  }

  String? _inferStreamFormat(Uri uri) {
    final path = uri.path.toLowerCase();
    if (path.endsWith('.m3u8')) return 'hls';
    if (path.endsWith('.mpd')) return 'dash';
    if (path.endsWith('.ism') || path.contains('.ism/manifest')) return 'smooth';
    return null;
  }

  Future<List<Channel>> _filterReachableChannels(List<Channel> channels) async {
    final playable = <Channel>[];
    // Probe multiple streams concurrently so the full guide does not load
    // eight channels at a time across hundreds of sequential batches.
    const batchSize = 32;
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
        ..headers.addAll(channel.httpHeaders)
        ..headers.putIfAbsent('Accept', () => '*/*')
        ..headers.putIfAbsent('User-Agent', () => 'ESPOIR-TV/1.0');
      final response = await client.send(request).timeout(const Duration(seconds: 5));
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
    String? pendingTvgId;
    String? pendingFormat;
    final pendingHeaders = <String, String>{};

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
        pendingTvgId = attributes['tvg-id']?.trim();
        pendingHeaders.clear();
        pendingFormat = attributes['format'] ?? attributes['type'];
        for (final entry in attributes.entries) {
          final key = entry.key.toLowerCase();
          final value = entry.value.trim();
          if (value.isEmpty) continue;
          if (key.startsWith('http-')) {
            final headerName = switch (key) {
              'http-user-agent' => 'User-Agent',
              'http-referrer' => 'Referer',
              'http-origin' => 'Origin',
              'http-cookie' => 'Cookie',
              'http-authorization' => 'Authorization',
              _ => key.substring(5),
            };
            pendingHeaders[headerName] = value;
          } else if (const ['user-agent', 'referer', 'referrer', 'origin', 'cookie', 'authorization'].contains(key)) {
            final headerName = switch (key) {
              'user-agent' => 'User-Agent',
              'referer' || 'referrer' => 'Referer',
              'origin' => 'Origin',
              'cookie' => 'Cookie',
              _ => 'Authorization',
            };
            pendingHeaders[headerName] = value;
          }
        }
        continue;
      }

      if (line.startsWith('#EXTVLCOPT:')) {
        final option = line.substring('#EXTVLCOPT:'.length);
        final split = option.indexOf('=');
        if (split > 0) {
          final key = option.substring(0, split).trim().toLowerCase();
          final value = option.substring(split + 1).trim();
          if (key == 'http-user-agent' || key == 'http-referrer' || key == 'http-origin') {
            final header = key == 'http-user-agent' ? 'User-Agent' : key == 'http-referrer' ? 'Referer' : 'Origin';
            pendingHeaders[header] = value;
          }
        }
        continue;
      }

      if (line.startsWith('#EXTHTTP:')) {
        try {
          final decoded = jsonDecode(line.substring('#EXTHTTP:'.length));
          if (decoded is Map) {
            decoded.forEach((key, value) => pendingHeaders[key.toString()] = value.toString());
          }
        } catch (_) {
          // Ignore malformed optional header metadata.
        }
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
        pendingTvgId = null;
        pendingFormat = null;
        pendingHeaders.clear();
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
          tvgId: pendingTvgId == null || pendingTvgId!.isEmpty ? null : pendingTvgId,
          isVerified: false,
          httpHeaders: Map<String, String>.from(pendingHeaders),
          streamFormat: pendingFormat ?? _inferStreamFormat(uri),
        ));
      }

      pendingName = null;
      pendingGroup = null;
      pendingLogo = null;
      pendingTvgId = null;
      pendingFormat = null;
      pendingHeaders.clear();
    }

    return channels;
  }


  Future<Map<String, List<_EpgProgramme>>> _loadEpg({String? sourceUrl}) async {
    try {
      final url = sourceUrl ?? ApiEndpoints.lgUsEpg;
      final response = await http.get(
        Uri.parse(url),
        headers: const {'Accept': 'application/xml, text/xml, */*'},
      ).timeout(const Duration(seconds: 35));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const {};
      }

      final xmlText = url.toLowerCase().split('?').first.endsWith('.gz')
          ? utf8.decode(gzip.decode(response.bodyBytes))
          : response.body;
      final document = XmlDocument.parse(xmlText);
      final programmes = <String, List<_EpgProgramme>>{};
      for (final node in document.descendants.whereType<XmlElement>()) {
        if (node.name.local != 'programme') continue;
        final channelId = node.getAttribute('channel')?.trim();
        final start = _parseXmltvDate(node.getAttribute('start'));
        final stop = _parseXmltvDate(node.getAttribute('stop'));
        final titleElements = node.findElements('title');
        final title = titleElements.isEmpty ? null : titleElements.first.innerText.trim();
        if (channelId == null || channelId.isEmpty ||
            start == null || stop == null || title == null || title.isEmpty) {
          continue;
        }
        programmes.putIfAbsent(channelId, () => <_EpgProgramme>[]).add(
          _EpgProgramme(start: start, stop: stop, title: title),
        );
      }
      for (final items in programmes.values) {
        items.sort((a, b) => a.start.compareTo(b.start));
      }
      return programmes;
    } catch (_) {
      // EPG is optional: channels remain available when the guide is offline.
      return const {};
    }
  }

  DateTime? _parseXmltvDate(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{14})(?:\s*([+-])(\d{2})(\d{2}))?')
        .firstMatch(value.trim());
    if (match == null) return null;
    final stamp = match.group(1)!;
    try {
      var result = DateTime.utc(
        int.parse(stamp.substring(0, 4)),
        int.parse(stamp.substring(4, 6)),
        int.parse(stamp.substring(6, 8)),
        int.parse(stamp.substring(8, 10)),
        int.parse(stamp.substring(10, 12)),
        int.parse(stamp.substring(12, 14)),
      );
      final sign = match.group(2);
      if (sign != null) {
        final offset = Duration(
          hours: int.parse(match.group(3)!),
          minutes: int.parse(match.group(4)!),
        );
        result = sign == '+' ? result.subtract(offset) : result.add(offset);
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  List<Channel> _attachEpg(
    List<Channel> channels,
    Map<String, List<_EpgProgramme>> guide,
  ) {
    if (guide.isEmpty) return channels;
    final now = DateTime.now().toUtc();
    return channels.map((channel) {
      final id = channel.tvgId;
      if (id == null || id.isEmpty) return channel;
      final schedule = guide[id];
      if (schedule == null || schedule.isEmpty) return channel;
      _EpgProgramme? current;
      _EpgProgramme? next;
      for (final programme in schedule) {
        if (!now.isBefore(programme.start) && now.isBefore(programme.stop)) {
          current = programme;
        } else if (programme.start.isAfter(now)) {
          next = programme;
          break;
        }
      }
      if (current == null && next == null) return channel;
      return Channel(
        id: channel.id,
        name: channel.name,
        category: channel.category,
        logoUrl: channel.logoUrl,
        streamUrl: channel.streamUrl,
        tvgId: channel.tvgId,
        nowPlaying: current?.title,
        nextPlaying: next?.title,
        isVerified: channel.isVerified,
        httpHeaders: channel.httpHeaders,
        streamFormat: channel.streamFormat,
      );
    }).toList(growable: false);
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

class _EpgProgramme {
  const _EpgProgramme({
    required this.start,
    required this.stop,
    required this.title,
  });

  final DateTime start;
  final DateTime stop;
  final String title;
}
