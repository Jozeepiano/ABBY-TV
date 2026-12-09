# Orizon APK Research Notes

> Status: static-analysis notes gathered during the ESPOIR TV investigation. These are observations and strings found in the APK, not proof that every host or endpoint is currently reachable or functional. Do not treat this document as an API specification for Orizon.

## App and test environment

- App package: `com.orizonmobi.tv`
- Main activity: `com.orizonmobi.tv/.presentation.MainActivity`
- APK path used during the investigation: `C:\Users\BORESHA STUDIO\Downloads\Orizon TV.apk`
- Emulator: LDPlayer 14
- Android image: Android 14 / SDK 34 / x86_64
- ADB executable: `E:\LDPlayer\LDPlayer14\adb.exe`
- ADB serial: `emulator-5554`
- Host Wi-Fi IP used for proxy testing: `192.168.1.27`

## Candidate hosts observed

These hosts were seen in the APK investigation. Their exact role and current availability have not all been verified.

- `https://api3.aoneroom.com`
- `https://api6.aoneroom.com`
- `http://vod.afrotv.org`
- `https://moviebox.ph`
- `https://streamfree.top`
- `https://afrotv.pro`
- StarTimes-related host reference: `upms/ums/cdn.startimestv.com`

Notes from prior checks:
- `streamfree.top` root returned HTTP 200 during a basic check; some guessed `/api/v1/otv/*` paths returned 404. This does not establish the correct API base path.
- `afrotv.pro` was observed redirecting.
- A host appearing in an APK does not establish ownership, authorization, or that it is safe to depend on.

## Endpoint strings found during DEX inspection

The following strings were observed. They are unverified route candidates, not confirmed working endpoints.

### Categories and live channels

- `/v1/otv/categories`
- `/v1/otv/channels`
- `/v1/otv/channels/{channelId}/sources`

### Handshake and telemetry

- `/api/v1/otv/crypto/handshake`
- `/api/v1/otv/telemetry/incident`

### StreamFree

- `/v1/otv/streamfree/config`
- `/v1/otv/streamfree/status`
- `/v1/otv/streamfree/streams`
- `/v1/otv/streamfree/play`

### StarTimes and VDQL

- `/v1/otv/stmx/channels`
- `/v1/otv/stmx/credentials/{channelId}`
- `/v1/otv/vdql/credentials/{channelId}`

## Native libraries and implementation clues

Strings/symbols reported during static inspection:

- `librtcore.so`
- `libtrans.so`
- `Url_nativeBaseUrl`
- `NativeCrypto_nativeDecryptEnvelope`
- `VerifyTlsPeer`
- `Nb_nativeIsRooted` / `Nb_nativeIsFrida`
- Proxy-related native functions, including `getHttpProxyPort` and `initHttpProxyBuffer`
- References to RSA/AES cryptographic operations
- A token identifier string: `otv_token`
- HLS-related tags: `EXT-X-KEY`, `IV`, `KEYID`

These indicate that some app communication and playback paths may use cryptographic envelopes, transport verification, and protected media handling. This project will not attempt to extract tokens, decrypt protected media, bypass TLS verification/pinning, or circumvent subscriptions/DRM.

## Database table names observed

- `category_cache`
- `channel_cache`
- `streamfree_config_cache`
- `streamfree_streams_cache`
- `continue_watching`
- `downloads`
- `favourite_channel`
- `favourite_radio`
- `home_cache`
- `movie_cache`
- `youtube_cache`
- `radio_cache`

These names may be useful as design references for ESPOIR TV, but ESPOIR TV should use its own schema and data.

## Previous troubleshooting status

- LDPlayer global HTTP proxy was set to `192.168.1.27:8080`.
- Host-side `Test-NetConnection 192.168.1.27 -Port 8080` succeeded.
- Orizon process was observed with PID `12543` at the time of the check.
- Chrome navigation to `http://neverssl.com` did not produce a visible flow in mitmweb.
- mitmweb showed LDPlayer background-service requests, but no confirmed Orizon API request.
- Orizon Categories displayed `Category request failed 503`; Live TV displayed `Something went wrong`.
- The exact request responsible for the 503 was not captured or verified.

## How ESPOIR TV should use these notes

1. Treat these findings as architecture research only.
2. Build ESPOIR TV's own backend, database, and API contract.
3. Use only media streams and provider APIs that ESPOIR TV is authorized to access.
4. Test ESPOIR TV endpoints against our own backend and logs.
5. Do not copy Orizon credentials, tokens, private keys, protected stream URLs, or DRM workflows.
