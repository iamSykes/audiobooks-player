import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../sync/progress_store.dart';

enum BookFilter {
  all('All'),
  inProgress('In progress'),
  notStarted('Not started'),
  finished('Finished'),
  downloaded('Downloaded');

  const BookFilter(this.label);
  final String label;
}

enum LengthFilter {
  any('Any length'),
  short('Under 5h'),
  medium('5–15h'),
  long('15h+');

  const LengthFilter(this.label);
  final String label;
}

enum BookSort {
  title('Title', 'i.title_sort'),
  author('Author', 'i.author_sort, i.title_sort'),
  added('Recently added', 'i.added_at DESC', 'i.pk DESC'),
  duration('Longest first', 'i.duration_s DESC', 'i.pk DESC');

  const BookSort(this.label, this.sql, [this.tie = 'i.pk']);
  final String label;
  final String sql;

  /// Runs the same way as [sql], so one index gives the whole order.
  final String tie;
}

@immutable
class LibraryView {
  const LibraryView({
    this.libraryId,
    this.search = '',
    this.filter = BookFilter.all,
    this.length = LengthFilter.any,
    this.sort = BookSort.title,
    this.genre,
  });

  /// Null means the first library.
  final String? libraryId;
  final String search;
  final BookFilter filter;
  final LengthFilter length;
  final BookSort sort;
  final String? genre;

  LibraryView copyWith({
    String? search,
    BookFilter? filter,
    LengthFilter? length,
    BookSort? sort,
    String? Function()? genre,
  }) => LibraryView(
    libraryId: libraryId,
    search: search ?? this.search,
    filter: filter ?? this.filter,
    length: length ?? this.length,
    sort: sort ?? this.sort,
    genre: genre == null ? this.genre : genre(),
  );
}

/// The little a grid needs to draw one book.
@immutable
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.hasCover,
    required this.version,
    required this.progress,
    required this.finished,
    required this.downloaded,
    this.durationS = 0,
    this.seriesBadge,
  });

  final String id;
  final String title;
  final String? author;
  final bool hasCover;
  final int version;
  final double progress;
  final bool finished, downloaded;
  final double durationS;

  /// First series number like "#3", when the book belongs to a numbered series.
  final String? seriesBadge;
}

/// Turns typed text into a safe full-text query where every word may be
/// unfinished: `herb dun` finds Dune by Frank Herbert.
String? searchExpression(String text) {
  final words = RegExp(
    r'[\p{L}\p{N}\p{M}]+',
    unicode: true,
  ).allMatches(text).map((m) => '"${m[0]}"*');
  return words.isEmpty ? null : words.join(' ');
}

class LibraryQueries {
  LibraryQueries(this.db);
  final AppDatabase db;
  final _open = <Future<void> Function()>{};

  /// Ends every query. The database cannot close while one is still listening,
  /// and those behind another page are paused, so they never end by themselves.
  Future<void> close() async {
    await Future.wait([for (final end in _open.toList()) end()]);
    _open.clear();
  }

  Stream<T> _tracked<T>(Stream<T> source) {
    late final StreamController<T> out;
    late StreamSubscription<T> sub;
    Future<void> end() => sub.cancel();
    out = StreamController<T>(
      onListen: () {
        sub = source.listen(out.add, onError: out.addError, onDone: out.close);
        _open.add(end);
      },
      onPause: () => sub.pause(),
      onResume: () => sub.resume(),
      onCancel: () {
        _open.remove(end);
        return end();
      },
    );
    return out.stream;
  }

  /// Listening that the server does not have yet.
  Stream<Waiting> waiting() => _tracked(ProgressStore(db).watchWaiting());

  Stream<List<BookmarkRow>> bookmarks(String itemId) =>
      _tracked(ProgressStore(db).watchBookmarks(itemId));

  Stream<DownloadRow?> download(String id) => _tracked(
    (db.select(
      db.download,
    )..where((d) => d.itemId.equals(id))).watchSingleOrNull(),
  );

  /// All downloads, latest first.
  Stream<List<DownloadRow>> downloads() => _tracked(
    (db.select(
      db.download,
    )..orderBy([(d) => OrderingTerm.desc(d.requestedAt)])).watch(),
  );

  Stream<String?> setting(String key) => _tracked(
    (db.select(db.kv)..where((k) => k.key.equals(key))).watchSingleOrNull().map(
      (r) => r?.value,
    ),
  );

  /// Runs [query] now and again after changes to [tables], but never back to
  /// back: a sync changes the tables many times a second, and a slow query
  /// waits longer before it repeats.
  Stream<T> live<T>(
    Set<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function() query,
  ) {
    late final StreamController<T> out;
    StreamSubscription<void>? updates;
    Timer? timer;
    Future<void>? running;
    var stale = false, ended = false;
    var wait = const Duration(milliseconds: 50);

    late void Function() schedule;
    Future<void> run() async {
      stale = false;
      final watch = Stopwatch()..start();
      try {
        final value = await query();
        if (!ended) out.add(value);
      } catch (e, stack) {
        if (!ended) out.addError(e, stack);
      }
      final ms = watch.elapsedMilliseconds * 4;
      wait = Duration(milliseconds: ms.clamp(250, 5000));
      running = null;
      if (stale) schedule();
    }

    schedule = () {
      stale = true;
      if (ended || out.isPaused || running != null || timer != null) return;
      timer = Timer(wait, () {
        timer = null;
        if (!ended) running = run();
      });
    };
    Future<void> end() async {
      ended = true;
      timer?.cancel();
      await updates?.cancel();
      await running;
    }

    out = StreamController<T>(
      onListen: () {
        _open.add(end);
        updates = db
            .tableUpdates(TableUpdateQuery.onAllTables(tables))
            .listen((_) => schedule());
        running = run();
      },
      onResume: () {
        if (stale) schedule();
      },
      onCancel: () {
        _open.remove(end);
        return end();
      },
    );
    return out.stream;
  }

  Stream<List<LibraryRow>> libraries() => _tracked(
    (db.select(db.library)..orderBy([
          (l) => OrderingTerm(expression: l.displayOrder),
          (l) => OrderingTerm(expression: l.name),
        ]))
        .watch(),
  );

  static const pageSize = 100;

  /// The FROM and WHERE of a view. Conditions compare primary keys, which the
  /// sort indexes contain, so book rows are not read just to be skipped.
  (String, List<Variable>) _select(String libraryId, LibraryView view) {
    final match = searchExpression(view.search);
    final args = <Variable>[];
    final sql = StringBuffer(
      match == null
          ? 'FROM item i WHERE '
          : 'FROM item_fts f JOIN item i ON i.pk = f.rowid '
                'WHERE item_fts MATCH ? AND ',
    );
    if (match != null) args.add(Variable(match));
    // Books without audio (e-books only) cannot be played here.
    sql.write('i.library_id = ? AND i.removed_at IS NULL AND i.num_tracks > 0');
    args.add(Variable(libraryId));
    if (view.genre != null) {
      sql.write(
        ' AND i.pk IN (SELECT x.pk FROM item_facet g '
        "JOIN item x ON x.id = g.item_id WHERE g.kind = 'genre' AND g.value = ?)",
      );
      args.add(Variable(view.genre));
    }
    String progress(String where) =>
        '(SELECT x.pk FROM progress p JOIN item x ON x.id = p.item_id '
        'WHERE $where)';
    sql.write(switch (view.filter) {
      BookFilter.all => '',
      BookFilter.inProgress =>
        ' AND i.pk IN ${progress('p.is_finished = 0 AND p.position_s > 0')}',
      BookFilter.notStarted =>
        ' AND i.pk NOT IN ${progress('p.is_finished = 1 OR p.position_s > 0')}',
      BookFilter.finished => ' AND i.pk IN ${progress('p.is_finished = 1')}',
      BookFilter.downloaded =>
        " AND EXISTS (SELECT 1 FROM download d WHERE d.item_id = i.id AND d.status = 'complete')",
    });
    sql.write(switch (view.length) {
      LengthFilter.any => '',
      LengthFilter.short => ' AND i.duration_s < 18000',
      LengthFilter.medium =>
        ' AND i.duration_s >= 18000 AND i.duration_s <= 54000',
      LengthFilter.long => ' AND i.duration_s > 54000',
    });
    return ('$sql', args);
  }

  /// Picks a random book from Planned to Listen if non-empty, otherwise from
  /// the currently filtered library view.
  Future<String?> randomBookId(String libraryId, LibraryView view) async {
    final planned = await db
        .customSelect(
          'SELECT p.item_id FROM planned p '
          'JOIN item i ON i.id = p.item_id '
          'WHERE i.library_id = ? AND i.removed_at IS NULL AND i.num_tracks > 0 '
          'ORDER BY RANDOM() LIMIT 1',
          variables: [Variable(libraryId)],
        )
        .get();
    if (planned.isNotEmpty) return planned.first.read<String>('item_id');
    final (from, args) = _select(libraryId, view);
    final found = await db
        .customSelect(
          'SELECT i.id $from ORDER BY RANDOM() LIMIT 1',
          variables: args,
        )
        .get();
    return found.isEmpty ? null : found.first.read<String>('id');
  }

  /// Returns the index of the first book whose sort title starts at or after
  /// [letter] in the current view (used by the A–Z edge scroller).
  Future<int> indexOfLetter(
    String libraryId,
    LibraryView view,
    String letter,
  ) async {
    final (from, args) = _select(libraryId, view);
    final row = await db
        .customSelect(
          'SELECT COUNT(*) AS n $from AND UPPER(i.title_sort) < ?',
          variables: [...args, Variable(letter.toUpperCase())],
        )
        .getSingle();
    return row.read<int>('n');
  }

  Stream<int> bookCount(String libraryId, LibraryView view) {
    final (from, args) = _select(libraryId, view);
    return live(
      {db.item, db.progress, db.download},
      () async =>
          (await db
                  .customSelect('SELECT COUNT(*) AS n $from', variables: args)
                  .getSingle())
              .read<int>('n'),
    );
  }

  /// Books [page] * [pageSize] onwards.
  Stream<List<Book>> bookPage(String libraryId, LibraryView view, int page) {
    final (from, args) = _select(libraryId, view);
    // Ranking matters once there is a real word. For one or two letters nearly
    // everything matches, and ranking it all is slow.
    final ranked =
        view.search.trim().length > 2 && searchExpression(view.search) != null;
    final order = '${ranked ? 'rank, ' : ''}${view.sort.sql}, ${view.sort.tie}';
    return live({db.item, db.progress, db.download}, () async {
      final keys = await db
          .customSelect(
            'SELECT i.pk $from ORDER BY $order LIMIT ? OFFSET ?',
            variables: [
              ...args,
              const Variable(pageSize),
              Variable(page * pageSize),
            ],
          )
          .get();
      if (keys.isEmpty) return const [];
      final pks = [for (final k in keys) k.read<int>('pk')];
      final rows = await db
          .customSelect(
            '$bookColumns '
            'FROM item i LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE i.pk IN (${pks.join(', ')})',
          )
          .get();
      final byPk = {for (final r in rows) r.read<int>('pk'): bookFrom(r)};
      return [for (final pk in pks) ?byPk[pk]];
    });
  }

  /// What [bookFrom] needs, for `item i` and `progress p`.
  static const bookColumns =
      'SELECT i.pk, i.id, i.title, i.author_display, i.series_display, '
      'i.has_cover, i.updated_at, i.duration_s, p.position_s, p.is_finished, '
      'EXISTS (SELECT 1 FROM download d WHERE d.item_id = i.id '
      "AND d.status = 'complete') AS downloaded";

  /// The newest books of all libraries. Asks for each library by itself, so
  /// that the index gives the answer in a large one.
  Stream<List<Book>> recentlyAdded(int limit) =>
      live({db.library, db.item, db.progress, db.download}, () async {
        final found = <(int, Book)>[];
        for (final l in await db.select(db.library).get()) {
          final rows = await db
              .customSelect(
                '$bookColumns, i.added_at FROM item i '
                'LEFT JOIN progress p ON p.item_id = i.id '
                'WHERE i.library_id = ? AND i.removed_at IS NULL '
                'AND i.num_tracks > 0 '
                'ORDER BY i.added_at DESC, i.pk DESC LIMIT ?',
                variables: [Variable(l.id), Variable(limit)],
              )
              .get();
          found.addAll([
            for (final r in rows) (r.read<int>('added_at'), bookFrom(r)),
          ]);
        }
        found.sort((a, b) => b.$1.compareTo(a.$1));
        return [for (final (_, book) in found.take(limit)) book];
      });

  static String? _firstSeriesBadge(String? display) {
    if (display == null || display.isEmpty) return null;
    final m = RegExp(r'#(\d+(?:\.\d+)?)').firstMatch(display);
    return m == null ? null : '#${m[1]}';
  }

  Book bookFrom(QueryRow r) {
    final duration = r.read<double>('duration_s');
    final finished = r.read<bool?>('is_finished') ?? false;
    final seriesDisplay = r.data.containsKey('series_display')
        ? r.read<String?>('series_display')
        : null;
    return Book(
      id: r.read('id'),
      title: r.read('title'),
      author: r.read('author_display'),
      hasCover: r.read('has_cover'),
      version: r.read('updated_at'),
      finished: finished,
      downloaded: r.read<bool>('downloaded'),
      progress: finished || duration <= 0
          ? 0
          : (r.read<double?>('position_s') ?? 0) / duration,
      durationS: duration,
      seriesBadge: _firstSeriesBadge(seriesDisplay),
    );
  }

  /// Genres with their number of books, most common first.
  Future<List<(String, int)>> genres(String libraryId) async {
    final many = (await db.select(db.library).get()).length > 1;
    // Checking each book's library is slow, so skip it when there is only one.
    final rows = await db
        .customSelect(
          'SELECT g.value, COUNT(*) AS n FROM item_facet g '
          "${many ? 'JOIN item i ON i.id = g.item_id ' : ''}"
          "WHERE g.kind = 'genre' ${many ? 'AND i.library_id = ? ' : ''}"
          'GROUP BY g.value ORDER BY n DESC, g.value',
          variables: [if (many) Variable(libraryId)],
        )
        .get();
    return [for (final r in rows) (r.read<String>('value'), r.read<int>('n'))];
  }

  Stream<ItemRow?> item(String id) => _tracked(
    (db.select(db.item)..where((i) => i.id.equals(id))).watchSingleOrNull(),
  );

  Stream<ProgressRow?> progress(String id) => _tracked(
    (db.select(
      db.progress,
    )..where((p) => p.itemId.equals(id))).watchSingleOrNull(),
  );

  Stream<List<ChapterRow>> chapters(String id) => _tracked(
    (db.select(db.chapter)
          ..where((c) => c.itemId.equals(id))
          ..orderBy([(c) => OrderingTerm(expression: c.chapterIndex)]))
        .watch(),
  );

  /// First book on Planned to Listen that is not downloaded or queued yet.
  Future<String?> firstPlannedNotDownloaded() async {
    final rows = await db
        .customSelect(
          'SELECT p.item_id FROM planned p '
          'LEFT JOIN download d ON d.item_id = p.item_id '
          'WHERE d.item_id IS NULL '
          'ORDER BY p.position ASC LIMIT 1',
        )
        .get();
    return rows.isEmpty ? null : rows.first.read<String>('item_id');
  }

  /// Next book in the same series after [itemId], if present in the library.
  Future<Book?> nextInSeries(String itemId) async {
    final rows = await db
        .customSelect(
          'SELECT i.id, i.title, i.author_display, i.has_cover, i.updated_at, '
          'i.duration_s, p.position_s, p.is_finished, d.status AS dl_status '
          'FROM item_series cur '
          'JOIN item_series nxt ON nxt.series_id = cur.series_id '
          'JOIN item i ON i.id = nxt.item_id '
          'LEFT JOIN progress p ON p.item_id = i.id '
          'LEFT JOIN download d ON d.item_id = i.id '
          'WHERE cur.item_id = ? AND i.id != ? AND i.removed_at IS NULL '
          'AND nxt.sequence_sort > cur.sequence_sort '
          'ORDER BY nxt.sequence_sort ASC LIMIT 1',
          variables: [Variable(itemId), Variable(itemId)],
        )
        .get();
    if (rows.isEmpty) return null;
    final r = rows.first;
    final dur = r.read<double>('duration_s');
    final pos = r.readNullable<double>('position_s') ?? 0;
    return Book(
      id: r.read<String>('id'),
      title: r.read<String>('title'),
      author: r.readNullable<String>('author_display'),
      hasCover: r.read<bool>('has_cover'),
      version: r.read<int>('updated_at'),
      progress: dur > 0 ? (pos / dur).clamp(0.0, 1.0) : 0.0,
      finished: r.readNullable<bool>('is_finished') ?? false,
      downloaded: r.readNullable<String>('dl_status') == 'complete',
    );
  }

  /// Streams server collections and user playlists, hiding internal sync lists.
  Stream<List<ShelfRow>> shelvesList() => _tracked(
    (db.select(db.shelf)
          ..where(
            (s) =>
                s.name.isNotIn(const [
                  'Audiobooks Profile',
                  'Audiobooks Notes',
                ]),
          )
          ..orderBy([
            (s) => OrderingTerm(expression: s.kind),
            (s) => OrderingTerm(expression: s.name),
          ]))
        .watch(),
  );

  /// Streams the books inside a specific collection or playlist.
  Stream<List<Book>> shelfBooks(String shelfId) => _tracked(
    db
        .customSelect(
          'SELECT i.id, i.title, i.author_display, i.has_cover, i.updated_at, '
          'i.duration_s, p.position_s, p.is_finished, d.status AS dl_status '
          'FROM shelf_item si '
          'JOIN item i ON i.id = si.item_id '
          'LEFT JOIN progress p ON p.item_id = i.id '
          'LEFT JOIN download d ON d.item_id = i.id '
          'WHERE si.shelf_id = ? AND i.removed_at IS NULL '
          'ORDER BY si.position ASC',
          variables: [Variable(shelfId)],
          readsFrom: {db.shelfItem, db.item, db.progress, db.download},
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              Book(
                id: r.read<String>('id'),
                title: r.read<String>('title'),
                author: r.readNullable<String>('author_display'),
                hasCover: r.read<bool>('has_cover'),
                version: r.read<int>('updated_at'),
                progress: r.read<double>('duration_s') > 0
                    ? ((r.readNullable<double>('position_s') ?? 0) /
                              r.read<double>('duration_s'))
                          .clamp(0.0, 1.0)
                    : 0.0,
                finished: r.readNullable<bool>('is_finished') ?? false,
                downloaded: r.readNullable<String>('dl_status') == 'complete',
              ),
          ],
        ),
  );

  /// Streams daily listening totals (YYYY-MM-DD -> seconds) for the heatmap.
  Stream<Map<String, double>> listeningDaysMap() => _tracked(
    db.select(db.listeningDay).watch().map(
          (rows) => {for (final r in rows) r.day: r.seconds},
        ),
  );
}

final queriesProvider = Provider<LibraryQueries?>(
  (ref) => ref.watch(sessionProvider)?.queries,
);

final shelvesListProvider = StreamProvider<List<ShelfRow>>(
  (ref) => ref.watch(queriesProvider)?.shelvesList() ?? const Stream.empty(),
);

final shelfBooksProvider = StreamProvider.autoDispose.family<List<Book>, String>(
  (ref, shelfId) =>
      ref.watch(queriesProvider)?.shelfBooks(shelfId) ?? const Stream.empty(),
);

final listeningDaysProvider = StreamProvider<Map<String, double>>(
  (ref) =>
      ref.watch(queriesProvider)?.listeningDaysMap() ?? const Stream.empty(),
);

final librariesProvider = StreamProvider<List<LibraryRow>>(
  (ref) => ref.watch(queriesProvider)?.libraries() ?? const Stream.empty(),
);

final libraryViewProvider = NotifierProvider<LibraryViewState, LibraryView>(
  LibraryViewState.new,
);

class LibraryViewState extends Notifier<LibraryView> {
  @override
  LibraryView build() {
    ref.watch(sessionProvider); // Start fresh for another account.
    return const LibraryView();
  }

  void change(LibraryView Function(LibraryView) f) => state = f(state);
  void open(String libraryId) => state = LibraryView(libraryId: libraryId);
}

final currentLibraryProvider = Provider<LibraryRow?>((ref) {
  final all = ref.watch(librariesProvider).value ?? const [];
  final id = ref.watch(libraryViewProvider.select((v) => v.libraryId));
  return all.where((l) => l.id == id).firstOrNull ?? all.firstOrNull;
});

final bookCountProvider = StreamProvider<int>((ref) {
  final library = ref.watch(currentLibraryProvider.select((l) => l?.id));
  final queries = ref.watch(queriesProvider);
  if (library == null || queries == null) return const Stream.empty();
  return queries.bookCount(library, ref.watch(libraryViewProvider));
});

/// Only the pages on screen are loaded and kept up to date.
final bookPageProvider = StreamProvider.autoDispose.family<List<Book>, int>((
  ref,
  page,
) {
  final library = ref.watch(currentLibraryProvider.select((l) => l?.id));
  final queries = ref.watch(queriesProvider);
  if (library == null || queries == null) return const Stream.empty();
  return queries.bookPage(library, ref.watch(libraryViewProvider), page);
});

final genresProvider = FutureProvider.autoDispose<List<(String, int)>>((
  ref,
) async {
  final library = ref.watch(currentLibraryProvider.select((l) => l?.id));
  final queries = ref.watch(queriesProvider);
  if (library == null || queries == null) return const [];
  return queries.genres(library);
});

/// A series or author entry shown in Library browse mode.
@immutable
class LibraryGroup {
  const LibraryGroup({
    required this.name,
    required this.count,
    required this.sampleItemId,
    required this.sampleVersion,
    required this.sampleHasCover,
  });

  final String name;
  final int count;
  final String sampleItemId;
  final int sampleVersion;
  final bool sampleHasCover;
}

extension LibraryGroupQueries on LibraryQueries {
  Stream<List<LibraryGroup>> seriesGroups(String libraryId, String search) {
    final q = search.trim().toLowerCase();
    return live({db.item, db.itemSeries, db.series}, () async {
      final rows = await db
          .customSelect(
            'SELECT s.name, COUNT(DISTINCT i.id) AS n, '
            'i.id AS sample_id, i.updated_at AS sample_ver, '
            'i.has_cover AS sample_cover '
            'FROM series s '
            'JOIN item_series x ON x.series_id = s.id '
            'JOIN item i ON i.id = x.item_id '
            'WHERE i.library_id = ? AND i.removed_at IS NULL '
            'AND i.num_tracks > 0 '
            'GROUP BY s.id, s.name '
            'ORDER BY s.name COLLATE NOCASE',
            variables: [Variable(libraryId)],
          )
          .get();
      return [
        for (final r in rows)
          if (q.isEmpty || r.read<String>('name').toLowerCase().contains(q))
            LibraryGroup(
              name: r.read<String>('name'),
              count: r.read<int>('n'),
              sampleItemId: r.read<String>('sample_id'),
              sampleVersion: r.read<int>('sample_ver'),
              sampleHasCover: r.read<bool>('sample_cover'),
            ),
      ];
    });
  }

  Stream<List<LibraryGroup>> authorGroups(String libraryId, String search) {
    final q = search.trim().toLowerCase();
    return live({db.item, db.itemAuthor, db.author}, () async {
      final rows = await db
          .customSelect(
            'SELECT a.name, COUNT(DISTINCT i.id) AS n, '
            'i.id AS sample_id, i.updated_at AS sample_ver, '
            'i.has_cover AS sample_cover '
            'FROM author a '
            'JOIN item_author x ON x.author_id = a.id '
            'JOIN item i ON i.id = x.item_id '
            'WHERE i.library_id = ? AND i.removed_at IS NULL '
            'AND i.num_tracks > 0 '
            'GROUP BY a.id, a.name '
            'ORDER BY a.name COLLATE NOCASE',
            variables: [Variable(libraryId)],
          )
          .get();
      return [
        for (final r in rows)
          if (q.isEmpty || r.read<String>('name').toLowerCase().contains(q))
            LibraryGroup(
              name: r.read<String>('name'),
              count: r.read<int>('n'),
              sampleItemId: r.read<String>('sample_id'),
              sampleVersion: r.read<int>('sample_ver'),
              sampleHasCover: r.read<bool>('sample_cover'),
            ),
      ];
    });
  }
}

final seriesGroupsProvider = StreamProvider.autoDispose<List<LibraryGroup>>((
  ref,
) {
  final library = ref.watch(currentLibraryProvider.select((l) => l?.id));
  final queries = ref.watch(queriesProvider);
  final search = ref.watch(libraryViewProvider.select((v) => v.search));
  if (library == null || queries == null) return const Stream.empty();
  return queries.seriesGroups(library, search);
});

final authorGroupsProvider = StreamProvider.autoDispose<List<LibraryGroup>>((
  ref,
) {
  final library = ref.watch(currentLibraryProvider.select((l) => l?.id));
  final queries = ref.watch(queriesProvider);
  final search = ref.watch(libraryViewProvider.select((v) => v.search));
  if (library == null || queries == null) return const Stream.empty();
  return queries.authorGroups(library, search);
});
