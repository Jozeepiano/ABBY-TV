import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/channel.dart';

class ChannelRepository {
  Future<List<Channel>> loadChannels() async {
    final raw = await rootBundle.loadString('assets/channels.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Channel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
