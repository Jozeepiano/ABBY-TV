# ESPOIR TV

**YOUR ENTERTAINMENT. YOUR WORLD.**

ESPOIR TV is a Flutter application project for Android phones, Android TV and TV Boxes.

## Current foundation
- Flutter / Material 3 dark interface.
- ESPOIR TV home-cover artwork and Android TV launcher banner.
- Working Discover, Live TV, Categories and My Library navigation.
- Dedicated international Sports channels page and Streamfree live-event section.
- Sports XMLTV guide loaded from a remote JSON configuration, with gzip support and a playlist fallback.
- Live channel catalogue from the 6,783-entry deduplicated Streamline IPTV + Nexonic M3U, with the user-supplied Doubo playlist, Africa M3U and LG Channels USA as additional sources.
- Remote `channelPlaylists` configuration lets the TV source list be updated without rebuilding the APK; duplicate channel names and stream URLs are filtered.
- LG Channels XMLTV guide matched to playlist `tvg-id` values, with current and next programme labels.
- Channel catalogue appears without waiting for individual stream probes; playback errors are reported by the player.
- My Library can bookmark channels during the current app session.
- No subscription, payment or paywall code.

## Android application ID
`com.espoirtv.app`

## Android version support
The APK supports Android 5.0 (API 21) and later, including Android 9 TV (API 28).

## Build an APK
1. Open the **Actions** tab in this private repository.
2. Select **Build ESPOIR TV APK**.
3. Choose **Run workflow** and keep `mode` set to **check** for `flutter analyze` only.
4. The `espoir-tv-integration` branch runs the check-only workflow on pushes; APK builds still require choosing `mode: build` manually.
5. Download the `espoir-tv-release` artifact when the build succeeds.

## Sports guide configuration
The app reads `espoir-tv-config.json` for the Sports XMLTV URL. Change `sportsEpgUrl` there to switch guide providers without rebuilding the APK. If remote configuration is unavailable, the app falls back to the `x-tvg-url` value in `assets/sports.m3u`.

## Channel sources
The app checks stream endpoint reachability, but an HTTP response does not guarantee successful playback. Some LG Channels streams are US-region restricted and may not play in Tanzania. Use only streams you are authorized to access.

## Development
Install Flutter stable, then run:

```bash
flutter pub get
flutter run
```
