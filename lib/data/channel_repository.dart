import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/channel.dart';

class ChannelRepository {
  static const _playlistKey = 'abby_playlist_url';
  static const _timeout = Duration(seconds: 20);

  Future<String> getPlaylistUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_playlistKey) ?? '';
  }

  Future<void> savePlaylistUrl(String value) async {
    final prefs = await SharedPreferences.getInstance();
    final cleaned = value.trim();
    if (cleaned.isEmpty) {
      await prefs.remove(_playlistKey);
      return;
    }
    final uri = Uri.tryParse(cleaned);
    if (uri == null || !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw const FormatException('Weka URL kamili inayoanza na https:// au http://');
    }
    await prefs.setString(_playlistKey, cleaned);
  }

  Future<List<Channel>> loadChannels() async {
    final playlistUrl = await getPlaylistUrl();
    if (playlistUrl.isNotEmpty) {
      final response = await http
          .get(Uri.parse(playlistUrl), headers: const {'Accept': '*/*'})
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Playlist server imerudisha HTTP ${response.statusCode}.');
      }
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      final parsed = parseM3u(body);
      if (parsed.isEmpty) {
        throw const FormatException('Playlist imefunguka lakini haina channel za M3U zinazotambulika.');
      }
      return parsed;
    }

    final raw = await rootBundle.loadString('assets/channels.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Channel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  List<Channel> parseM3u(String content) {
    final lines = const LineSplitter().convert(content);
    final channels = <Channel>[];
    String? pendingName;
    String? pendingLogo;
    String? pendingCategory;
    String? pendingId;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTINF:')) {
        final comma = line.lastIndexOf(',');
        final metadata = comma >= 0 ? line.substring(0, comma) : line;
        final displayName = comma >= 0 ? line.substring(comma + 1).trim() : '';
        pendingName = _attribute(metadata, 'tvg-name') ?? displayName;
        if (pendingName == null || pendingName!.isEmpty) {
          pendingName = displayName.isEmpty ? 'Channel ${channels.length + 1}' : displayName;
        }
        pendingLogo = _attribute(metadata, 'tvg-logo');
        pendingCategory = _attribute(metadata, 'group-title') ?? 'Other';
        pendingId = _attribute(metadata, 'tvg-id');
      } else if (!line.startsWith('#') && pendingName != null) {
        final uri = Uri.tryParse(line);
        if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
          channels.add(Channel(
            id: (pendingId?.isNotEmpty == true) ? pendingId! : 'playlist-${channels.length + 1}',
            name: pendingName!,
            category: pendingCategory ?? 'Other',
            logoUrl: pendingLogo,
            streamUrl: line,
            isVerified: true,
          ));
        }
        pendingName = null;
        pendingLogo = null;
        pendingCategory = null;
        pendingId = null;
      }
    }
    return channels;
  }

  String? _attribute(String source, String name) {
    final pattern = RegExp('(?:^|\\s)${RegExp.escape(name)}="([^"]*)"', caseSensitive: false);
    return pattern.firstMatch(source)?.group(1);
  }
}
