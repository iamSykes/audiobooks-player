import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/sync/library_store.dart';
import 'package:audiobooks/sync/library_sync.dart';
import 'package:audiobooks/sync/progress_store.dart';
import 'package:audiobooks/sync/progress_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_abs.dart' hide Json;

const _minute = 60 * 1000;

void main() {
  late FakeAbs server;
  late AppDatabase db;
  late AbsClient client;
  late LibrarySync library;
  late ProgressSync sync;
  late ProgressStore store;

  setUp(() async {
    server = await FakeAbs.start();
    db = AppDatabase.memory();
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access, refresh: server.refreshToken),
      saveTokens: (_) async {},
    );
    server
      ..addBook('a', title: 'A')
      ..addBook('b', title: 'B')
      ..mediaProgress.add(server.progress('a', time: 1000, lastUpdate: 5000));
    library = LibrarySync(client, LibraryStore(db));
    await library.syncAll();
    store = ProgressStore(db);
    sync = ProgressSync(client, store);
  });

  tearDown(() async {
    await sync.dispose();
    library.dispose();
    client.close();
    await db.close();
    await server.stop();
  });

  /// Listening on this device, saved [ago] milliseconds before now.
  Future<Listening> listen(String id, double position, {int ago = 0}) async {
    final l = Listening(
      itemId: id,
      mediaId: 'media-$id',
      title: id,
      author: null,
      duration: 36000,
      startPosition: position - 60,
      startedAt: sync.now - ago - _minute,
    )..listened = 60;
    await store.savePosition(
      id,
      position,
      duration: 36000,
      now: sync.now - ago,
      listening: l,
    );
    return l;
  }

  void elsewhere(double position, {int ago = 0, bool finished = false}) =>
      server.progressOf('a')!.addAll({
        'currentTime': position,
        'isFinished': finished,
        'finishedAt': finished ? server.now - ago : null,
        'lastUpdate': server.now - ago,
      });

  Future<OtherPosition?> offer([String id = 'a']) =>
      store.watchConflict(id, sync.now).first;

  Future<double> here([String id = 'a']) async =>
      (await store.progress(id))!.positionS;

  test('sends listening once', () async {
    final l = await listen('a', 1200);
    expect(await sync.push(), isTrue);
    expect(server.sessions[l.id]!['timeListening'], 60);
    expect(server.progressOf('a')!['currentTime'], 1200);
    expect((await store.progress('a'))!.dirty, isFalse);
    final sent = server.count('POST /api/session/local-all');
    expect(await sync.push(), isTrue);
    expect(server.count('POST /api/session/local-all'), sent);
    expect(server.requests.where((r) => r.startsWith('PATCH')), isEmpty);
  });

  test('keeps everything while offline', () async {
    server.offline = true;
    await listen('a', 1200, ago: 9 * _minute);
    await listen('a', 1500, ago: 5 * _minute);
    await listen('b', 300);
    expect(await sync.push(), isFalse);
    expect((await store.watchWaiting().first).sessions, 3);
    server.offline = false;
    expect(await sync.push(), isTrue);
    expect(server.sessions, hasLength(3));
    expect(server.progressOf('a')!['currentTime'], 1500);
    expect(server.progressOf('b')!['currentTime'], 300);
    expect((await store.watchWaiting().first).sessions, 0);
    expect(await offer(), isNull);
  });

  group('changed here and elsewhere:', () {
    test('later here wins, and the other place is offered', () async {
      await listen('a', 1200);
      elsewhere(8000, ago: 10 * _minute);
      expect(await sync.push(), isTrue);
      expect(server.progressOf('a')!['currentTime'], 1200);
      final o = (await offer())!;
      expect((o.fromHere, o.position), (false, 8000));
    });

    test('later elsewhere wins, and the place here is offered', () async {
      final l = await listen('a', 1200, ago: 10 * _minute);
      elsewhere(8000);
      expect(await sync.push(), isTrue);
      expect(await here(), 8000);
      expect(server.progressOf('a')!['currentTime'], 8000);
      final o = (await offer())!;
      expect((o.fromHere, o.position), (true, 1200));
      // The time spent listening counts all the same.
      expect(server.sessions, contains(l.id));
    });

    test('nearly the same place asks nothing', () async {
      await listen('a', 1200, ago: 10 * _minute);
      elsewhere(1210);
      expect(await sync.push(), isTrue);
      expect(await here(), 1210);
      expect(await offer(), isNull);
    });

    test('finished elsewhere is offered as such', () async {
      await listen('a', 1200);
      elsewhere(36000, ago: 10 * _minute, finished: true);
      expect(await sync.push(), isTrue);
      expect(server.progressOf('a')!['isFinished'], isFalse);
      expect((await offer())!.finished, isTrue);
    });

    test('a full library sync before sending changes nothing', () async {
      await listen('a', 1200);
      elsewhere(8000, ago: 10 * _minute);
      await library.syncAll();
      expect(await here(), 1200);
      expect(await sync.push(), isTrue);
      expect((await offer())!.position, 8000);
    });
  });

  test('a lost answer is not mistaken for another device', () async {
    await listen('a', 1200, ago: 10 * _minute);
    server.onSessions = () => server.loseNextAnswer = true;
    expect(await sync.push(), isFalse);
    expect(server.sessions, isNotEmpty);
    server.onSessions = null;
    await listen('a', 5000);
    expect(await sync.push(), isTrue);
    expect(server.progressOf('a')!['currentTime'], 5000);
    expect(await offer(), isNull);
  });

  test('marks finished and not finished', () async {
    await sync.setFinished('a', finished: true);
    expect(await sync.push(), isTrue);
    expect(server.progressOf('a')!['isFinished'], isTrue);
    await sync.setFinished('a', finished: false);
    expect(await sync.push(), isTrue);
    expect(server.progressOf('a')!['isFinished'], isFalse);
    expect(server.progressOf('a')!['currentTime'], 0);

    // Moving in a finished book has to undo it without losing the place.
    server.progressOf('a')!.addAll({'isFinished': true, 'currentTime': 36000});
    await store.savePosition('a', 900, duration: 36000, now: sync.now);
    expect(await sync.push(), isTrue);
    final p = server.progressOf('a')!;
    expect((p['isFinished'], p['currentTime']), (false, 900));
  });

  test('bookmarks wait for a connection and survive a sync', () async {
    server.bookmarks.add({
      'libraryItemId': 'a',
      'time': 5,
      'title': 'Old',
      'createdAt': 1,
    });
    await library.syncAll();
    server.offline = true;
    await sync.addBookmark('a', 70, 'New');
    await sync.deleteBookmark('a', 5);
    await sync.push();
    server.offline = false;
    await library.syncAll();
    Future<List<int>> times() async => [
      for (final b in await store.watchBookmarks('a').first) b.timeS,
    ];
    expect(await times(), [70]);
    expect(await sync.push(), isTrue);
    expect(server.bookmarks.map((b) => b['time']), [70]);
    await library.syncAll();
    expect(await times(), [70]);
  });

  test('a deleted book does not hold up the others', () async {
    await listen('a', 1200);
    await listen('b', 300);
    final gone = server.items.remove('a')!;
    expect(await sync.push(), isTrue);
    expect(server.progressOf('b')!['currentTime'], 300);
    expect(await store.watchWaiting().first, (sessions: 0, refused: 1));
    server.items['a'] = gone;
    await sync.retryRefused();
    expect(server.progressOf('a')!['currentTime'], 1200);
    expect(await store.watchWaiting().first, (sessions: 0, refused: 0));
  });

  test('a wrong clock on this device does not matter', () async {
    // The server is right; this device is two hours ahead.
    server.skew = const Duration(hours: -2);
    await library.syncAll();
    expect(client.clock.offset, closeTo(-7200000, 3000));
    elsewhere(8000, ago: 10 * _minute);
    await listen('a', 1200);
    await sync.push();
    expect(server.progressOf('a')!['lastUpdate'], closeTo(server.now, 5000));
  });

  test('a time from the future elsewhere can still be replaced', () async {
    elsewhere(8000, ago: -60 * _minute);
    await sync.refresh('a');
    expect(await here(), 8000);
    await listen('a', 8060);
    expect(await sync.push(), isTrue);
    expect(server.progressOf('a')!['currentTime'], 8060);
    expect((await store.progress('a'))!.dirty, isFalse);
  });

  test('removing from Continue Listening hides locally and syncs', () async {
    await listen('a', 1200);
    expect(await sync.push(), isTrue);
    expect((await store.progress('a'))!.hidden, isFalse);

    await sync.hideFromContinue('a', hidden: true);
    expect((await store.progress('a'))!.hidden, isTrue);
    expect(await sync.push(), isTrue);
    expect(server.progressOf('a')!['hideFromContinueListening'], isTrue);

    await sync.hideFromContinue('a', hidden: false);
    expect((await store.progress('a'))!.hidden, isFalse);
    expect(await sync.push(), isTrue);
    expect(server.progressOf('a')!['hideFromContinueListening'], isFalse);
  });

  test('creates, updates, and deletes playlists and collections', () async {
    final pid = await client.createPlaylist('lib1', 'Roadtrip', ['a']);
    expect(server.playlists.any((p) => p['id'] == pid), isTrue);
    await client.addToPlaylist(pid, ['b']);
    await client.deletePlaylist(pid);
    expect(server.playlists.any((p) => p['id'] == pid), isFalse);

    final cid = await client.createCollection('lib1', 'Favorites', ['a']);
    expect(server.collections.any((c) => c['id'] == cid), isTrue);
    await client.addToCollection(cid, ['b']);
    await client.removeFromCollection(cid, ['a']);
    await client.deleteCollection(cid);
    expect(server.collections.any((c) => c['id'] == cid), isFalse);
  });
}
