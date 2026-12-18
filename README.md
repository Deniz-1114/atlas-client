# Atlas client

A Flutter client for the [Atlas server](https://github.com/Deniz-1114/atlas-server).

## Run

```bash
flutter pub get
flutter run
```

The app can also be run on Flutter web:

```bash
flutter run -d chrome
```

## Connect to Atlas

Set the server address in **Settings**, or provide it at launch:

```bash
flutter run --dart-define=ATLAS_SERVER_URL=http://192.168.1.10:8085
```

Without that define, native Android emulators use `http://10.0.2.2:8085`, other native platforms use `http://127.0.0.1:8085`, and web builds use a relative API URL. The server’s default port is `8085`.

The settings dialog also supports the optional `X-Atlas-Token` admin token and Atlas multi-user sign-in. Session tokens are kept in memory and added to protected playback URLs when needed.

## Included areas

- Discover, search, title details, cast, seasons, episodes and recommendations
- My List with add/remove support
- Live TV channels, favorites and now/next guide
- Internet radio and local audio/video files
- Provider catalog
- YouTube and music search/playback
- Dark/light themes and four accent palettes

The design reference is the supplied Atlas Figma file (`xrPyIL3uGEj3qXSjek4m4b`). Playback uses an in-app player with video, audio, live-stream, seek, volume, and speed controls, plus an external-player fallback.
