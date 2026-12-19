# StripX

Control Bluetooth LED strips on Windows and Android. Adjust color, brightness, effects and audio response, or save a setup as a scene.

[Official releases](https://github.com/mazx0/stripx3/releases) · Windows portable ZIP and Android APK. Linux and iOS are not native release targets.

## Connect a phone

1. Connect the strip on the PC in **Devices** and start the host.
2. On the same trusted Wi-Fi, open **Devices** on Android. Select the PC or enter its LAN address and port `8765`. Discovery uses UDP `41235`.
3. Keep the host running. Enable minimize to tray in **Settings** to hide the Windows window without stopping the host.

The LAN protocol is unencrypted and has no access control. Anyone with access to the host port can control the lights and edit shared scenes. Use only a private, trusted network and never forward the port to the internet.

Lighting changes are shared live. While connected, clients use the host’s library of up to 32 scenes. A client’s private library returns on disconnect. Device permissions, microphone selection, tray and update preferences stay local. Android may suspend network activity in the background.

## Build and update

With Flutter and the platform toolchain installed, run `flutter pub get`, `flutter test`, then `flutter build windows --release` or `flutter build apk --release`.

When startup checks are enabled, StripX checks only `mazx0/stripx3` GitHub Releases. A newer stable ZIP or APK must match GitHub’s size and SHA-256 digest. Confirm installation in the app. Windows requires a writable installation folder. Android requires OS approval and a matching signing key; an older debug-signed build cannot upgrade in place to a differently signed APK.

For maintainers: increment the version and build number in `pubspec.yaml`, align the fallback version in `app_constants.dart`, then tag `vX.Y.Z`. Configure GitHub Actions secrets `STRIPX_KEYSTORE_BASE64`, `STRIPX_STORE_PASSWORD`, `STRIPX_ALIAS` and `STRIPX_KEY_PASSWORD` using the same release key for every tag. Untagged builds are for testing only.
