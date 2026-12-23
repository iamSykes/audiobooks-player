# Audiobookshelf client: Phase 1 architecture

23 December 2026. Awaiting approval; no application code has been written.

**Scope: Windows and Android, including Android Auto.** iOS, macOS and CarPlay are out, because building them needs a Mac.

API facts here come from reading the Audiobookshelf (ABS) server source at **v3.0.1**, released 22 December 2026. Nothing has been run against a live server yet. Points that still need a real device or server are listed in section 9.

## 1. Decisions for you

| # | Decision | Recommendation | Why |
|---|---|---|---|
| 1 | App framework | Flutter | One UI and one sync engine on Windows and Android |
| 2 | Where "Planned to Listen" lives | A **playlist** in each library, not a collection | Collections are shared with every user on the server and need edit permission. Playlists are private to you |
| 3 | Ratings and notes | Keep them on the device, with export | ABS has no field for them, so they cannot sync without misusing another field |

Decided: Apple platforms and CarPlay are skipped.

## 2. Tech stack

### Options compared

| | Flutter | React Native + Tauri/Electron | Separate native apps |
|---|---|---|---|
| Shared UI | Both platforms | Two UI codebases (mobile, desktop) | None |
| Shared sync and database logic | All of it | Most, with different storage and audio layers | None, or a Kotlin core |
| Android Auto | Through `audio_service`, a `MediaBrowserServiceCompat` | Native module | Native |
| Apple-inspired look | Drawn by us, the same on both | Built twice | Built twice |

Flutter wins because the hard part of this app is sync and playback, and that should exist once. Neither Windows nor Android offers Apple-style controls, so every option has to draw them. Phase 2 will specify materials, springs and scrolling precisely.

Flutter also supports iOS and macOS, so choosing it leaves that door open at no extra cost now.

### Packages

Versions are the latest on pub.dev today.

| Job | Package | Note |
|---|---|---|
| State | `flutter_riverpod` 3.5.0 | |
| Database | `drift` 2.36.0 on `sqlite3` 3.9.4 | Typed queries that update the UI as rows change |
| Network | `dio` 5.11.1, `socket_io_client` 3.1.6 | |
| Audio on Android | `just_audio` 0.10.6 | Uses the platform player |
| Audio on Windows | `media_kit` 1.2.6 | `just_audio` has no Windows player of its own |
| Lock screen, Android Auto | `audio_service` 0.18.19 | Does not cover Windows |
| Windows media keys | Own code in `windows/runner/media_controls.cpp` | Uses the Windows interface directly |
| Calls and navigation prompts | `audio_session` 0.2.4 | |
| Downloads | Own code in `lib/downloads/` | Android will also need a background service |
| Tokens | `flutter_secure_storage` 11.2.0 | Android Keystore and Windows secure storage |
| Routing | `go_router` 18.2.1 | |

Android Auto needs no extra package. `audio_service` is built on `MediaBrowserServiceCompat`, one of the two options you named, and it provides browsing, voice and steering-wheel control.

## 3. Structure

```
      Phone and desktop UI             Android Auto
               │                            │
               └─────┬──────────────────────┘
                     │  the same Dart services
      ┌──────────────┼───────────────┬─────────────────┐
  Library         Playback         Sync            Downloads
      └──────────────┴───────┬───────┴─────────────────┘
                             │
                    SQLite, one file per account
                             │
              ABS API client (REST + Socket.IO)
```

Four rules keep this manageable:

1. **The database is the source of truth.** Screens read only from SQLite. Network code writes to SQLite and never directly to a screen. Offline mode is then the normal path with the network missing.
2. **Services do not need the UI.** The car can start the app with no phone screen open, so playback, library and sync must run without one.
3. **One audio interface, two engines.** The rest of the app sees play, seek, speed and a whole-book timeline. Multi-file books are joined behind that interface.
4. **Riverpod holds only temporary state,** such as filters and selection. Anything worth keeping goes in SQLite.

```
lib/
  core/       database, API client, auth, clock
  sync/       library crawl, progress, outbox, socket
  playback/   audio interface, engines, sessions, sleep timer
  downloads/
  features/   connect, library, book, player, profile, settings
  design/     tokens and components (Phase 2)
```

## 4. ABS API map

### Connection and sign-in

| Need | Endpoint | Detail |
|---|---|---|
| Check the server | `GET /status` | Returns app name, version and login methods |
| Sign in | `POST /login` with `x-return-tokens: true` | Without this header the refresh token is only set as a cookie |
| Refresh | `POST /auth/refresh` with `x-refresh-token` | Returns a **new** refresh token each time |
| Sign out | `POST /logout` | |
| API key | `Authorization: Bearer` | Created by a server admin |

- Access tokens last 1 hour and refresh tokens 30 days by default. A replaced refresh token still works for 10 minutes.
- Only one refresh may run at a time, and the new token is saved before it is used.
- After 30 days offline you must sign in again. Queued listening is kept until then.
- v3.0.0 removed the old permanent user tokens. We support password login and API keys only.
- **Minimum server version: 2.26.0**, where the current login system began. The session, progress and streaming routes we rely on exist there too.
- The address you enter is kept as typed, including any sub-path. The server accepts requests with or without its default `/audiobookshelf` prefix.
- Plain HTTP is allowed for local servers, with a visible warning.

### Library

| Need | Endpoint |
|---|---|
| Libraries | `GET /api/libraries` |
| All books, light version | `GET /api/libraries/:id/items?minified=1&limit=&page=` |
| Tracks, chapters, author and series IDs | `POST /api/items/batch/get` |
| Collections, playlists | `GET /api/libraries/:id/collections`, `/playlists` |
| Covers | `GET /api/items/:id/cover?width=&ts=` (no sign-in needed) |

ABS has **no "changes since" endpoint**. Library sync therefore works like this:

1. Page through the light list and store it. The library is browsable at this point.
2. Fetch full details in batches for books whose `updatedAt` changed.
3. Mark books missing from the list as removed, but only after a complete crawl with a matching total.
4. Between crawls, apply live socket events. Crawl again on reconnect, on manual refresh, and on opening the app if the last crawl is old.

If one book in a detail batch is no longer accessible, the server rejects the whole batch. We split and retry in that case. Search, filter and sort run locally using SQLite full-text search.

### Playback and progress

| Need | Endpoint |
|---|---|
| Start a stream | `POST /api/items/:id/play` |
| Direct audio | `GET /public/session/:sessionId/track/:index` |
| Converted audio (HLS) | `GET /hls/:sessionId/…` |
| Report listening | `POST /api/session/local`, or `/api/session/local-all` for many |
| All progress and bookmarks | `GET /api/me` |
| Mark finished or unfinished | `PATCH /api/me/progress/:itemId` |
| Bookmarks | `POST`, `PATCH`, `DELETE /api/me/item/:id/bookmark` |
| Statistics | `GET /api/me/listening-stats` |
| Planned shelf | `POST /api/playlists`, `/:id/batch/add`, `/:id/batch/remove`, `PATCH /api/playlists/:id` |

**Streaming uses the session address, not the normal file address.** The file address needs an access token, which expires after an hour, so a later seek could fail mid-book. The session address needs no token. It does work for anyone who has it, so it is never logged. If the server restarts, the address stops working; the app opens a new session and resumes at the same position.

Direct play is the default. HLS is used only when the device cannot play a file's format.

### Socket.IO

After connecting, send `auth` with the access token and wait for `init`. Do this again on every reconnect.

| Event | Action |
|---|---|
| `user_item_progress_updated` | Merge one book's progress; ignore our own session IDs |
| `user_updated` | Merge all progress and bookmarks |
| `item_added`, `item_updated`, `items_added`, `items_updated`, `item_removed` | Update the library |
| `collection_*`, `playlist_*` | Update shelves |
| `library_added`, `library_updated`, `library_removed` | Update the library list |
| `stream_reset` | Reload an HLS stream |

Events can be missed while disconnected, and collection changes are sent only to the user who made them. The socket is therefore a speed-up, and a normal fetch remains the guarantee.

## 5. Progress sync

### One reporting path, online and offline

ABS offers two ways to report listening:

- `/session/:id/sync` **adds** seconds to a total. If the reply is lost and we retry, the time is counted twice.
- `/session/local` **sets** the total for a session ID chosen by the app. Repeating it is harmless.

We use the second one everywhere, including while streaming. Streaming, downloaded and offline listening then share one tested path, and retries cannot inflate your statistics. `/play` is used only to get audio. The trade-off is that the server's "open sessions" admin view will not show a live position for this app.

While playing:

- Save locally every 5 seconds, and on pause, seek, chapter change and backgrounding.
- Send every 15 seconds on Wi-Fi and every 60 seconds on mobile data, and immediately on pause or stop.
- Start a new session after a long pause, on changing books, and at midnight. ABS files a whole session under one date, so splitting at midnight keeps streaks right.

### Conflicts

The server keeps whichever update has the later timestamp. If ours is older, it still records the listening time but does not move the position. That is safe but blunt, so the app adds a check. Before sending queued work it fetches current progress and compares both sides with the last state they agreed on:

| This device | Server | Result |
|---|---|---|
| Unchanged | Changed | Take the server's position |
| Changed | Unchanged | Send ours |
| Both changed, within 60 seconds of each other | | Newest wins, silently |
| Both changed, further apart | | Newest wins; the other position is kept and offered as "Return to 3:12:05" |
| Changed | Finished elsewhere | Newest wins; if that un-finishes the book, offer to restore it with its original date |

Other rules:

- **Never ask while driving.** Android Auto uses the newest position. The offer appears later on the phone.
- **Wrong device clocks.** The server trusts our timestamps, so a fast clock would win unfairly. We measure the difference from the server's `Date` header, correct for it, and never send a future time.
- **Live updates.** If the book is idle here, the position moves quietly. If it is playing here, playback continues and a small notice appears.
- **Failures.** Retry with increasing delays. A 404 (book deleted) or 403 (access removed) is parked and shown in Settings, never dropped silently.

### Bookmarks

ABS identifies a bookmark by book and time, with no ID and no deletion record. We store whole seconds. A bookmark that was on the server and is now missing was deleted elsewhere. One never uploaded is new. Moving a bookmark is a delete plus a create.

### Planned to Listen

- Each library gets a private playlist named "Planned to Listen", found by name.
- ABS **deletes a playlist when its last book is removed**, so the app recreates it when needed.
- Reordering fails unless the list length matches the server's. We fetch, add, remove, then reorder.
- A playlist cannot span libraries, so drag-to-reorder works within one library.

### Profile statistics

ABS supplies total time and time per day. It has no streak figure, so we calculate streaks from the daily totals. Completed books come from finished progress, with their dates. Days follow the server's time zone.

## 6. Downloads

- Each audio file downloads separately, with the cover and a snapshot of chapters and metadata. A finished book plays with no database lookup to the server.
- File sizes are checked before a book is marked complete. Downloads from the server require the user's download permission; without it the button is hidden with an explanation.
- Each request uses a fresh access token. A download paused for over an hour is given a new one on resume.
- Settings show space used per book, clear the cover cache separately, and can auto-delete finished books. "Keep" exempts a book, and nothing is deleted before its progress has synced.
- A book deleted from the server stays playable if it was downloaded.

## 7. Android Auto

- `audio_service` runs as the media browser service and serves two lists: Currently Listening and Downloaded.
- "Play *title*" uses local search, so it works offline.
- Android Auto draws the Now Playing screen; we supply skip, speed and chapter controls.
- Lists come from SQLite, so the car screen fills without waiting for the network.

## 8. Local database

The full schema is in [schema.drift](../lib/core/db/schema.drift). I ran it in SQLite 3.49.1 and checked accented and prefix search, queue behaviour, constraints and that user data survives library deletion. All checks passed.

| Group | Tables | Rule |
|---|---|---|
| Library cache | `library`, `item`, `track`, `chapter`, `author`, `series`, `item_author`, `item_series`, `item_facet`, `item_fts`, `shelf`, `shelf_item` | Can be rebuilt from the server |
| Your data | `progress`, `planned`, `bookmark`, `item_note` | Never deleted because a library changed |
| Sync queue | `listening_session`, `outbox`, `sync_conflict` | Emptied only when the server accepts |
| Downloads | `download`, `download_file` | Self-contained |
| Other | `listening_day`, `kv` | |

Three choices matter most:

- `progress` stores the current state **and** the last state agreed with the server. That is what makes the conflict table above possible.
- `listening_session` stores totals, not increments, to match the repeatable endpoint.
- Each account has its own database file, so accounts cannot mix. Tokens are never stored in it.

## 9. Risks to test early

| Risk | Test |
|---|---|
| Speech quality from 0.5x to 3.0x differs by engine | Listen on each platform before building the player UI |
| M4B, MP3, FLAC and OPUS must all direct play | Play sample files on both platforms; use HLS where one fails |
| HLS segments return 404 until the server has converted them | Seek test against a real server |
| Android Auto starting with the phone app closed | Prototype before the rest of the car work |
| A server update changes the API | Automated checks against ABS 2.26.0 and 3.0.1 in Docker |

## 10. Build order for Phase 3

1. Sign-in, API client, database, library sync
2. Audio engine and progress sync, with the conflict cases as automated tests
3. Downloads
4. Library, player and profile screens
5. Android Auto

Both platforms can be built on this PC once Flutter and the Android tools are installed.

## 11. Assumptions and exclusions

- No iOS, macOS or CarPlay. Adding them later would mean Apple-specific audio, background and signing work plus a Swift CarPlay module. The sync engine, database and most of the UI would carry over.
- Audiobooks only. Podcast libraries and e-books are hidden in version 1.
- Single sign-on (OpenID) is left out because you listed password and token login. It can be added to the sign-in module later.
- Proxies that require extra custom headers are not supported in version 1.
- Play Store and Microsoft Store release work is not included.
