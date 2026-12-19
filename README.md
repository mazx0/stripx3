# StripX v3

A Flutter app for controlling compatible LED strips over Bluetooth Low Energy (BLE) and synchronizing lighting state between devices on the same local network.

## What it does

- Control power, brightness, animation, speed, color, and audio-reactive sensitivity.
- Connect to supported BLE strips, or run a local WebSocket host and pair a phone over Wi-Fi.
- Discover local hosts with UDP broadcast, with manual IP/port entry as a fallback.
- Save custom lighting scenes on the current device and apply them to the active strip or sync peer.
- Keep Windows running in the notification area when enabled; restore it from the tray menu.
- Check a version manifest, download release packages, and start the platform install/update flow.

**Sync is local-network only.** It does not use a cloud account or relay. The Windows desktop normally hosts; Android normally connects as a client. Either role can be changed in the connection screen.

## Platforms

| Platform | Status |
| --- | --- |
| Windows desktop | Build and CI release target. Windows tray support is available. |
| Android | Build and CI APK target. BLE and Wi-Fi sync are supported. Android requires user approval to install an updated APK. |
| Linux / macOS / iOS | Not currently configured or validated as release targets. Shared Flutter code is not a guarantee that these platforms work. |

## Build from source

Install Flutter and the platform toolchains, then run:

```sh
flutter pub get
flutter test
```

Run or build a supported target:

```sh
flutter run -d windows
flutter build windows --release

flutter run -d android
flutter build apk --release
```

The GitHub Actions workflow tests and packages Windows and Android builds. Windows output is a portable archive; Android output is an APK.

## Pair devices over Wi-Fi

1. Put the PC and Android device on the same Wi-Fi/LAN (guest networks and client isolation can block discovery).
2. Start the host on the PC. The default host port is `8765`; discovery uses UDP port `41235`.
3. On Android, open **Devices**, select a discovered host, or enter its IP and port manually.
4. Keep the host app running. Windows can minimize to the system tray; Android may pause networking when the OS backgrounds or restricts the app.

Allow StripX through the host computer's firewall for private/local networks. The app does not expose a remote internet service.

## Updates

The app checks the configured `version.json` manifest when automatic checks are enabled. A compatible release manifest needs a version and platform download URLs (Windows archive or executable, Android APK). Windows archive updates are unpacked over the current portable app directory after StripX exits. Android opens the system package installer, where the user must confirm installation. Updates cannot silently bypass operating-system security prompts.

If you publish your own releases, update `version.json` and `assets/version.json` with valid release URLs. Keep the manifest and package versions aligned. Test update packages on a clean install before distributing them.

## Project map

- `lib/screens/` — responsive Play, Devices, Scenes, and Settings views.
- `lib/providers/` — UI state, persistence coordination, BLE and network sync.
- `lib/network/` — WebSocket host/client protocol and UDP discovery.
- `lib/services/` — BLE, audio, local storage, Windows tray, and updates.
- `test/` — model, protocol, and core behavior tests.

## Notes

- BLE device support depends on the strip controller's protocol; not every LED product is compatible.
- Saved scenes and app preferences are stored locally on each device. They are not automatically copied between devices; applying a scene while connected sends its lighting state through the existing sync connection.
- Audio capture requires microphone permission and depends on the platform's available input devices.
