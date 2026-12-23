import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../sync/stats_sync.dart';
import '../library/library_queries.dart';

enum PersonalShelf {
  current('Current'),
  planned('Planned'),
  completed('Completed');

  const PersonalShelf(this.label);
  final String label;

  List<ShelfSort> get sorts => switch (this) {
    current => const [
      ShelfSort.recent,
      ShelfSort.title,
      ShelfSort.author,
      ShelfSort.leastLeft,
    ],
    planned => const [
      ShelfSort.own,
      ShelfSort.title,
      ShelfSort.author,
      ShelfSort.shortest,
    ],
    completed => const [
      ShelfSort.finished,
      ShelfSort.title,
      ShelfSort.author,
      ShelfSort.rating,
    ],
  };
}

enum ShelfSort {
  recent('Last played'),
  own('Your order'),
  finished('Last finished'),
  title('Title'),
  author('Author'),
  leastLeft('Least left'),
  shortest('Shortest first'),
  rating('Best rated');

  const ShelfSort(this.label);
  final String label;
}

/// A book on one of the shelves.
@immutable
class ShelfBook {
  const ShelfBook({
    required this.id,
    required this.libraryId,
    required this.title,
    required this.author,
    required this.searchText,
    required this.hasCover,
    required this.version,
    required this.duration,
    required this.position,
    required this.finishedAt,
    required this.rating,
    required this.note,
    required this.downloaded,
  });

  final String id, libraryId, title;
  final String? author;

  /// All words in lower case, each after a space.
  final String searchText;
  final bool hasCover;
  final int version;
  final double duration, position;
  final int? finishedAt, rating;
  final String? note;
  final bool downloaded;

  double get progress =>
      duration <= 0 ? 0 : (position / duration).clamp(0, 1).toDouble();
  double get left => duration - position;
}

List<String> _words(String text) => [
  for (final m in RegExp(
    r'[\p{L}\p{N}\p{M}]+',
    unicode: true,
  ).allMatches(text.toLowerCase()))
    m[0]!,
];

/// The books of [all] that match, sorted. As in the library search, every word
/// may be unfinished. [all] is in the shelf's own order.
List<ShelfBook> arrange(List<ShelfBook> all, String search, ShelfSort sort) {
  final words = _words(search);
  final found = [
    for (final b in all)
      if (words.every((w) => b.searchText.contains(' $w'))) b,
  ];
  int text(String? a, String? b) => (a ?? '\u{FFFF}').toLowerCase().compareTo(
    (b ?? '\u{FFFF}').toLowerCase(),
  );
  int byTitle(ShelfBook a, ShelfBook b) => text(a.title, b.title);
  final int Function(ShelfBook, ShelfBook)? compare = switch (sort) {
    ShelfSort.recent || ShelfSort.own || ShelfSort.finished => null,
    ShelfSort.title => byTitle,
    ShelfSort.author => (a, b) => text(a.author, b.author),
    ShelfSort.leastLeft => (a, b) => a.left.compareTo(b.left),
    ShelfSort.shortest => (a, b) => a.duration.compareTo(b.duration),
    ShelfSort.rating => (a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0),
  };
  if (compare == null) return found;
  return found..sort(
    (a, b) => switch (compare(a, b)) {
      0 => byTitle(a, b),
      final n => n,
    },
  );
}

@immutable
class ListeningStats {
  const ListeningStats({
    required this.total,
    required this.streak,
    required this.completed,
    required this.week,
    required this.overdue,
  });

  final double total;
  final int streak, completed;

  /// Seconds listened on each of the last seven days, today last.
  final List<(DateTime, double)> week;

  /// Listening has been waiting for more than a day to be sent.
  final bool overdue;
}

String dayKey(DateTime d) =>
    '${'${d.year}'.padLeft(4, '0')}-${'${d.month}'.padLeft(2, '0')}'
    '-${'${d.day}'.padLeft(2, '0')}';

/// Days in a row with listening. Today only counts once there is some, so a
/// streak does not look broken in the morning.
int streakOf(Map<String, double> days, DateTime today) {
  bool heard(DateTime d) => (days[dayKey(d)] ?? 0) > 0;
  DateTime before(DateTime d) => DateTime(d.year, d.month, d.day - 1);
  var day = heard(today) ? today : before(today);
  var n = 0;
  while (heard(day)) {
    n++;
    day = before(day);
  }
  return n;
}

extension ProfileQueries on LibraryQueries {
  Stream<List<ShelfBook>> shelf(PersonalShelf shelf, {int? limit}) {
    final from = switch (shelf) {
      PersonalShelf.current =>
        'FROM progress p JOIN item i ON i.id = p.item_id '
            'WHERE p.is_finished = 0 AND p.hidden = 0 AND p.position_s > 0 '
            'AND (i.removed_at IS NULL OR $_downloaded) '
            'AND i.num_tracks > 0 ORDER BY p.updated_at DESC',
      PersonalShelf.planned =>
        'FROM planned s JOIN item i ON i.id = s.item_id '
            'LEFT JOIN library l ON l.id = s.library_id '
            'LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE i.removed_at IS NULL '
            'ORDER BY l.display_order, l.name, s.library_id, s.position',
      // Books deleted from the server since then were still finished.
      PersonalShelf.completed =>
        'FROM progress p JOIN item i ON i.id = p.item_id '
            'WHERE p.is_finished = 1 AND i.num_tracks > 0 '
            'ORDER BY p.finished_at DESC',
    };
    // The note is looked up apart, so the order of the joins stays simple.
    return live(
      {
        db.item,
        db.progress,
        db.download,
        if (shelf == PersonalShelf.planned) ...{db.planned, db.library},
        if (shelf == PersonalShelf.completed) db.itemNote,
      },
      () async => [
        for (final r
            in await db
                .customSelect(
                  'SELECT i.id, i.library_id, i.title, i.author_display, '
                  'i.narrator_display, i.series_display, i.has_cover, '
                  'i.updated_at, i.duration_s, p.position_s, p.finished_at, '
                  '$_downloaded AS downloaded, '
                  '(SELECT rating FROM item_note n WHERE n.item_id = i.id) '
                  'AS rating, '
                  '(SELECT note FROM item_note n WHERE n.item_id = i.id) '
                  'AS note $from${limit == null ? '' : ' LIMIT $limit'}',
                )
                .get())
          ShelfBook(
            id: r.read('id'),
            libraryId: r.read('library_id'),
            title: r.read('title'),
            author: r.read('author_display'),
            searchText: _words(
              [
                for (final c in const [
                  'title',
                  'author_display',
                  'narrator_display',
                  'series_display',
                ])
                  ?r.read<String?>(c),
              ].join(' '),
            ).map((w) => ' $w').join(),
            hasCover: r.read('has_cover'),
            version: r.read('updated_at'),
            duration: r.read('duration_s'),
            position: r.read<double?>('position_s') ?? 0,
            finishedAt: r.read('finished_at'),
            rating: r.read('rating'),
            note: r.read('note'),
            downloaded: r.read('downloaded'),
          ),
      ],
    );
  }

  static const _downloaded =
      'EXISTS (SELECT 1 FROM download d WHERE d.item_id = i.id '
      "AND d.status = 'complete')";

  Stream<bool> isPlanned(String itemId) => live(
    {db.planned},
    () async =>
        await (db.select(
          db.planned,
        )..where((p) => p.itemId.equals(itemId))).getSingleOrNull() !=
        null,
  );

  /// The server's figures, with the listening it cannot have counted yet.
  /// [now] gives the server's time.
  Stream<ListeningStats> stats(int Function() now) => live(
    {db.listeningDay, db.listeningSession, db.progress, db.item},
    () async {
      Future<num?> setting(String key) async => num.tryParse(
        (await (db.select(
              db.kv,
            )..where((k) => k.key.equals(key))).getSingleOrNull())?.value ??
            '',
      );
      final days = {
        for (final d in await db.select(db.listeningDay).get())
          d.day: d.seconds,
      };
      var total = (await setting(StatsSync.totalKey) ?? 0).toDouble();
      final asked = (await setting(StatsSync.askedKey) ?? 0).toInt();
      final sessions = await db
          .customSelect(
            'SELECT updated_at, listened_s FROM listening_session '
            'WHERE (synced_at IS NULL OR started_at > ?) AND listened_s > 0',
            variables: [Variable(asked)],
          )
          .get();
      for (final s in sessions) {
        final seconds = s.read<double>('listened_s');
        final day = dayKey(
          DateTime.fromMillisecondsSinceEpoch(s.read<int>('updated_at')),
        );
        days[day] = (days[day] ?? 0) + seconds;
        total += seconds;
      }
      final counts = await db
          .customSelect(
            'SELECT (SELECT COUNT(*) FROM progress p JOIN item i '
            'ON i.id = p.item_id WHERE p.is_finished = 1 '
            'AND i.num_tracks > 0) AS completed, '
            '(SELECT COUNT(*) FROM listening_session WHERE last_error IS NULL '
            'AND (synced_at IS NULL OR synced_at < updated_at) '
            'AND updated_at < ?) AS overdue',
            variables: [
              Variable(now() - const Duration(days: 1).inMilliseconds),
            ],
          )
          .getSingle();
      final time = DateTime.fromMillisecondsSinceEpoch(now());
      final today = DateTime(time.year, time.month, time.day);
      return ListeningStats(
        total: total,
        streak: streakOf(days, today),
        completed: counts.read('completed'),
        overdue: counts.read<int>('overdue') > 0,
        week: [
          for (var i = 6; i >= 0; i--)
            if (DateTime(today.year, today.month, today.day - i) case final d)
              (d, days[dayKey(d)] ?? 0),
        ],
      );
    },
  );
}

final shelfProvider = StreamProvider.family<List<ShelfBook>, PersonalShelf>(
  (ref, shelf) =>
      ref.watch(queriesProvider)?.shelf(shelf) ?? const Stream.empty(),
);

final isPlannedProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, id) =>
      ref.watch(queriesProvider)?.isPlanned(id) ?? const Stream.empty(),
);

/// Ratings and notes. They stay on this device: the server has no place for
/// them.
class NotesStore {
  NotesStore(this.db);
  final AppDatabase db;

  Future<void> save(String itemId, {int? rating, String? note}) async {
    final text = note?.trim() ?? '';
    if (rating == null && text.isEmpty) {
      await (db.delete(
        db.itemNote,
      )..where((n) => n.itemId.equals(itemId))).go();
      return;
    }
    await db
        .into(db.itemNote)
        .insertOnConflictUpdate(
          ItemNoteCompanion.insert(
            itemId: itemId,
            rating: Value(rating),
            note: Value(text.isEmpty ? null : text),
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }
}

/// A table of [books] for a spreadsheet.
String notesCsv(List<ShelfBook> books) {
  String cell(Object? v) => '"${'${v ?? ''}'.replaceAll('"', '""')}"';
  return [
    'Title,Author,Finished,Rating,Note',
    for (final b in books)
      if (b.rating != null || b.note != null)
        [
          b.title,
          b.author,
          b.finishedAt == null
              ? null
              : dayKey(DateTime.fromMillisecondsSinceEpoch(b.finishedAt!)),
          b.rating,
          b.note,
        ].map(cell).join(','),
  ].join('\r\n');
}
