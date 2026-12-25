import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

typedef Json = Map<String, dynamic>;

/// A small stand-in for an Audiobookshelf 3.0.1 server. Answers have the shape
/// of the real server's source code; behaviour is limited to what the app uses.
class FakeAbs {
  FakeAbs._(this._server, this.basePath);

  static const username = 'test', password = 'test-password';
  static const apiKey = 'test-api-key';

  final HttpServer _server;
  final String basePath;
  final libraries = <Json>[
    {
      'id': 'lib1',
      'name': 'Audiobooks',
      'mediaType': 'book',
      'displayOrder': 1,
      'icon': 'audiobookshelf',
    },
    {'id': 'pod', 'name': 'Podcasts', 'mediaType': 'podcast'},
  ];
  final items = <String, Json>{};
  final collections = <Json>[];
  final playlists = <Json>[];
  final mediaProgress = <Json>[];
  final bookmarks = <Json>[];
  final forbidden = <String>{};

  /// Audio files of a book, with their length. Without any, streaming is a 404.
  final audio = <String, List<(File, double)>>{};

  /// Open streams, and reported listening by session id.
  final _streams = <String, String>{};
  final sessions = <String, Json>{};

  /// Earlier listening, in seconds per day.
  final days = <String, num>{};

  /// Runs before a playlist is changed.
  void Function()? onPlaylist;

  static const _planned = 'Planned to Listen';
  List<String> get planned => [
    for (final p in playlists.where((p) => p['name'] == _planned))
      ..._bookIds(p['items']),
  ];

  /// As if another device had changed the shelf.
  void setPlanned(List<String> ids) {
    playlists.removeWhere((p) => p['name'] == _planned);
    playlists.add({
      'id': 'planned-${requests.length}',
      'name': _planned,
      'libraryId': 'lib1',
      'items': _playlistItems(ids),
    });
  }

  static List<String> _bookIds(Object? items) => [
    for (final i in (items as List? ?? const []).cast<Json>())
      i['libraryItemId'] as String,
  ];
  static List<Json> _playlistItems(List<String> ids) => [
    for (final id in ids) {'libraryItemId': id},
  ];

  /// As in the server's PlaylistController.
  (int, Object?) _playlist(
    String method,
    String? id,
    String? action,
    Json body,
  ) {
    onPlaylist?.call();
    final ids = _bookIds(body['items']);
    if (action != 'batch/remove' && !ids.every(items.containsKey)) {
      return (400, null);
    }
    if (id == null) {
      if ('${body['name'] ?? ''}'.isEmpty) return (400, null);
      playlists.add({
        'id': 'playlist-${requests.length}',
        'name': body['name'],
        'libraryId': body['libraryId'],
        'description': body['description'],
        'items': _playlistItems(ids),
      });
      emit('playlist_added', playlists.last);
      return (200, playlists.last);
    }
    final playlist = playlists.where((p) => p['id'] == id).firstOrNull;
    if (playlist == null) return (404, null);
    if (method == 'DELETE') {
      playlists.remove(playlist);
      emit('playlist_removed', playlist);
      return (200, null);
    }
    final old = _bookIds(playlist['items']);
    if (action != null && ids.isEmpty) return (400, null);
    if (action == null && ids.isEmpty) {
      if (body['description'] case final String text when text.isNotEmpty) {
        playlist['description'] = text;
        emit('playlist_updated', playlist);
      }
      return (200, playlist);
    }
    if (action == null && ids.length != old.length) return (400, null);
    final next = switch (action) {
      'batch/add' => {...old, ...ids}.toList(),
      'batch/remove' => [...old]..removeWhere(ids.contains),
      _ => [...old]..sort((a, b) => ids.indexOf(a).compareTo(ids.indexOf(b))),
    };
    playlist['items'] = _playlistItems(next);
    if (next.isEmpty) playlists.remove(playlist);
    emit(next.isEmpty ? 'playlist_removed' : 'playlist_updated', playlist);
    return (200, playlist);
  }

  (int, Object?) _collection(
    String method,
    String? id,
    String? action,
    Json body,
  ) {
    final ids = [
      for (final b in (body['books'] as List? ?? const []))
        if (b is String) b,
    ];
    if (id == null && method == 'POST') {
      if ('${body['name'] ?? ''}'.isEmpty) return (400, null);
      final c = <String, dynamic>{
        'id': 'collection-${requests.length}',
        'name': body['name'],
        'libraryId': body['libraryId'],
        'description': body['description'],
        'books': [for (final bid in ids) {'id': bid}],
      };
      collections.add(c);
      emit('collection_added', c);
      return (200, c);
    }
    final col = collections.where((c) => c['id'] == id).firstOrNull;
    if (col == null) return (404, null);
    if (method == 'DELETE') {
      collections.remove(col);
      emit('collection_removed', col);
      return (200, null);
    }
    final old = [
      for (final b in (col['books'] as List? ?? const []))
        if (b is Json && b['id'] is String) b['id'] as String,
    ];
    final next = switch (action) {
      'batch/add' => {...old, ...ids}.toList(),
      'batch/remove' => [...old]..removeWhere(ids.contains),
      _ => old,
    };
    col['books'] = [for (final bid in next) {'id': bid}];
    emit('collection_updated', col);
    return (200, col);
  }

  Json get _stats {
    final all = {...days};
    for (final s in sessions.values) {
      final d = DateTime.fromMillisecondsSinceEpoch(s['updatedAt'] as int);
      final key = '$d'.substring(0, 10);
      all[key] = (all[key] ?? 0) + (s['timeListening'] as num);
    }
    return {
      'totalTime': all.values.fold<num>(0, (a, b) => a + b),
      'days': all,
      'items': <String, Object>{},
    };
  }

  /// What the server lets this account do, and the first byte of every request
  /// for a file.
  bool mayDownload = true;
  final ranges = <int>[];

  /// Breaks the next file off after this many bytes.
  int? cutAfter;

  /// Added to the time in every answer.
  Duration skew = Duration.zero;

  /// Handles the next request but breaks the connection before answering.
  bool loseNextAnswer = false;

  /// Runs before reported listening is handled.
  void Function()? onSessions;
  int get now => DateTime.now().add(skew).millisecondsSinceEpoch;

  /// "METHOD /path" of every request, in order.
  final requests = <String>[];
  final batches = <List<String>>[];
  final _sockets = <WebSocket>[];

  String version = '3.0.1';
  bool offline = false;
  bool revoked = false;

  /// Longer library pages than this are refused.
  int? largestPage;

  /// Runs before each library page is answered.
  void Function(int page)? onPage;
  var _access = 0, _refresh = 0;
  String get access => 'access-$_access';
  String get refreshToken => 'refresh-$_refresh';

  Uri get url => Uri.parse('http://127.0.0.1:${_server.port}$basePath');

  static Future<FakeAbs> start({String basePath = '', int port = 0}) async {
    final fake = FakeAbs._(
      await HttpServer.bind(InternetAddress.loopbackIPv4, port),
      basePath,
    );
    fake._server.listen((r) => unawaited(fake._handle(r)));
    return fake;
  }

  bool _stopping = false;

  Future<void> stop() async {
    _stopping = true;
    for (final s in _sockets.toList()) {
      await s.close();
    }
    await _server.close(force: true);
  }

  /// Makes the current access token stop working.
  void expireAccess() => _access++;

  int count(String request) => requests.where((r) => r == request).length;

  void addBook(
    String id, {
    required String title,
    String author = 'Some Author',
    String narrator = 'Some Narrator',
    List<(String, String)> series = const [],
    List<String> genres = const [],
    double duration = 36000,
    int chapters = 3,
    int updatedAt = 1000,
    int? addedAt,
    String? description,
    int? year,
    bool cover = true,
    String library = 'lib1',
  }) {
    items[id] = {
      'id': id,
      'libraryId': library,
      'addedAt': addedAt ?? 1000 + items.length,
      'updatedAt': updatedAt,
      'isMissing': false,
      'isInvalid': false,
      'mediaType': 'book',
      'size': 1000000,
      'media': {
        'id': 'media-$id',
        'coverPath': cover ? '/covers/$id.jpg' : null,
        'tags': <String>[],
        'numTracks': 1,
        'numChapters': chapters,
        'duration': duration,
        'metadata': {
          'title': title,
          'subtitle': null,
          'authorName': author,
          'authorNameLF': author.split(' ').reversed.join(', '),
          'narratorName': narrator,
          'seriesName': [
            for (final (name, n) in series) n.isEmpty ? name : '$name #$n',
          ].join(', '),
          'genres': genres,
          'publishedYear': year?.toString(),
          'publisher': null,
          'description': description,
          'language': 'English',
          'explicit': false,
          'abridged': false,
        },
        // Only in the expanded form:
        '_series': [
          for (final (name, n) in series)
            {'id': 'series-$name', 'name': name, 'sequence': n},
        ],
      },
    };
  }

  Json light(String id) {
    final item = jsonDecode(jsonEncode(items[id])) as Json;
    (item['media'] as Json).remove('_series');
    return item;
  }

  Json full(String id) {
    final item = jsonDecode(jsonEncode(items[id])) as Json;
    final media = item['media'] as Json, meta = media['metadata'] as Json;
    final duration = (media['duration'] as num).toDouble();
    final chapters = media['numChapters'] as int;
    meta['authors'] = [
      for (final a in (meta['authorName'] as String).split(', '))
        {'id': 'author-$a', 'name': a},
    ];
    meta['narrators'] = (meta['narratorName'] as String).split(', ');
    meta['series'] = media.remove('_series');
    meta['descriptionPlain'] = meta['description'];
    media['tracks'] = [
      if (audio.containsKey(id))
        ...tracks(id)
      else
        {
          'index': 1,
          'ino': 'ino-$id',
          'startOffset': 0,
          'duration': duration,
          'title': '$id.m4b',
          'contentUrl': '/api/items/$id/file/ino-$id',
          'mimeType': 'audio/mp4',
          'codec': 'aac',
          'metadata': {'filename': '$id.m4b', 'size': 1000000},
        },
    ];
    media['chapters'] = [
      for (var i = 0; i < chapters; i++)
        {
          'id': i,
          'start': duration * i / chapters,
          'end': duration * (i + 1) / chapters,
          'title': 'Chapter ${i + 1}',
        },
    ];
    return item;
  }

  List<Json> tracks(String id) {
    var start = 0.0;
    return [
      for (final (i, (file, duration)) in (audio[id] ?? const []).indexed)
        {
          'index': i + 1,
          'ino': 'ino-$id-$i',
          'startOffset': (start += duration) - duration,
          'duration': duration,
          'title': file.uri.pathSegments.last,
          'contentUrl': '/api/items/$id/file/ino-$id-$i',
          'mimeType': 'audio/mpeg',
          'metadata': {
            'filename': file.uri.pathSegments.last,
            'size': file.existsSync() ? file.lengthSync() : 1,
          },
        },
    ];
  }

  Json? progressOf(String item) =>
      mediaProgress.where((p) => p['libraryItemId'] == item).firstOrNull;

  double _duration(String id) =>
      ((items[id]!['media'] as Json)['duration'] as num).toDouble();

  Json _ensureProgress(String id) {
    final old = progressOf(id);
    if (old != null) return old;
    final created = progress(id, lastUpdate: 0)
      ..['duration'] = _duration(id)
      ..['startedAt'] = now;
    mediaProgress.add(created);
    return created;
  }

  /// As in the server's MediaProgress model.
  void _applyProgress(Json p, Json change) {
    if (change['isFinished'] == false && p['isFinished'] == true) {
      p['currentTime'] = 0.0;
      p['progress'] = 0.0;
    }
    if (change.containsKey('currentTime') &&
        change['currentTime'] != p['currentTime'] &&
        p['isFinished'] == true) {
      p['isFinished'] = false;
      p['finishedAt'] = null;
    }
    p.addAll({...change}..remove('lastUpdate'));
    final left = (p['duration'] as num) - (p['currentTime'] as num);
    if (change.containsKey('currentTime') && left < 10) p['isFinished'] = true;
    if (p['isFinished'] == true) {
      p['finishedAt'] ??= now;
    } else {
      p['finishedAt'] = null;
    }
    p['lastUpdate'] = change['lastUpdate'] ?? now;
  }

  /// As in the server's PlaybackSessionManager.
  Json _localSession(Json s) {
    final id = s['id'] as String, item = s['libraryItemId'] as String;
    if (forbidden.contains(item)) {
      return {'id': id, 'success': false, 'error': 'x', 'statusCode': 403};
    }
    if (!items.containsKey(item)) {
      return {'id': id, 'success': false, 'error': 'Media item not found'};
    }
    sessions[id] = s;
    final p = _ensureProgress(item);
    final newer = (p['lastUpdate'] as int) <= (s['updatedAt'] as int);
    if (newer) {
      _applyProgress(p, {
        'currentTime': s['currentTime'],
        'duration': s['duration'],
        'lastUpdate': s['updatedAt'],
      });
      emit('user_item_progress_updated', {
        'id': p['id'],
        'sessionId': id,
        'data': p,
      });
    }
    return {'id': id, 'success': true, 'progressSynced': newer};
  }

  /// What a restart does: open streams end and their addresses stop working.
  Future<void> dropStreams() async {
    _streams.clear();
    for (final s in _serving.toList()) {
      s.destroy();
    }
  }

  final _serving = <Socket>{};

  Future<void> _file(HttpRequest r, File file) async {
    if (!file.existsSync()) {
      r.response.statusCode = 404;
      return r.response.close();
    }
    final size = file.lengthSync();
    final range = RegExp(r'bytes=(\d+)-(\d*)')
        .firstMatch(r.headers.value('range') ?? '');
    final from = math.min(int.parse(range?[1] ?? '0'), size);
    ranges.add(from);
    final to = (range?[2] ?? '').isEmpty ? size : int.parse(range![2]!) + 1;
    r.response
      ..statusCode = range == null ? 200 : 206
      ..contentLength = to - from
      ..headers.set('accept-ranges', 'bytes')
      ..headers.set('content-type', 'audio/mpeg');
    if (range != null) {
      r.response.headers.set('content-range', 'bytes $from-${to - 1}/$size');
    }
    final socket = await r.response.detachSocket();
    _serving.add(socket);
    try {
      final cut = cutAfter;
      cutAfter = null;
      await socket.addStream(
        file.openRead(from, cut == null ? to : math.min(to, from + cut)),
      );
      await socket.flush();
      await socket.close();
    } on Object catch (_) {
      // The player often stops reading halfway.
    } finally {
      _serving.remove(socket);
      socket.destroy();
    }
  }

  Json progress(
    String item, {
    double time = 0,
    bool finished = false,
    int lastUpdate = 1000,
  }) => {
    'id': 'progress-$item',
    'userId': 'user1',
    'libraryItemId': item,
    'episodeId': null,
    'duration': 36000,
    'progress': time / 36000,
    'currentTime': time,
    'isFinished': finished,
    'hideFromContinueListening': false,
    'lastUpdate': lastUpdate,
    'startedAt': 500,
    'finishedAt': finished ? lastUpdate : null,
  };

  Json get user => {
    'id': 'user1',
    'username': username,
    'permissions': {'download': mayDownload},
    'mediaProgress': mediaProgress,
    'bookmarks': bookmarks,
  };

  void emit(String event, Object data) {
    for (final s in _sockets) {
      s.add('42${jsonEncode([event, data])}');
    }
  }

  Future<void> dropSockets() async {
    for (final s in _sockets.toList()) {
      await s.close();
    }
  }

  int get socketCount => _sockets.length;

  Future<void> _handle(HttpRequest r) async {
    final response = r.response;
    void send(int status, [Object? body]) {
      response.statusCode = status;
      if (body is Json) {
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode(body));
      } else if (body != null) {
        response.write(body);
      }
      unawaited(response.close());
    }

    response.headers.date = DateTime.now().add(skew);
    if (offline) {
      final socket = await response.detachSocket(writeHeaders: false);
      socket.destroy();
      return;
    }
    if (!r.uri.path.startsWith(basePath)) return send(404, 'Not found');
    final path = r.uri.path.substring(basePath.length);
    requests.add('${r.method} $path');
    if (path.startsWith('/socket.io')) return _socket(r);
    final String text;
    try {
      text = await utf8.decodeStream(r);
    } on HttpException {
      if (_stopping) return; // Cut off by [stop].
      rethrow;
    }
    final body = text.isEmpty ? <String, dynamic>{} : jsonDecode(text) as Json;

    switch ((r.method, path)) {
      case ('GET', '/status'):
        return send(200, {
          'app': 'audiobookshelf',
          'serverVersion': version,
          'isInit': true,
          'language': 'en-us',
          'authMethods': ['local'],
        });
      case ('POST', '/login'):
        if (body['username'] != username || body['password'] != password) {
          return send(401, 'Unauthorized');
        }
        _access++;
        _refresh++;
        return send(200, {'user': _userWithTokens(r)});
      case ('POST', '/auth/refresh'):
        if (revoked || r.headers.value('x-refresh-token') != refreshToken) {
          return send(401, {'error': 'Invalid refresh token'});
        }
        _access++;
        _refresh++;
        return send(200, {'user': _userWithTokens(r)});
      case ('POST', '/logout'):
        return send(200, {'redirect_url': null});
    }
    final stream = RegExp(r'^/public/session/([^/]+)/track/(\d+)$')
        .firstMatch(path);
    if (stream != null) {
      final item = _streams[stream[1]];
      if (item == null) return send(404);
      return _file(r, audio[item]![int.parse(stream[2]!) - 1].$1);
    }
    final cover = RegExp(r'^/api/items/([^/]+)/cover$').firstMatch(path);
    if (cover != null) {
      if (!items.containsKey(cover[1])) return send(404, 'Not found');
      response.headers.contentType = ContentType('image', 'bmp');
      response.add(_bitmap(cover[1]!));
      unawaited(response.close());
      return;
    }

    final auth = r.headers.value('authorization');
    if (auth != 'Bearer $access' && auth != 'Bearer $apiKey') {
      return send(401, 'Unauthorized');
    }
    if (path == '/api/session/local-all') onSessions?.call();
    final saved = RegExp(r'^/api/items/([^/]+)/file/ino-(.+)-(\d+)/download$')
        .firstMatch(path);
    if (saved != null) {
      if (!mayDownload) return send(403);
      final file = audio[saved[1]]?.elementAtOrNull(int.parse(saved[3]!));
      return file == null ? send(404) : _file(r, file.$1);
    }
    if (loseNextAnswer) {
      loseNextAnswer = false;
      _change(r.method, path, body);
      (await response.detachSocket(writeHeaders: false)).destroy();
      return;
    }
    if (_change(r.method, path, body) case (final status, final answer)) {
      return send(status, answer);
    }
    if (path == '/api/me') return send(200, user);
    if (path == '/api/me/listening-stats') return send(200, _stats);
    if (path == '/api/libraries') return send(200, {'libraries': libraries});
    if (path == '/api/items/batch/get') {
      final ids = (body['libraryItemIds'] as List).cast<String>();
      batches.add(ids);
      if (ids.isEmpty || ids.any(forbidden.contains)) return send(403);
      return send(200, {
        'libraryItems': [
          for (final id in ids)
            if (items.containsKey(id)) full(id),
        ],
      });
    }
    final list = RegExp(
      r'^/api/libraries/([^/]+)/(items|collections|playlists)$',
    ).firstMatch(path);
    if (list != null) {
      if (list[2] == 'collections') {
        return send(200, {'results': collections, 'total': collections.length});
      }
      if (list[2] == 'playlists') {
        return send(200, {'results': playlists, 'total': playlists.length});
      }
      final page = int.parse(r.uri.queryParameters['page']!);
      final limit = int.parse(r.uri.queryParameters['limit']!);
      if (limit > (largestPage ?? limit)) return send(500);
      onPage?.call(page);
      final all = items.values.where((i) => i['libraryId'] == list[1]).toList()
        ..sort((a, b) => (a['addedAt'] as int).compareTo(b['addedAt'] as int));
      if (r.uri.queryParameters['desc'] == '1') {
        all.setAll(0, all.reversed.toList());
      }
      return send(200, {
        'results': [
          for (final i in all.skip(page * limit).take(limit))
            light(i['id'] as String),
        ],
        'total': all.length,
        'limit': limit,
        'page': page,
      });
    }
    send(404, 'Not found');
  }

  /// Playing, progress and bookmarks. Null if it is about something else.
  (int, Object?)? _change(String method, String path, Json body) {
    final play = RegExp(r'^/api/items/([^/]+)/play$').firstMatch(path);
    if (play != null) {
      final id = play[1]!;
      if (!items.containsKey(id)) return (404, null);
      final session = 'stream-${requests.length}';
      _streams[session] = id;
      return (200, {'id': session, 'audioTracks': tracks(id)});
    }
    final playlist = RegExp(
      r'^/api/playlists(?:/([^/]+)(?:/(batch/add|batch/remove))?)?$',
    ).firstMatch(path);
    if (playlist != null && method != 'GET') {
      return _playlist(method, playlist[1], playlist[2], body);
    }
    final collection = RegExp(
      r'^/api/collections(?:/([^/]+)(?:/(batch/add|batch/remove))?)?$',
    ).firstMatch(path);
    if (collection != null && method != 'GET') {
      return _collection(method, collection[1], collection[2], body);
    }
    if (path == '/api/session/local-all') {
      return (
        200,
        {
          'results': [
            for (final s in (body['sessions'] as List).cast<Json>())
              _localSession(s),
          ],
        },
      );
    }
    final one = RegExp(r'^/api/me/progress/([^/]+)$').firstMatch(path);
    if (one != null) {
      final id = one[1]!;
      if (method == 'GET') {
        final p = progressOf(id);
        return p == null ? (404, null) : (200, p);
      }
      if (!items.containsKey(id)) return (404, null);
      _applyProgress(_ensureProgress(id), body);
      emit('user_updated', user);
      return (200, null);
    }
    final mark = RegExp(r'^/api/me/item/([^/]+)/bookmark(?:/(\d+))?$')
        .firstMatch(path);
    if (mark != null) {
      final id = mark[1]!;
      if (!items.containsKey(id)) return (404, null);
      final time = mark[2] == null ? body['time'] : int.parse(mark[2]!);
      bool same(Json b) => b['libraryItemId'] == id && b['time'] == time;
      final existed = bookmarks.any(same);
      bookmarks.removeWhere(same);
      if (method == 'DELETE') return (existed ? 200 : 404, null);
      bookmarks.add({
        'libraryItemId': id,
        'time': time,
        'title': body['title'],
        'createdAt': now,
      });
      emit('user_updated', user);
      return (200, bookmarks.last);
    }
    return null;
  }

  Json _userWithTokens(HttpRequest r) => {
    ...user,
    'accessToken': access,
    // The real server only returns this when asked to by header.
    'refreshToken':
        r.headers.value('x-return-tokens') == 'true' ||
            r.headers.value('x-refresh-token') != null
        ? refreshToken
        : null,
  };

  /// Just enough of the Socket.IO protocol for one client library.
  Future<void> _socket(HttpRequest r) async {
    final ws = await WebSocketTransformer.upgrade(r);
    ws.add(
      '0${jsonEncode({'sid': 'x${_sockets.length}', 'upgrades': <String>[], 'pingInterval': 25000, 'pingTimeout': 20000, 'maxPayload': 1000000})}',
    );
    ws.listen(
      (message) {
        final text = '$message';
        if (text.startsWith('40')) {
          ws.add('40${jsonEncode({'sid': 'y'})}');
        } else if (text.startsWith('42')) {
          final [name, token] = jsonDecode(text.substring(2)) as List;
          if (name != 'auth') return;
          if (token == access || token == apiKey) {
            _sockets.add(ws);
            ws.add(
              '42${jsonEncode([
                'init',
                {'userId': 'user1'},
              ])}',
            );
          } else {
            ws.add(
              '42${jsonEncode([
                'auth_failed',
                {'message': 'Invalid token'},
              ])}',
            );
          }
        }
      },
      onDone: () => _sockets.remove(ws),
      onError: (_) => _sockets.remove(ws),
    );
  }

  /// A plain two-tone cover, different for every book.
  static Uint8List _bitmap(String id) {
    const size = 64, header = 54;
    final hash = id.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xFFFFFF);
    final bytes = Uint8List(header + size * size * 3);
    ByteData.view(bytes.buffer)
      ..setUint16(0, 0x424D)
      ..setUint32(2, bytes.length, Endian.little)
      ..setUint32(10, header, Endian.little)
      ..setUint32(14, 40, Endian.little)
      ..setInt32(18, size, Endian.little)
      ..setInt32(22, size, Endian.little)
      ..setUint16(26, 1, Endian.little)
      ..setUint16(28, 24, Endian.little);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final at = header + (y * size + x) * 3;
        final shade = x + y > size ? 40 : 0;
        for (var c = 0; c < 3; c++) {
          bytes[at + c] = 40 + shade + ((hash >> (c * 8)) & 0x7F);
        }
      }
    }
    return bytes;
  }
}
