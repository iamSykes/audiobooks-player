import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/features/library/library_queries.dart';
import 'package:audiobooks/sync/library_store.dart';
import 'package:audiobooks/sync/library_sync.dart';
import 'package:audiobooks/sync/live_updates.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_abs.dart' hide Json;

void main() {
  late FakeAbs server;
  late AppDatabase db;
  late AbsClient client;
  late LibrarySync sync;
  late LibraryQueries queries;

  setUp(() async {
    server = await FakeAbs.start();
    db = AppDatabase.memory();
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access, refresh: server.refreshToken),
      saveTokens: (_) async {},
    );
    sync = LibrarySync(client, LibraryStore(db), pageSize: 2, detailBatch: 4);
    queries = LibraryQueries(db);
    server
      ..addBook(
        'dune',
        title: 'Dune',
        author: 'Frank Herbert',
        series: [('Dune', '1')],
        genres: ['Science Fiction'],
        updatedAt: 1000,
      )
      ..addBook(
        'emile',
        title: 'Émile et les détectives',
        author: 'Erich Kästner',
        genres: ['Children'],
      )
      ..addBook('hobbit', title: 'The Hobbit', author: 'J. R. R. Tolkien')
      ..addBook(
        'omens',
        title: 'Good Omens',
        author: 'Terry Pratchett, Neil Gaiman',
      )
      ..addBook('zen', title: 'Zen', duration: 100);
  });

  tearDown(() async {
    sync.dispose();
    client.close();
    await db.close();
    await server.stop();
  });

  Future<List<String>> ids([LibraryView view = const LibraryView()]) async => [
    for (final b in await queries.bookPage('lib1', view, 0).first) b.id,
  ];

  test('first sync stores everything', () async {
    server
      ..mediaProgress.add(server.progress('dune', time: 3600))
      ..bookmarks.add({
        'libraryItemId': 'dune',
        'time': 90,
        'title': 'Start',
        'createdAt': 5,
      })
      ..collections.add({
        'id': 'c1',
        'name': 'Best',
        'libraryId': 'lib1',
        'lastUpdate': 1,
        'books': [server.full('zen'), server.full('dune')],
      })
      ..playlists.add({
        'id': 'p1',
        'name': 'Later',
        'libraryId': 'lib1',
        'lastUpdate': 1,
        'items': [
          {'libraryItemId': 'hobbit'},
        ],
      });
    await sync.syncAll();
    expect(sync.status.value.error, isNull);
    expect(sync.status.value.lastSuccess, isNotNull);

    expect((await db.select(db.library).get()).map((l) => l.id), ['lib1']);
    expect(await ids(), ['dune', 'omens', 'hobbit', 'zen', 'emile']);
    expect(await db.select(db.track).get(), hasLength(5));
    expect(await db.select(db.chapter).get(), hasLength(15));
    expect(await db.select(db.itemAuthor).get(), hasLength(6));
    expect((await db.select(db.itemSeries).get()).single.sequenceSort, 1);
    expect((await db.select(db.bookmark).get()).single.timeS, 90);
    expect((await db.select(db.shelfItem).get()).map((s) => s.itemId), [
      'zen',
      'dune',
      'hobbit',
    ]);
    final books = await queries.bookPage('lib1', const LibraryView(), 0).first;
    expect(books.first.progress, closeTo(0.1, 1e-9));
  });

  test('books already started are fetched before the rest', () async {
    server.mediaProgress.addAll([
      server.progress('zen', time: 50),
      server.progress('deleted-long-ago', time: 50),
    ]);
    List<String>? atFirstPage;
    server.onPage = (_) => atFirstPage ??= server.batches.firstOrNull;
    await sync.syncAll();
    expect(atFirstPage, unorderedEquals(['zen', 'deleted-long-ago']));
    expect(await ids(const LibraryView(filter: BookFilter.inProgress)), [
      'zen',
    ]);
    expect(server.batches.skip(1).expand((b) => b), isNot(contains('zen')));
  });

  test('later syncs fetch details only for what changed', () async {
    await sync.syncAll();
    server.batches.clear();
    await sync.syncAll();
    expect(server.batches, isEmpty);

    server.items['dune']!['updatedAt'] = 2000;
    ((server.items['hobbit']!['media'] as Json)['metadata']
            as Json)['authorName'] =
        'John Tolkien';
    await sync.syncAll();
    expect(server.batches.single, unorderedEquals(['dune', 'hobbit']));
    expect(await ids(const LibraryView(search: 'john')), ['hobbit']);
    expect(await ids(const LibraryView(search: 'j r r')), isEmpty);
  });

  test('hides removed books and brings them back', () async {
    await sync.syncAll();
    final zen = server.items.remove('zen')!;
    await sync.syncAll();
    expect(await ids(), isNot(contains('zen')));
    server.items['zen'] = zen;
    await sync.syncAll();
    expect(await ids(), contains('zen'));
  });

  test('a library that keeps shrinking while read loses nothing', () async {
    await sync.syncAll();
    server.items.remove('zen');
    final dune = server.items['dune']!;
    // Taking away a book already read shifts the next page past another one.
    server.onPage = (page) =>
        page == 0 ? server.items['dune'] = dune : server.items.remove('dune');
    await sync.syncAll();
    expect(await ids(), contains('zen'));
  });

  test('books added while reading do not disturb it', () async {
    await sync.syncAll();
    server.items.remove('zen');
    var added = false;
    server.onPage = (page) {
      if (page == 1 && !added) server.addBook('late', title: 'Late');
      added = added || page == 1;
    };
    await sync.syncAll();
    expect(await ids(), allOf(contains('late'), isNot(contains('zen'))));
  });

  group('a large library', () {
    setUp(() {
      sync.dispose();
      sync = LibrarySync(
        client,
        LibraryStore(db),
        pageSize: 2,
        detailBatch: 4,
        largeLibrary: 3,
        largePage: 2,
      );
    });
    int pages() => server.count('GET /api/libraries/lib1/items');

    test('is read in full once, then only checked for news', () async {
      await sync.syncAll();
      final first = pages();
      expect(first, 3);
      server.addBook('new', title: 'New');
      await sync.syncAll();
      expect(pages(), first + 1);
      expect(await ids(), contains('new'));

      // A removal changes the count, so everything is read again.
      server.items.remove('dune');
      await sync.syncAll();
      expect(await ids(), isNot(contains('dune')));

      final before = pages();
      await sync.syncAll(full: true);
      expect(pages(), greaterThan(before + 1));
    });

    test('is read in large pages after a first small one', () async {
      sync.dispose();
      sync = LibrarySync(
        client,
        LibraryStore(db),
        pageSize: 2,
        largeLibrary: 3,
        largePage: 4,
      );
      final asked = <int>[];
      server.onPage = asked.add;
      await sync.syncAll();
      // 2 books, then 4 from the start again, then the last one.
      expect(asked, [0, 0, 1]);
      expect(await ids(), hasLength(5));
      server.items.remove('zen');
      await sync.syncAll(full: true);
      expect(await ids(), isNot(contains('zen')));
    });

    test('falls back to small pages if large ones fail', () async {
      sync.dispose();
      sync = LibrarySync(
        client,
        LibraryStore(db),
        pageSize: 2,
        largeLibrary: 3,
        largePage: 4,
      );
      server.largestPage = 2;
      await sync.syncAll();
      expect(sync.status.value.error, isNull);
      expect(await ids(), hasLength(5));
    });

    test('fetches details for started books, and others on opening', () async {
      server.mediaProgress.add(server.progress('dune', time: 100));
      await sync.syncAll();
      expect(server.batches, [
        ['dune'],
      ]);
      await sync.ensureDetails('zen');
      await sync.ensureDetails('zen');
      expect(server.batches, [
        ['dune'],
        ['zen'],
      ]);
      expect(await queries.chapters('zen').first, hasLength(3));
    });
  });

  test('one forbidden book does not block its batch', () async {
    server.forbidden.add('hobbit');
    await sync.syncAll();
    expect(sync.status.value.error, isNull);
    expect(await ids(), ['dune', 'omens', 'zen', 'emile']);
    expect(await LibraryStore(db).itemsNeedingDetails(), isEmpty);
  });

  test('being offline keeps the cache and reports it', () async {
    await sync.syncAll();
    server.offline = true;
    await sync.syncAll();
    expect(sync.status.value.error, contains("Can't reach the server"));
    expect(await ids(), hasLength(5));
  });

  test('unsent local progress survives a sync', () async {
    server.mediaProgress.add(server.progress('dune', time: 100));
    await sync.syncAll();
    await (db.update(db.progress)..where((p) => p.itemId.equals('dune'))).write(
      const ProgressCompanion(positionS: Value(500), dirty: Value(true)),
    );
    server.mediaProgress
      ..clear()
      ..add(server.progress('dune', time: 200, lastUpdate: 9000));
    await sync.syncAll();
    final p = await db.select(db.progress).getSingle();
    expect((p.positionS, p.basePositionS), (500, 100));
  });

  test('search ignores accents, word order and odd input', () async {
    await sync.syncAll();
    Future<List<String>> find(String s) => ids(LibraryView(search: s));
    expect(await find('emile'), ['emile']);
    expect(await find('KASTNER det'), ['emile']);
    expect(await find('herb dun'), ['dune']);
    expect(await find('gaiman'), ['omens']);
    expect(await find('nothing here'), isEmpty);
    expect(await find('"*(^ OR'), isEmpty);
    expect(await find(' - "" '), hasLength(5));
  });

  test('filters, genres and sorting', () async {
    server.mediaProgress.addAll([
      server.progress('dune', time: 100),
      server.progress('zen', finished: true),
    ]);
    await sync.syncAll();
    Future<List<String>> only(BookFilter f) => ids(LibraryView(filter: f));
    expect(await only(BookFilter.inProgress), ['dune']);
    expect(await only(BookFilter.finished), ['zen']);
    expect(await only(BookFilter.notStarted), ['omens', 'hobbit', 'emile']);
    expect(await ids(const LibraryView(genre: 'Children')), ['emile']);
    expect(await ids(const LibraryView(sort: BookSort.added)), [
      'zen',
      'omens',
      'hobbit',
      'emile',
      'dune',
    ]);
    expect((await ids(const LibraryView(sort: BookSort.duration))).last, 'zen');
    expect(await queries.genres('lib1'), [
      ('Children', 1),
      ('Science Fiction', 1),
    ]);
  });

  group('live updates', () {
    late LiveUpdates live;
    setUp(() async {
      await sync.syncAll();
      live = LiveUpdates(client, sync);
    });
    tearDown(() => live.dispose());

    test('apply book and progress changes', () async {
      live.start();
      await _until(() => live.connected.value);
      server.addBook('new', title: 'Brand New');
      server
        ..emit('item_added', server.full('new'))
        ..emit('user_item_progress_updated', {
          'id': 'progress-zen',
          'data': server.progress('zen', time: 50, lastUpdate: 5000),
        })
        // Older than what is stored, so it must be ignored.
        ..emit('user_item_progress_updated', {
          'id': 'progress-zen',
          'data': server.progress('zen', time: 10, lastUpdate: 4000),
        })
        ..emit('item_removed', {'id': 'dune', 'libraryId': 'lib1'});
      await _until(() async => !(await ids()).contains('dune'));
      expect(await ids(), contains('new'));
      expect((await db.select(db.progress).getSingle()).positionS, 50);
    });

    test('renew an expired token, and sync again after reconnecting', () async {
      server.expireAccess();
      live.start();
      await _until(() => live.connected.value);
      expect(server.count('POST /auth/refresh'), 1);

      final before = server.count('GET /api/libraries');
      await server.dropSockets();
      await _until(() => server.count('GET /api/libraries') > before);
      await _until(() => !sync.status.value.running);
      expect(live.connected.value, isTrue);
    });
  });
}

Future<void> _until(dynamic Function() done) async {
  final limit = DateTime.now().add(const Duration(seconds: 15));
  while (!(await done() as bool)) {
    if (DateTime.now().isAfter(limit)) fail('Timed out waiting');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
