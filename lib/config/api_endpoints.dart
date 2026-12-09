/// ESPOIR TV service endpoints collected during the Orizon TV APK analysis.
/// These are endpoint candidates/configuration, not a guarantee that the
/// third-party services will authorize this app or return playable streams.
class ApiEndpoints {
  ApiEndpoints._();

  // Public playlist and programme guide sources.
  static const String africaPlaylist = 'https://iptv-org.github.io/iptv/regions/afr.m3u';
  static const String lgUsPlaylist = 'https://raw.githubusercontent.com/BuddyChewChew/lg-playlist-generator/refs/heads/main/lg_channels_us.m3u';
  static const String lgUsEpg = 'https://raw.githubusercontent.com/BuddyChewChew/lg-playlist-generator/main/lg_channels_us.xml';
  static const String sportsRemoteConfig =
      'https://raw.githubusercontent.com/Jozeepiano/ESPOIR-TV/refs/heads/espoir-tv-integration/espoir-tv-config.json';

  // Primary API nodes.
  static const String api3 = 'https://api3.aoneroom.com';
  static const String api6 = 'https://api6.aoneroom.com';
  static const String vod = 'http://vod.afrotv.org';
  static const String moviebox = 'https://moviebox.ph/';

  static const List<String> apiBases = [api3, api6];

  // Orizon API fallback paths identified in the APK.
  static const String categories = '/v1/otv/categories';
  static const String channels = '/v1/otv/channels';
  static String channelSources(String channelId) =>
      '/v1/otv/channels/$channelId/sources';

  static const String startimesChannels = '/v1/otv/stmx/channels';
  static String startimesCredentials(String channelId) =>
      '/v1/otv/stmx/credentials/$channelId';
  static String vdqlCredentials(String channelId) =>
      '/v1/otv/vdql/credentials/$channelId';

  static const String streamfreeConfig = '/v1/otv/streamfree/config';
  static const String streamfreeStatus = '/v1/otv/streamfree/status';
  static const String streamfreeStreams = '/v1/otv/streamfree/streams';
  static const String streamfreePlay = '/v1/otv/streamfree/play';

  // External Startimes services referenced by the APK.
  static const String startimesUpms = 'https://upms.startimestv.com';
  static const String startimesUms = 'https://ums.startimestv.com';
  static const String startimesCdn = 'https://cdn.startimestv.com';

  // IP/location diagnostics referenced by the APK. Not used to bypass
  // geographic restrictions.
  static const String ipWho = 'https://ipwho.is';
  static const String ipApi = 'https://ipapi.co';
  static const String cloudflareTrace =
      'https://cloudflare.com/cdn-cgi/trace';
}
