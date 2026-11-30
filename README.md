# ABBY TV

**YOUR ENTERTAINMENT. YOUR WORLD.**

ABBY TV is a Flutter application project for Android phones, Android TV and TV Boxes.

## Current foundation
- Flutter / Material 3 dark interface.
- TV-friendly navigation and mobile navigation.
- Live TV landing screen and channel-guide placeholder.
- No subscription, payment or paywall code.

## Android application ID
`com.abbytv.app`

## Build an APK
1. Open the **Actions** tab in this private repository.
2. Select **Build ABBY TV APK**.
3. Choose **Run workflow** and keep `mode` set to **check** for `flutter analyze` only.
4. Select `mode: build` only when you explicitly want an APK. Normal code pushes never start a build.
5. Download the `abby-tv-release` artifact when the build succeeds.

## Channel sources
The channel guide is intentionally empty until channel names, logos and authorized playable stream URLs have been verified. A channel label alone does not prove that a working or licensed stream is available.

## Development
Install Flutter stable, then run:

```bash
flutter pub get
flutter run
```
