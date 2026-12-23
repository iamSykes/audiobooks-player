# Audiobooks

An Audiobookshelf client for Windows and Android, built with Flutter. It needs
Audiobookshelf 2.26.0 or later.

Working so far: sign-in, library sync, the offline library cache, search,
filters, book pages and live updates. Playback comes next.

## Run

Windows builds need Developer Mode (Settings > System > Advanced).

```powershell
flutter run -d windows
```

To try it without your own server, start the sample one in a second terminal.
It prints an address and sign-in to use:

```powershell
dart run tool/fake_server.dart
```

## Install and update

Install once, from your own terminal:

```powershell
powershell -ExecutionPolicy Bypass -File tool\release.ps1
powershell -ExecutionPolicy Bypass -File tool\install.ps1
```

Close any copy started from the build folder before building.

After that, `release.ps1` builds each new version into `dist` and publishes it as a
GitHub release, in the repository named in `tool/github.json`. Only the apps go
there, not the code. The installed apps find it under Settings > App update.
Sign-in and library are kept. With the Android SDK, adding `-Android` builds the
phone app too. Publishing needs the GitHub CLI, signed in with `gh auth login`.

Android only accepts updates signed with the same key as the installed app, so
keep that key: `tool\android-key.ps1` makes it once, in
`audiobooks-signing` in your user folder. Store a copy of that folder elsewhere.

## Test

```powershell
flutter test
```

Set the environment variable `SCREENSHOTS` to an existing folder to save a
picture of each screen.

## Generated files

| After changing | Run |
| --- | --- |
| `lib/core/db/schema.drift` | `dart run build_runner build` |
| `design/tokens.json` | `dart run tool/gen_tokens.dart` |

The architecture and design system are described in `docs/`.
