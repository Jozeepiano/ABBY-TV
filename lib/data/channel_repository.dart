import 'dart:convert';
import 'dart:io' show gzip;

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../config/api_endpoints.dart';
import '../models/channel.dart';
import '../models/channel_source.dart';

class ChannelRepository {

  /// Loads movie channels from online M3U playlists in remote configuration.
  Future<List<Channel>> loadRemoteMovies() async {
    final config = await _loadRemoteConfig();
    final movies = config['movies'];
    if (movies is! Map || movies['enabled'] == false) return const [];
    final playlists = movies['playlists'];
    if (playlists is! List) return const [];
    final result = <Channel>[];
    final seen = <String>{};
    for (final item in playlists) {
      if (item is! Map || item['enabled'] == false) continue;
      final rawUrl = item['url']?.toString().trim();
      final uri = rawUrl == null ? null : Uri.tryParse(rawUrl);
      if (uri == null || !uri.hasAuthority ||
          (uri.scheme != 'https' && uri.scheme != 'http')) continue;
      try {
        final response = await http.get(uri, headers: const {
          'Accept': 'audio/x-mpegurl, application/vnd.apple.mpegurl, */*',
        }).timeout(const Duration(seconds: 35));
        if (response.statusCode < 200 || response.statusCode >= 300) continue;
        final parsed = await compute(_parseM3uInBackground, response.body);
        final category = item['category']?.toString().trim();
        for (final channel in parsed) {
          final stream = channel.streamUrl;
          if (stream == null || !seen.add(stream)) continue;
          result.add(Channel(
            id: channel.id, name: channel.name,
            category: category != null && category.isNotEmpty ? category : channel.category,
            logoUrl: channel.logoUrl, streamUrl: channel.streamUrl,
            tvgId: channel.tvgId, isVerified: channel.isVerified,
            httpHeaders: channel.httpHeaders, streamFormat: channel.streamFormat,
          ));
        }
      } catch (_) {
        // Keep loading other playlists if one source is unavailable.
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
    } catch (_) {}
    return const <String, dynamic>{};
  }

  static Future<List<Channel>>? _channelsCache;
  static Future<List<Channel>>? _sportsCache;

  Future<List<Channel>> loadSportsChannels() {
    return _sportsCache ??= _loadSportsChannels().catchError((Object error) {
      _sportsCache = null;
      throw error;
    });
  }

  Future<List<Channel>> _loadSportsChannels() async {
    final playlist = await rootBundle.loadString('assets/sports.m3u');
    final channels = await compute(_parseM3uInBackground, playlist);
    final guideUrl = await _loadSportsEpgUrl(playlist);
    final guide = await _loadEpg(sourceUrl: guideUrl);
    return _attachEpg(channels, guide);
  }

  Future<String?> _loadSportsEpgUrl(String playlist) async {
    try {
      final response = await http.get(
        Uri.parse(ApiEndpoints.sportsRemoteConfig),
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final config = jsonDecode(response.body);
        if (config is Map) {
          final value = config['sportsEpgUrl']?.toString().trim();
          final uri = value == null ? null : Uri.tryParse(value);
          if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
            return value;
          }
        }
      }
    } catch (_) {
      // Fall back to the playlist's XMLTV URL when remote config is unavailable.
    }
    final match = RegExp(r'x-tvg-url="([^"]+)"', caseSensitive: false)
        .firstMatch(playlist);
    return match?.group(1);
  }

  Future<List<String>> _loadRemoteChannelPlaylistUrls() async {
    try {
      final response = await http.get(
        Uri.parse(ApiEndpoints.sportsRemoteConfig),
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }
      final config = jsonDecode(response.body);
      if (config is! Map || config['channelPlaylists'] is! List) {
        return const [];
      }
      final urls = <String>[];
      for (final item in config['channelPlaylists'] as List) {
        if (item is Map && item['enabled'] == false) continue;
        final value = item is Map
            ? item['url']?.toString().trim()
            : item?.toString().trim();
        final uri = value == null ? null : Uri.tryParse(value);
        if (uri != null && uri.hasAuthority &&
            (uri.scheme == 'https' || uri.scheme == 'http')) {
          urls.add(value!);
        }
      }
      return urls;
    } catch (_) {
      return const [];
    }
  }

  Future<List<Channel>> loadChannels() {
    return _channelsCache ??= _loadChannels().catchError((Object error) {
      _channelsCache = null;
      throw error;
    });
  }

  Future<List<Channel>> _loadChannels() async {
    // Cache the combined catalogue so opening other screens does not redownload
    // every large playlist or reparse the full programme guide.
    // The curated all-category playlist loads first; later sources fill gaps.
    final remotePlaylists = await _loadRemoteChannelPlaylistUrls();
    // The remote config is the authoritative all-channel catalogue. Do not
    // append large fallback lists when it is available: that made the TV
    // screen wait for unrelated sources even after the main playlist loaded.
    final playlists = remotePlaylists.isNotEmpty
        ? remotePlaylists
        : <String>[ApiEndpoints.africaPlaylist, ApiEndpoints.lgUsPlaylist];
    final allChannels = <Channel>[];
    final seenUrls = <String>{};
    final seenNames = <String>{};
    for (final playlistUrl in playlists) {
      try {
        final response = await http.get(
          Uri.parse(playlistUrl),
          headers: const {
            'Accept': 'audio/x-mpegurl, application/vnd.apple.mpegurl, */*',
          },
        ).timeout(const Duration(seconds: 30));
        if (response.statusCode < 200 || response.statusCode >= 300) continue;
        final parsed = await compute(_parseM3uInBackground, response.body);
        for (final channel in parsed) {
          final stream = channel.streamUrl;
          if (stream == null || stream.isEmpty) continue;
          final normalizedName = channel.name.trim().toLowerCase();
          if (seenUrls.add(stream) && seenNames.add(normalizedName)) {
            allChannels.add(channel);
          }
        }
        // A valid main playlist is enough to populate Live TV. Avoid waiting
        // for secondary providers after thousands of channels are available.
        if (allChannels.isNotEmpty) break;
      } catch (_) {
        // Try the next configured source only when this source fails.
      }
    }
    if (allChannels.isEmpty) {
      throw Exception('Hakuna playlist iliyoweza kupakiwa.');
    }
    // EPG is optional and must never block the initial channel catalogue.
    return allChannels;
  }



  Future<Map<String, List<_EpgProgramme>>> _loadEpg({String? sourceUrl}) async {
    try {
      final response = await http.get(
        Uri.parse(sourceUrl ?? ApiEndpoints.lgUsEpg),
        headers: const {'Accept': 'application/xml, text/xml, */*'},
      ).timeout(const Duration(seconds: 35));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const {};
      }

      final xmlText = (sourceUrl ?? ApiEndpoints.lgUsEpg).toLowerCase().split('?').first.endsWith('.gz')
          ? utf8.decode(gzip.decode(response.bodyBytes))
          : response.body;
      return await compute(_parseEpgXmlInBackground, xmlText);
    } catch (_) {
      // EPG is optional: channels remain available when the guide is offline.
      return const {};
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


List<Channel> _parseM3uInBackground(String content) {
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
      pendingFormat = attributes['format'] ?? attributes['type'];
      pendingHeaders.clear();
      for (final entry in attributes.entries) {
        final key = entry.key.toLowerCase();
        if (key.startsWith('http-')) {
          final header = switch (key) {
            'http-user-agent' => 'User-Agent',
            'http-referrer' => 'Referer',
            'http-origin' => 'Origin',
            'http-cookie' => 'Cookie',
            _ => key.substring(5),
          };
          pendingHeaders[header] = entry.value;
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
        if (key == 'http-user-agent') pendingHeaders['User-Agent'] = value;
        if (key == 'http-referrer') pendingHeaders['Referer'] = value;
        if (key == 'http-origin') pendingHeaders['Origin'] = value;
      }
      continue;
    }
    if (line.startsWith('#EXTHTTP:')) {
      try {
        final decoded = jsonDecode(line.substring('#EXTHTTP:'.length));
        if (decoded is Map) {
          decoded.forEach((key, value) => pendingHeaders[key.toString()] = value.toString());
        }
      } catch (_) {}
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
        streamFormat: pendingFormat ?? (uri.path.toLowerCase().endsWith('.mpd') ? 'dash' : uri.path.toLowerCase().endsWith('.m3u8') ? 'hls' : null),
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

Map<String, List<_EpgProgramme>> _parseEpgXmlInBackground(String xmlText) {
  final document = XmlDocument.parse(xmlText);
  final programmes = <String, List<_EpgProgramme>>{};
  for (final node in document.descendants.whereType<XmlElement>()) {
    if (node.name.local != 'programme') continue;
    final channelId = node.getAttribute('channel')?.trim();
    final start = _parseXmltvDateInBackground(node.getAttribute('start'));
    final stop = _parseXmltvDateInBackground(node.getAttribute('stop'));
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
}

DateTime? _parseXmltvDateInBackground(String? value) {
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
