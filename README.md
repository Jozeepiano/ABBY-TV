# ESPOIR TV

**YOUR ENTERTAINMENT. YOUR WORLD.**

ESPOIR TV is a Flutter application project for Android phones, Android TV and TV Boxes.

## Current foundation
- Flutter / Material 3 dark interface.
- ESPOIR TV home-cover artwork and Android TV launcher banner.
- TV-friendly navigation and mobile navigation.
- Live channel catalogue from the Africa M3U and LG Channels USA playlist.
- LG Channels XMLTV guide matched to playlist `tvg-id` values, with current and next programme labels.
- Stream endpoint reachability checks before channels are displayed.
- No subscription, payment or paywall code.

## Android application ID
`com.espoirtv.app`

## Android version support
The APK supports Android 5.0 (API 21) and later, including Android 9 TV (API 28).

## Build an APK
1. Open the **Actions** tab in this private repository.
2. Select **Build ESPOIR TV APK**.
3. Choose **Run workflow** and keep `mode` set to **check** for `flutter analyze` only.
4. Select `mode: build` only when you explicitly want an APK. Normal code pushes never start a build.
5. Download the `espoir-tv-release` artifact when the build succeeds.

## Channel sources
The app checks stream endpoint reachability, but an HTTP response does not guarantee successful playback. Some LG Channels streams are US-region restricted and may not play in Tanzania. Use only streams you are authorized to access.

## Development
Install Flutter stable, then run:

```bash
flutter pub get
flutter run
```
