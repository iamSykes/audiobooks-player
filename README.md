# Audiobooks

An Apple-inspired **Audiobookshelf** client for **Windows** and **Android** (including **Android Auto** and a compact home-screen playback widget), built with Flutter. Requires Audiobookshelf 2.26.0 or later.

## Features

- **Library & Sync**: Fast local SQLite (Drift) cache, full-text search, sorting, genre/status filters, clickable authors, full series pages, server Collections & Playlists in the desktop sidebar, and Socket.IO live updates.
- **Audio Engine**: Direct play with automatic **HLS transcoding fallback**, offline playback for downloaded books, background playback & lock-screen controls, audio ducking/pause handling for calls and navigation.
- **Listening Controls**: Chapter-aware mini-player, full-screen Now Playing with dynamic cover-sampled ambient backdrop (swipe down or Esc to close; chapters below the fold on desktop), **bookmark markers directly on the scrubber**, pitch-locked speed (`0.5×`–`3.0×`) with per-book memory & default reset, **smart rewind on resume**, **voice boost & loudness leveling**, **skip silence**, sleep timer with fade-out and **+15 min extend**, and active-device conflict warnings.
- **Discovery & Context Actions**: **Recommended** tab based on listening habits, **Trending** tab with Grid/List views, **Up Next in Series** prompt on book completion, and right-click / long-press quick-action menus on books.
- **Profile, Goals & Cross-Device Sync**: Listening stats, **daily listening ring, yearly book goal & 12-week heatmap**, profile picture & banner URL sync (`Audiobooks Profile` playlist), and cross-device **ratings & notes sync** (`Audiobooks Notes` playlist) with JSON clipboard backup/restore.
- **Offline Downloads**: Resumable multi-file downloader with cover caching, auto-delete completed books, **auto-download next planned book**, and **Wi-Fi-only auto-download guard**.
- **Android Auto & Home Widget**: Browse *Currently Listening* and *Downloaded* books in the car, plus a compact home-screen playback widget.
- **Self-Updates**: Both apps check for updates from GitHub Releases in the repository configured in `tool/github.json`.

## Run & Test

```bash
flutter pub get
flutter test
flutter run -d windows   # or build APK: flutter build apk --debug
```

To try the app without your own server, start the sample server in a second terminal:

```bash
dart run tool/fake_server.dart
```

Set `SCREENSHOTS` to an existing folder when running `flutter test` to save screenshots of each screen.

## Generated Files

| After changing | Run |
| --- | --- |
| `lib/core/db/schema.drift` | `dart run build_runner build` |
| `design/tokens.json` | `dart run tool/gen_tokens.dart` |

Architecture and design tokens are documented in `docs/`.

> **Note:** Do not run `tool/release.ps1` or `tool/publish-github.ps1` unless you intend to publish a live release update.
