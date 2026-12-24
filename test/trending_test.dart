import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/features/library/library_queries.dart';
import 'package:audiobooks/features/trending/audible_charts.dart';
import 'package:audiobooks/sync/progress_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audible.dart';

void main() {
  late FakeAudible audible;
  late AudibleCharts charts;
  late AppDatabase db;
  late ProgressStore store;
  final noon = DateTime(2026, 5, 4, 12);
  const most = '/charts/most-listened';

  setUp(() async {
    audible = await FakeAudible.start();
    charts = audible.charts();
    db = AppDatabase.memory();
    store = ProgressStore(db);
    audible
      ..add('B000000001', 'One', 'Ann')
      ..add('B000000003', 'Three', 'Cid')
      // The second is not in the catalog.
      ..pages[most] = ['B000000003', 'B000000002', 'B000000001'];
  });
  tearDown(() async {
    charts.close();
    await db.close();
    await audible.stop();
  });

  test('reads a list in its order and keeps a copy', () async {
    Future<Chart> get(DateTime at) =>
        charts.get(store, AudibleList.mostListened, now: at);
    final first = await get(noon);
    expect(
      [for (final b in first.books) (b.place, b.title)],
      [(1, 'Three'), (3, 'One')],
    );
    final book = first.books.first;
    expect(book.authors, ['Cid']);
    expect(book.summary, 'About Three & more.');
    expect((book.minutes, book.rating, book.ratings), (600, 4.75, 1200));
    expect(audible.asked, hasLength(2));

    final copy = await get(noon.add(const Duration(hours: 5)));
    expect(audible.asked, hasLength(2));
    expect(copy.books.first.summary, book.summary);
    expect(copy.fetchedAt, noon);

    audible.pages[most] = ['B000000001'];
    final next = noon.add(const Duration(hours: 7));
    expect((await get(next)).books.single.title, 'One');

    // Without a connection, or if the page has changed, the copy stays.
    final later = next.add(const Duration(days: 3));
    audible.broken = true;
    expect((await get(later)).fetchedAt, next);
    audible
      ..broken = false
      ..pages[most] = [];
    expect((await get(later)).fetchedAt, next);
  });

  test('fails without a copy, and asks for the right pages', () async {
    await expectLater(
      charts.get(store, AudibleList.bestOfYear),
      throwsA(isA<ChartException>()),
    );
    for (final (list, genre, path) in [
      (
        AudibleList.mostListened,
        AudibleGenre.sciFi,
        '/charts/science-fiction-fantasy-audiobooks/18580606011',
      ),
      (AudibleList.bestselling, null, '/charts/best'),
      (
        AudibleList.bestselling,
        AudibleGenre.history,
        '/charts/best/history-audiobooks/18573518011',
      ),
      (AudibleList.newReleases, null, '/newreleases'),
      (AudibleList.bestOfYear, null, '/ep/best-of-the-year'),
    ]) {
      audible.pages[path] = ['B000000001'];
      final chart = await charts.get(store, list, genre: genre);
      expect(chart.books, hasLength(1), reason: path);
    }
  });

  test('finds the books that are in the library', () async {
    final queries = LibraryQueries(db);
    await db.customStatement('PRAGMA foreign_keys = OFF');
    Future<void> add(String id, String title, String by, {String? asin}) =>
        db.customStatement(
          'INSERT INTO item (id, library_id, media_id, title, title_sort, '
          'author_display, asin, num_tracks, added_at, updated_at) '
          "VALUES (?, 'l', ?, ?, ?, ?, ?, 1, 1, 1)",
          [id, id, title, title, by, asin],
        );
    await add('a', 'Another name', 'Ann', asin: 'B1');
    await add('b', 'the second', 'Someone, Bob Bee');
    await add('c', 'Third', 'Another Person');
    ChartBook book(String asin, String title, String author) =>
        ChartBook(asin: asin, place: 1, title: title, authors: [author]);
    expect(
      await queries.inLibrary([
        book('B1', 'First', 'Ann'),
        book('B2', 'The Second', 'Bob Bee'),
        book('B3', 'Third', 'Cid'),
      ]),
      {'B1': 'a', 'B2': 'b'},
    );
    await queries.close();
  });
}
