import 'dart:io';

import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'http.dart';

typedef Json = Map<String, dynamic>;

/// Credentials for one account. API keys have no refresh token.
class Tokens {
  const Tokens({required this.access, this.refresh});

  final String access;
  final String? refresh;

  Json toJson() => {'access': access, 'refresh': refresh};
  static Tokens fromJson(Json j) =>
      Tokens(access: j['access'] as String, refresh: j['refresh'] as String?);
}

class SignInResult {
  const SignInResult(this.user, this.tokens);

  /// The server's user object, including progress and bookmarks.
  final Json user;
  final Tokens tokens;
}

Future<SignInResult> signInWithPassword(
  Uri baseUrl,
  String username,
  String password, {
  Dio? dio,
}) async {
  try {
    final r = await (dio ?? createDio()).postUri<Object?>(
      resolve(baseUrl, '/login'),
      data: {'username': username, 'password': password},
      // Without this the refresh token is only set as a cookie.
      options: Options(headers: {'x-return-tokens': 'true'}),
    );
    final user = _map(_map(r.data)['user']);
    final access = user['accessToken'], refresh = user['refreshToken'];
    if (access is! String || refresh is! String) {
      throw const ApiException(ApiError.unexpected, 'no tokens in login');
    }
    return SignInResult(user, Tokens(access: access, refresh: refresh));
  } on DioException catch (e) {
    throw toApiException(e);
  }
}

Future<SignInResult> signInWithApiKey(
  Uri baseUrl,
  String key, {
  Dio? dio,
}) async {
  final tokens = Tokens(access: key.trim());
  final client = AbsClient(
    baseUrl: baseUrl,
    tokens: tokens,
    saveTokens: (_) async {},
    dio: dio,
  );
  return SignInResult(await client.me(), tokens);
}

Json _map(Object? value) => value is Json
    ? value
    : throw const ApiException(ApiError.unexpected, 'expected an object');

List<Json> _list(Object? value) => value is List
    ? value.whereType<Json>().toList()
    : throw const ApiException(ApiError.unexpected, 'expected a list');

class ItemPage {
  const ItemPage(this.items, this.total);
  final List<Json> items;
  final int total;
}

/// The server's time. It decides whose progress is newer, so a device with a
/// wrong clock would otherwise win or lose unfairly.
class ServerClock {
  ServerClock([this.offset = 0]);

  /// Milliseconds the server is ahead of this device.
  int offset;
  void Function(int)? onChanged;

  int now() => DateTime.now().millisecondsSinceEpoch + offset;

  void learn(String? date, DateTime sent, DateTime received) {
    final DateTime server;
    try {
      server = HttpDate.parse(date ?? '');
    } on Exception catch (_) {
      return;
    }
    // Slow answers say too little about when the server wrote the date.
    if (received.difference(sent) > const Duration(seconds: 4)) return;
    final here =
        sent.millisecondsSinceEpoch +
        received.difference(sent).inMilliseconds ~/ 2;
    // The header has whole seconds only.
    final found = server.millisecondsSinceEpoch + 500 - here;
    final next = found.abs() < 3000 ? 0 : found;
    if ((next - offset).abs() < 3000) return;
    offset = next;
    onChanged?.call(next);
  }
}

/// Files of a book being streamed. The addresses work for anyone who has them,
/// so they must never be logged.
class StreamTrack {
  const StreamTrack(this.uri, this.start, this.duration, {this.hls = false});
  final Uri uri;
  final double start, duration;
  final bool hls;
}

class CompanionFile {
  const CompanionFile({
    required this.ino,
    required this.filename,
    required this.sizeBytes,
    required this.fileType,
  });

  final String ino;
  final String filename;
  final int sizeBytes;
  final String fileType;
}

/// Talks to one server as one user, renewing the access token when it expires.
class AbsClient {
  AbsClient({
    required this.baseUrl,
    required this._tokens,
    required this.saveTokens,
    this.onSignInExpired,
    ServerClock? clock,
    Dio? dio,
  }) : clock = clock ?? ServerClock(),
       _dio = dio ?? createDio();

  final Uri baseUrl;
  final ServerClock clock;

  /// Must finish storing the tokens before completing: the server has already
  /// replaced the old refresh token by then.
  final Future<void> Function(Tokens) saveTokens;
  final void Function()? onSignInExpired;
  final Dio _dio;
  Tokens _tokens;
  Future<void>? _refreshing;
  DateTime? _rateLimitUntil;

  /// When set and in the future, requests pause cleanly to avoid hammering the server.
  DateTime? get rateLimitedUntil => _rateLimitUntil;

  String get accessToken => _tokens.access;

  Future<List<Json>> libraries() async =>
      _list(_map(await _send('GET', '/api/libraries'))['libraries']);

  Future<Json> me() async => _map(await _send('GET', '/api/me'));

  Future<ItemPage> libraryItems(
    String libraryId, {
    required int page,
    required int limit,
    bool newestFirst = false,
  }) async {
    final data = _map(
      await _send(
        'GET',
        '/api/libraries/${Uri.encodeComponent(libraryId)}/items',
        query: {
          'minified': '1',
          'sort': 'addedAt',
          if (newestFirst) 'desc': '1',
          'limit': '$limit',
          'page': '$page',
        },
      ),
    );
    return ItemPage(_list(data['results']), (data['total'] as num).toInt());
  }

  /// Full details. The server refuses the whole batch if any one item is
  /// off limits, so callers need to split on [ApiError.forbidden].
  Future<List<Json>> itemDetails(List<String> ids) async => _list(
    _map(
      await _send(
        'POST',
        '/api/items/batch/get',
        data: {'libraryItemIds': ids},
      ),
    )['libraryItems'],
  );

  /// Fetches full item JSON for reading accompanying PDFs / ebook supplements.
  Future<Json> itemRaw(String itemId) async =>
      _map(await _send('GET', '/api/items/${_id(itemId)}'));

  /// Lists accompanying PDFs, ebooks, and supplementary files on an item.
  Future<List<CompanionFile>> companionFiles(String itemId) async {
    final data = await itemRaw(itemId);
    final files = _list(data['libraryFiles'] ?? const []);
    final out = <CompanionFile>[];
    for (final f in files) {
      final type = '${f['fileType'] ?? ''}'.toLowerCase();
      final meta = f['metadata'] is Json ? f['metadata'] as Json : const {};
      final ext = '${meta['ext'] ?? ''}'.toLowerCase();
      final name = '${meta['filename'] ?? ''}'.trim();
      final lowerName = name.toLowerCase();
      final ino = '${f['ino'] ?? ''}'.trim();
      final sizeBytes = (meta['size'] as num?)?.toInt() ?? 0;
      const ebookExts = ['.pdf', '.epub', '.mobi', '.azw3'];
      const sidecars = {'desc.txt', 'reader.txt', 'metadata.json', 'metadata.abs'};
      final isCompanion =
          sizeBytes > 0 &&
          !sidecars.contains(lowerName) &&
          ebookExts.contains(ext);
      if (isCompanion && ino.isNotEmpty && name.isNotEmpty) {
        out.add(
          CompanionFile(
            ino: ino,
            filename: name,
            sizeBytes: sizeBytes,
            fileType: type.isEmpty ? ext.replaceFirst('.', '') : type,
          ),
        );
      }
    }
    return out;
  }

  Future<List<Json>> collections(String libraryId) =>
      _results('/api/libraries/${Uri.encodeComponent(libraryId)}/collections');

  Future<List<Json>> playlists(String libraryId) =>
      _results('/api/libraries/${Uri.encodeComponent(libraryId)}/playlists');

  Future<List<Json>> _results(String path) async =>
      _list(_map(await _send('GET', path))['results']);

  static List<Json> _entries(List<String> ids) => [
    for (final id in ids) {'libraryItemId': id},
  ];

  /// Makes a playlist and returns its id.
  Future<String> createPlaylist(
    String libraryId,
    String name,
    List<String> itemIds, {
    String? description,
  }) async =>
      _map(
            await _send(
              'POST',
              '/api/playlists',
              data: {
                'libraryId': libraryId,
                'name': name,
                'description': ?description,
                'items': _entries(itemIds),
              },
            ),
          )['id']
          as String;

  /// Puts books at the end. The server refuses all if it lacks one of them.
  Future<void> addToPlaylist(String id, List<String> itemIds) => _send(
    'POST',
    '/api/playlists/${_id(id)}/batch/add',
    data: {'items': _entries(itemIds)},
  );

  /// The server deletes a playlist once it is empty.
  Future<void> removeFromPlaylist(String id, List<String> itemIds) => _send(
    'POST',
    '/api/playlists/${_id(id)}/batch/remove',
    data: {'items': _entries(itemIds)},
  );

  /// [itemIds] must be exactly the books that are in it.
  Future<void> orderPlaylist(String id, List<String> itemIds) => _send(
    'PATCH',
    '/api/playlists/${_id(id)}',
    data: {'items': _entries(itemIds)},
  );

  /// The server ignores an empty [description].
  Future<void> describePlaylist(String id, String description) => _send(
    'PATCH',
    '/api/playlists/${_id(id)}',
    data: {'description': description},
  );

  /// Deletes a user playlist on the server.
  Future<void> deletePlaylist(String id) =>
      _send('DELETE', '/api/playlists/${_id(id)}');

  /// Creates a collection on the server and returns its id.
  Future<String> createCollection(
    String libraryId,
    String name,
    List<String> itemIds, {
    String? description,
  }) async =>
      _map(
            await _send(
              'POST',
              '/api/collections',
              data: {
                'libraryId': libraryId,
                'name': name,
                if (description != null && description.isNotEmpty)
                  'description': description,
                'books': itemIds,
              },
            ),
          )['id']
          as String;

  Future<void> addToCollection(String id, List<String> itemIds) => _send(
    'POST',
    '/api/collections/${_id(id)}/batch/add',
    data: {'books': itemIds},
  );

  Future<void> removeFromCollection(String id, List<String> itemIds) => _send(
    'POST',
    '/api/collections/${_id(id)}/batch/remove',
    data: {'books': itemIds},
  );

  Future<void> deleteCollection(String id) =>
      _send('DELETE', '/api/collections/${_id(id)}');

  /// Time listened in total and per day.
  Future<Json> listeningStats() async =>
      _map(await _send('GET', '/api/me/listening-stats'));

  /// The server's progress for one book, or null if there is none.
  Future<Json?> progress(String itemId) async {
    try {
      return _map(await _send('GET', '/api/me/progress/${_id(itemId)}'));
    } on ApiException catch (e) {
      if (e.error == ApiError.notFound) return null;
      rethrow;
    }
  }

  Future<void> setProgress(String itemId, Json change) =>
      _send('PATCH', '/api/me/progress/${_id(itemId)}', data: change);

  /// Reports listening. Each session holds totals, so sending one again is
  /// harmless. Returns a result per session.
  Future<List<Json>> sendSessions(List<Json> sessions, Json deviceInfo) async =>
      _list(
        _map(
          await _send(
            'POST',
            '/api/session/local-all',
            data: {'sessions': sessions, 'deviceInfo': deviceInfo},
          ),
        )['results'],
      );

  /// Opens a book for streaming. When [allowTranscode] is true, asks the server
  /// for an HLS transcoded stream if the client cannot direct-play the files.
  Future<List<StreamTrack>> stream(
    String itemId,
    Json deviceInfo, {
    required String player,
    bool allowTranscode = false,
  }) async {
    final r = _map(
      await _send(
        'POST',
        '/api/items/${_id(itemId)}/play',
        data: {
          'deviceInfo': deviceInfo,
          'mediaPlayer': player,
          'forceDirectPlay': !allowTranscode,
          if (allowTranscode) 'forceTranscode': true,
          if (allowTranscode)
            'supportedMimeTypes': const [
              'audio/flac',
              'audio/mpeg',
              'audio/mp4',
              'audio/aac',
              'audio/ogg',
              'audio/webm',
            ],
        },
      ),
    );
    final session = Uri.encodeComponent('${r['id']}');
    final tracks = _list(r['audioTracks']);
    if (tracks.isEmpty && allowTranscode && r['playMethod'] == 1) {
      final duration = (r['duration'] as num?)?.toDouble() ?? 0;
      return [
        StreamTrack(
          resolve(baseUrl, '/public/session/$session/playlist.m3u8'),
          0,
          duration,
          hls: true,
        ),
      ];
    }
    return [
      for (final t in tracks)
        StreamTrack(
          resolve(
            baseUrl,
            t['contentUrl'] is String && (t['contentUrl'] as String).isNotEmpty
                ? t['contentUrl'] as String
                : '/public/session/$session/track/${t['index']}',
          ),
          (t['startOffset'] as num).toDouble(),
          (t['duration'] as num).toDouble(),
          hls:
              '${t['mimeType'] ?? ''}'.contains('mpegurl') ||
              '${t['contentUrl'] ?? ''}'.contains('.m3u8'),
        ),
    ];
  }

  /// Adds a bookmark, or renames the one at that time.
  Future<void> putBookmark(String itemId, int time, String title) => _send(
    'POST',
    '/api/me/item/${_id(itemId)}/bookmark',
    data: {'time': time, 'title': title},
  );

  Future<void> deleteBookmark(String itemId, int time) async {
    try {
      await _send('DELETE', '/api/me/item/${_id(itemId)}/bookmark/$time');
    } on ApiException catch (e) {
      if (e.error != ApiError.notFound) rethrow; // Already gone.
    }
  }

  /// Opens an audio file for saving, from byte [from] on. The server may
  /// answer with the whole file all the same (status 200 instead of 206).
  Future<ResponseBody> file(
    String itemId,
    String ino, {
    int from = 0,
    CancelToken? cancel,
  }) => _withToken((token) async {
    try {
      final r = await _dio.getUri<ResponseBody>(
        resolve(baseUrl, '/api/items/${_id(itemId)}/file/${_id(ino)}/download'),
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            'Authorization': 'Bearer $token',
            'Accept-Encoding': 'identity',
            if (from > 0) 'Range': 'bytes=$from-',
          },
        ),
      );
      return r.data!;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  });

  /// Downloads a companion file (PDF/ebook/text) directly to [dest].
  Future<void> downloadFileTo(String itemId, String ino, File dest) async {
    final body = await file(itemId, ino);
    await dest.parent.create(recursive: true);
    final sink = dest.openWrite();
    try {
      await body.stream.forEach(sink.add);
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  static String _id(String id) => Uri.encodeComponent(id);

  /// Best effort: signing out must work without a connection.
  Future<void> signOut() async {
    final refresh = _tokens.refresh;
    if (refresh == null) return;
    try {
      await _dio.postUri<Object?>(
        resolve(baseUrl, '/logout'),
        options: Options(headers: {'x-refresh-token': refresh}),
      );
    } on DioException catch (_) {}
  }

  /// Renews the access token. Simultaneous callers share one request, because
  /// each renewal replaces the refresh token.
  Future<void> refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<void> _doRefresh() async {
    final refresh = _tokens.refresh;
    if (refresh == null) {
      onSignInExpired?.call();
      throw const ApiException(ApiError.unauthorized);
    }
    try {
      final r = await _dio.postUri<Object?>(
        resolve(baseUrl, '/auth/refresh'),
        options: Options(headers: {'x-refresh-token': refresh}),
      );
      final user = _map(_map(r.data)['user']);
      final next = Tokens(
        access: user['accessToken'] as String,
        refresh: user['refreshToken'] as String? ?? refresh,
      );
      await saveTokens(next);
      _tokens = next;
    } on DioException catch (e) {
      final error = toApiException(e);
      // Only a clear "no" ends the session. Being offline must not.
      if (error.error == ApiError.unauthorized) onSignInExpired?.call();
      throw error;
    }
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? data,
  }) => _withToken((token) async {
    final until = _rateLimitUntil;
    if (until != null && DateTime.now().isBefore(until)) {
      throw const ApiException(ApiError.rateLimited, 'cooldown');
    }
    final sent = DateTime.now();
    try {
      final r = await _dio.requestUri<Object?>(
        resolve(baseUrl, path, query),
        data: data,
        options: Options(
          method: method,
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      _rateLimitUntil = null;
      clock.learn(r.headers.value('date'), sent, DateTime.now());
      return r.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        final retryAfter = int.tryParse(
          e.response?.headers.value('retry-after') ?? '',
        );
        final wait = (retryAfter ?? 30).clamp(5, 300);
        _rateLimitUntil = DateTime.now().add(Duration(seconds: wait));
      }
      throw toApiException(e);
    }
  });

  /// Runs a request, once more with a new access token if the server says no.
  Future<T> _withToken<T>(Future<T> Function(String token) attempt) async {
    final used = _tokens.access;
    try {
      return await attempt(used);
    } on ApiException catch (e) {
      if (e.error != ApiError.unauthorized) rethrow;
    }
    // Another request may have renewed the token in the meantime.
    if (used == _tokens.access) await refresh();
    return attempt(_tokens.access);
  }

  void close() => _dio.close(force: true);
}
