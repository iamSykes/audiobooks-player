import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/features/library/library_queries.dart';
import 'package:audiobooks/features/library/related_books.dart';
import 'package:audiobooks/features/profile/profile_queries.dart';
import 'package:audiobooks/features/recommended/recommender.dart';
import 'package:audiobooks/sync/library_store.dart';
import 'package:audiobooks/sync/library_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_abs.dart' hide Json;

void main() {
  late FakeAbs server;
  late AppDatabase db;
  late AbsClient client;
  late LibrarySync library;
  late LibraryQueries queries;

  setUp(() async {
    server = await FakeAbs.start();
    db = AppDatabase.memory();
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access, refresh: server.refreshToken),
      saveTokens: (_) async {},
    );
    library = LibrarySync(client, LibraryStore(db));
    queries = LibraryQueries(db);
    // Something for the rest to stand out from.
    for (var n = 0; n < 20; n++) {
      server.addBook(
        'other$n',
        title: 'Other $n',
        author: 'Writer Number$n',
        narrator: 'Voice Number$n',
        genres: ['Cooking'],
      );
    }
  });

  tearDown(() async {
    library.dispose();
    client.close();
    await queries.close();
    await db.close();
    await server.stop();
  });

  void add(
    String id, {
    String? title,
    String author = 'Nobody Special',
    String? narrator,
    List<(String, String)> series = const [],
    List<String> genres = const [],
  }) => server.addBook(
    id,
    title: title ?? 'Title $id',
    author: author,
    narrator: narrator ?? 'Reader of $id',
    series: series,
    genres: genres,
  );
  void finished(String id) => server.mediaProgress.add(
    server.progress(
      id,
      finished: true,
      lastUpdate: DateTime.now().millisecondsSinceEpoch,
    ),
  );
  Future<Map<String, List<String>>> suggest() async {
    await library.syncAll();
    final r = await queries.recommendations(client.clock.now).first;
    return {
      for (final g in r.groups) g.reason: [for (final b in g.books) b.id],
    };
  }

  test('nothing before the first book', () async {
    await library.syncAll();
    final r = await queries.recommendations(client.clock.now).first;
    expect(r.hasHistory, isFalse);
    expect(r.groups, isEmpty);
  });

  test('gives each reason its own books', () async {
    add(
      's1',
      author: 'Ann Lee',
      narrator: 'Good Voice',
      series: [('Saga', '1')],
      genres: ['Fantasy'],
    );
    add('s3', author: 'Ann Lee', series: [('Saga', '3')], genres: ['Fantasy']);
    add('s2', author: 'Ann Lee', series: [('Saga', '2')], genres: ['Fantasy']);
    // Another series of the same name.
    add('x2', author: 'Bob Ray', series: [('Saga', '2')]);
    add('alone', author: 'Ann Lee', genres: ['Romance']);
    add('elves', genres: ['Fantasy']);
    add('spoken', narrator: 'Good Voice');
    finished('s1');
    expect(await suggest(), {
      'Next in your series': ['s2'],
      'More from authors you like': ['alone'],
      'Because you like Fantasy': ['elves'],
      'Read by narrators you like': ['spoken'],
    });
  });

  test('leaves out known, planned and disliked books', () async {
    add('good', title: 'Good', author: 'Ann Lee', genres: ['Fantasy']);
    add('bad', author: 'Tom Dull', genres: ['Fantasy']);
    add('bad2', author: 'Tom Dull', genres: ['Fantasy']);
    add('again', title: 'Good (Unabridged)', author: 'Ann Lee');
    add('planned', author: 'Ann Lee');
    add('fresh', title: 'Fresh', author: 'Ann Lee');
    add('fresh2', title: 'Fresh [2nd Edition]', author: 'Ann Lee');
    finished('good');
    finished('bad');
    server.setPlanned(['planned']);
    await library.syncAll();
    await NotesStore(db).save('bad', rating: 1);
    final books = (await suggest()).values.expand((ids) => ids).toList();
    expect(books, hasLength(1));
    expect(books.single, startsWith('fresh'));
  });

  test('prefers the start of a series and the usual language', () async {
    add('heard', author: 'Ann Lee', genres: ['Fantasy']);
    add('late', author: 'A One', series: [('Long', '4')], genres: ['Fantasy']);
    add('start', author: 'B Two', series: [('Wide', '1')], genres: ['Fantasy']);
    add('foreign', author: 'C Three', genres: ['Fantasy']);
    ((server.items['foreign']!['media'] as Map)['metadata']
            as Map)['language'] =
        'German';
    finished('heard');
    expect((await suggest())['Because you like Fantasy'], [
      'start',
      'late',
      'foreign',
    ]);
  });

  test('ratings and recent listening count for more', () {
    double of({
      bool finished = true,
      double at = 1,
      int? stars,
      int days = 0,
    }) => interest(
      finished: finished,
      fraction: at,
      rating: stars,
      age: Duration(days: days),
    );
    expect(of(stars: 5), greaterThan(of()));
    expect(of(stars: 1), isNegative);
    expect(of(days: 365), closeTo(0.5, 0.001));
    expect(of(days: 5000), 0.25);
    expect(of(finished: false, at: 0.05, days: 90), 0);
    expect(of(finished: false, at: 0.05), greaterThan(0));
  });

  test('reads names and series', () {
    expect(volumesOf('Dune #2, The Lord, Part #1-3'), [
      (series: 'dune', first: 2.0, last: 2.0),
      (series: 'the lord, part', first: 1.0, last: 3.0),
    ]);
    expect(volumesOf('No Number'), isEmpty);
    expect(namesOf('Martin King, Jr., Full Cast'), ['Martin King']);
    expect(namesOf(null), isEmpty);
  });

  test('finds a series by its whole name', () {
    expect(sequenceIn('Dune #2, Other', 'dune'), '2');
    expect(sequenceIn('Dune #2, Other', 'Other'), '');
    expect(sequenceIn('Dune Chronicles #2', 'Dune'), isNull);
    expect(sequenceIn(null, 'Dune'), isNull);
  });

  test('becauseYouRead returns null before finishing a book', () async {
    add('u1', author: 'Ann Lee', genres: ['Fantasy']);
    await library.syncAll();
    expect(await queries.becauseYouRead(client.clock.now).first, isNull);
  });

  test(
    'becauseYouRead ranks next in series, author, narrator, then genre',
    () async {
      add(
        'seed',
        title: 'Dune',
        author: 'Frank Herbert',
        narrator: 'Scott Brick',
        series: [('Dune Saga', '1')],
        genres: ['Sci-Fi'],
      );
      add(
        'next',
        title: 'Dune Messiah',
        author: 'Frank Herbert',
        narrator: 'Other Voice',
        series: [('Dune Saga', '2')],
        genres: ['Sci-Fi'],
      );
      add(
        'same_author',
        title: 'Dosadi Experiment',
        author: 'Frank Herbert',
        genres: ['Mystery'],
      );
      add(
        'same_narrator',
        title: 'Narrated Pick',
        author: 'Someone Else',
        narrator: 'Scott Brick',
        genres: ['Mystery'],
      );
      add(
        'same_genre',
        title: 'Space Pick',
        author: 'Another Writer',
        genres: ['Sci-Fi'],
      );
      add(
        'planned_book',
        title: 'Already Planned',
        author: 'Frank Herbert',
        genres: ['Sci-Fi'],
      );
      finished('seed');
      server.setPlanned(['planned_book']);
      await library.syncAll();

      final rec = await queries.becauseYouRead(client.clock.now).first;
      expect(rec, isNotNull);
      expect(rec!.seedId, 'seed');
      expect(rec.seedTitle, 'Dune');
      expect([
        for (final (b, reason) in rec.books) (b.id, reason),
      ], [
        ('next', 'Next in series'),
        ('same_author', 'Same author'),
        ('same_narrator', 'Same narrator'),
        ('same_genre', 'Sci-Fi'),
      ]);
    },
  );

  test(
    'becauseYouRead skips poorly rated seeds and falls back when a seed has no matches',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      add('good_old', title: 'Old Fav', author: 'Ann Lee', genres: ['Fantasy']);
      add('match', title: 'New Match', author: 'Ann Lee', genres: ['Fantasy']);
      add(
        'bad_new',
        title: 'Disliked Book',
        author: 'Tom Dull',
        genres: ['Thriller'],
      );
      add(
        'bad_other',
        title: 'Another Dull',
        author: 'Tom Dull',
        genres: ['Thriller'],
      );
      add(
        'lonely_new',
        title: 'Unique Memoir',
        author: 'Solo Writer',
        genres: ['Memoir'],
      );
      server.mediaProgress.add(
        server.progress('good_old', finished: true, lastUpdate: now - 3000),
      );
      server.mediaProgress.add(
        server.progress('lonely_new', finished: true, lastUpdate: now - 2000),
      );
      server.mediaProgress.add(
        server.progress('bad_new', finished: true, lastUpdate: now - 1000),
      );
      await library.syncAll();
      await NotesStore(db).save('bad_new', rating: 1);

      final rec = await queries.becauseYouRead(client.clock.now).first;
      expect(rec, isNotNull);
      expect(rec!.seedId, 'good_old');
      expect(rec.seedTitle, 'Old Fav');
      expect([for (final (b, _) in rec.books) b.id], ['match']);
    },
  );
}
