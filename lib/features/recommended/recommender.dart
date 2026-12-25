import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../library/library_queries.dart';

/// Books suggested for the same reason, best first.
@immutable
class Suggestions {
  const Suggestions(this.reason, this.books);
  final String reason;
  final List<Book> books;
}

@immutable
class Recommendations {
  const Recommendations({required this.hasHistory, required this.groups});

  /// False until something was listened to.
  final bool hasHistory;
  final List<Suggestions> groups;
}

/// Unread books recommended based on one recently finished audiobook.
@immutable
class BecauseYouRead {
  const BecauseYouRead({
    required this.seedId,
    required this.seedTitle,
    required this.books,
  });

  final String seedId;
  final String seedTitle;

  /// Each book paired with a short human-readable reason (e.g. 'Next in series').
  final List<(Book, String)> books;
}

/// A volume of a series. A box set covers several numbers.
typedef Volume = ({String series, double first, double last});

/// Reads "Dune #2, Other Series #1-3".
List<Volume> volumesOf(String? display) => [
  for (final m in RegExp(
    r'(?:^|, )(.+?) #(\d+(?:\.\d+)?)(?:\s*-\s*(\d+(?:\.\d+)?))?[^,]*(?=, |$)',
  ).allMatches(display ?? ''))
    (
      series: m[1]!.toLowerCase(),
      first: double.parse(m[2]!),
      last: double.parse(m[3] ?? m[2]!),
    ),
];

/// The people in "A, B", without those that say nothing.
List<String> namesOf(String? display) => [
  for (final name in (display ?? '').split(', '))
    if (!_noName.hasMatch(name.trim())) name.trim(),
];

final _noName = RegExp(
  r'^(.{0,3}|ph\.?d\.?|various|various (authors|narrators|artists)|full cast|'
  r'a full cast|unknown|unknown (author|narrator|artist)|anonymous|'
  r'virtual voice|n/a)$',
  caseSensitive: false,
);

/// The same for different editions of a book.
String _work(String title, String? author) {
  String plain(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
  final name = title.replaceAll(
    RegExp(r'\(.*?\)|\[.*?\]|\bunabridged\b', caseSensitive: false),
    '',
  );
  return '${plain(name.trim().isEmpty ? title : name)}|'
      '${plain(namesOf(author).firstOrNull ?? '')}';
}

/// "English", "eng" and "en-GB" are the same language.
String? _language(String? value) {
  final v = value?.trim().toLowerCase() ?? '';
  if (v.length < 2) return null;
  const others = {
    'german': 'de',
    'deutsch': 'de',
    'ger': 'de',
    'spanish': 'es',
    'spa': 'es',
    'español': 'es',
    'dutch': 'nl',
    'dut': 'nl',
    'swedish': 'sv',
    'swe': 'sv',
    'polish': 'pl',
    'pol': 'pl',
    'portuguese': 'pt',
    'por': 'pt',
    'chinese': 'zh',
    'chi': 'zh',
  };
  return others[v] ?? v.substring(0, 2);
}

/// How much a book says about someone's taste. Below zero is dislike.
double interest({
  required bool finished,
  required double fraction,
  required int? rating,
  required Duration age,
}) {
  final liked = switch (rating) {
    1 => -1.0,
    2 => -0.5,
    3 => 0.6,
    4 => 1.3,
    5 => 2.0,
    _ when finished => 1.0,
    // Tried and left behind: no sign of liking it.
    _ when fraction < 0.1 && age.inDays > 60 => 0.0,
    _ => 0.3 + 0.7 * fraction,
  };
  // Taste changes, so a year halves it, but never below a quarter.
  return liked * math.max(0.25, math.pow(0.5, math.max(0, age.inDays) / 365));
}

class _Heard {
  _Heard(QueryRow r, int now)
    : id = r.read('id'),
      title = r.read('title'),
      work = _work(r.read('title'), r.read('author_display')),
      authors = namesOf(r.read('author_display')),
      narrators = namesOf(r.read('narrator_display')),
      volumes = volumesOf(r.read('series_display')),
      language = _language(r.read('language')),
      genres = _genres(r),
      finished = r.read('is_finished'),
      rating = r.read('rating'),
      fraction = r.read<double>('duration_s') <= 0
          ? 0
          : (r.read<double>('position_s') / r.read<double>('duration_s'))
                .clamp(0, 1)
                .toDouble(),
      age = Duration(milliseconds: now - r.read<int>('heard_at'));

  final String id, title, work;
  final List<String> authors, narrators, genres;
  final List<Volume> volumes;
  final String? language;
  final bool finished;
  final int? rating;
  final double fraction;
  final Duration age;

  late final double weight = interest(
    finished: finished,
    fraction: fraction,
    rating: rating,
    age: age,
  );
}

class _Candidate {
  _Candidate(QueryRow r, this.book)
    : work = _work(book.title, book.author),
      authors = namesOf(book.author),
      narrators = namesOf(r.read('narrator_display')),
      volumes = volumesOf(r.read('series_display')),
      language = _language(r.read('language')),
      genres = _genres(r);

  final Book book;
  final String work;
  final List<String> authors, narrators, genres;
  final List<Volume> volumes;
  final String? language;

  double author = 0, narrator = 0, genre = 0, score = 0;
  String? bestGenre;
}

List<String> _genres(QueryRow r) =>
    r.read<String?>('genres')?.split('\u{1F}') ?? const [];

const _genreList =
    '(SELECT group_concat(g.value, char(31)) FROM item_facet g '
    "WHERE g.item_id = i.id AND g.kind = 'genre') AS genres";

/// Likes and dislikes for authors, narrators or genres.
class _Taste {
  final _sum = <String, double>{};
  final _name = <String, String>{};

  void add(String name, double weight) {
    final key = name.toLowerCase();
    _name.putIfAbsent(key, () => name);
    _sum[key] = (_sum[key] ?? 0) + weight;
  }

  /// From -1 to 1, where 1 is the favourite.
  double of(String name) {
    final most = _sum.values.fold(0.0, math.max);
    final value = _sum[name.toLowerCase()] ?? 0;
    return most <= 0 ? math.min(0, value) : (value / most).clamp(-1, 1);
  }

  void scale(String name, double by) =>
      _sum.update(name.toLowerCase(), (v) => v * by);

  void drop(String name) => _sum.remove(name.toLowerCase());

  List<String> best(int count) {
    final liked = [
      for (final e in _sum.entries)
        if (e.value > 0) e,
    ]..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in liked.take(count)) _name[e.key]!];
  }
}

extension Recommender on LibraryQueries {
  /// Suggestions from the libraries here, for what was listened to so far.
  ///
  /// While a book plays its progress changes all the time, so the work is only
  /// done again once that says something new. [now] gives the server's time.
  Stream<Recommendations> recommendations(int Function() now) {
    String? last;
    late Recommendations result;
    return live(
      {db.progress, db.itemNote, db.planned, db.library, db.download},
      () async {
        final at = now();
        final heard = [
          for (final r
              in await db
                  .customSelect(
                    'SELECT i.id, i.title, i.author_display, '
                    'i.narrator_display, i.series_display, i.language, '
                    'i.duration_s, p.position_s, p.is_finished, '
                    'COALESCE(p.finished_at, p.updated_at) AS heard_at, '
                    'n.rating, $_genreList '
                    'FROM progress p JOIN item i ON i.id = p.item_id '
                    'LEFT JOIN item_note n ON n.item_id = i.id '
                    'WHERE p.is_finished = 1 OR p.position_s > 0 '
                    'ORDER BY p.updated_at DESC LIMIT 1000',
                  )
                  .get())
            _Heard(r, at),
        ];
        final day = at ~/ const Duration(days: 1).inMilliseconds;
        final others = await db
            .customSelect(
              'SELECT (SELECT group_concat(item_id) FROM planned) AS a, '
              "(SELECT group_concat(item_id) FROM download WHERE status = 'complete') AS b, "
              '(SELECT group_concat(last_crawl_at) FROM library) AS c',
            )
            .getSingle();
        final books = [
          for (final h in heard)
            '${h.id} ${h.finished} ${h.rating} ${(h.fraction * 10).floor()} '
                '${h.genres.length}',
        ]..sort();
        final state = '$day ${others.data.values.toList()} $books';
        if (state == last) return result;
        result = heard.isEmpty
            ? const Recommendations(hasHistory: false, groups: [])
            : Recommendations(
                hasHistory: true,
                groups: await _suggest(heard, day),
              );
        last = state;
        return result;
      },
    );
  }

  /// Recommends unread books based on the most recently finished well-rated
  /// audiobook that has matches in the library.
  Stream<BecauseYouRead?> becauseYouRead(
    int Function() now, {
    int limit = 12,
  }) {
    String? last;
    BecauseYouRead? result;
    return live(
      {db.progress, db.itemNote, db.planned, db.library, db.download},
      () async {
        final at = now();
        final day = at ~/ const Duration(days: 1).inMilliseconds;
        final finishedRows = await db
            .customSelect(
              'SELECT i.id, i.title, i.author_display, '
              'i.narrator_display, i.series_display, i.language, '
              'i.duration_s, p.position_s, p.is_finished, '
              'COALESCE(p.finished_at, p.updated_at) AS heard_at, '
              'n.rating, $_genreList '
              'FROM progress p JOIN item i ON i.id = p.item_id '
              'LEFT JOIN item_note n ON n.item_id = i.id '
              'WHERE p.is_finished = 1 AND i.removed_at IS NULL '
              'AND i.num_tracks > 0 AND (n.rating IS NULL OR n.rating >= 3) '
              'ORDER BY COALESCE(p.finished_at, p.updated_at) DESC LIMIT 10',
            )
            .get();
        if (finishedRows.isEmpty) {
          last = null;
          return result = null;
        }
        final others = await db
            .customSelect(
              'SELECT (SELECT group_concat(item_id) FROM planned) AS a, '
              "(SELECT group_concat(item_id) FROM download WHERE status = 'complete') AS b, "
              '(SELECT group_concat(last_crawl_at) FROM library) AS c, '
              '(SELECT COUNT(*) FROM progress WHERE is_finished = 1 OR position_s > 0) AS d, '
              "(SELECT group_concat(item_id || ':' || COALESCE(rating, '')) FROM item_note) AS e",
            )
            .getSingle();
        final seeds = [for (final r in finishedRows) _Heard(r, at)];
        final seedSig = [
          for (final s in seeds) '${s.id}:${s.rating}:${s.genres.length}',
        ].join(',');
        final state = '$day $limit $seedSig ${others.data.values.toList()}';
        if (state == last) return result;

        final heardRows = await db
            .customSelect(
              'SELECT i.id, i.title, i.author_display, '
              'i.narrator_display, i.series_display, i.language, '
              'i.duration_s, p.position_s, p.is_finished, '
              'COALESCE(p.finished_at, p.updated_at) AS heard_at, '
              'n.rating, $_genreList '
              'FROM progress p JOIN item i ON i.id = p.item_id '
              'LEFT JOIN item_note n ON n.item_id = i.id '
              'WHERE p.is_finished = 1 OR p.position_s > 0 '
              'ORDER BY p.updated_at DESC LIMIT 1000',
            )
            .get();
        final heard = [for (final r in heardRows) _Heard(r, at)];
        final knownWorks = {for (final h in heard) h.work};
        final authorTaste = _Taste();
        for (final h in heard) {
          for (final a in h.authors) {
            authorTaste.add(a, h.weight);
          }
        }

        BecauseYouRead? found;
        for (final seed in seeds) {
          final picks = await _similarTo(
            seed,
            knownWorks: knownWorks,
            authorTaste: authorTaste,
            day: day,
            limit: limit,
          );
          if (picks.isNotEmpty) {
            found = BecauseYouRead(
              seedId: seed.id,
              seedTitle: seed.title,
              books: picks,
            );
            break;
          }
        }
        last = state;
        return result = found;
      },
    );
  }

  Future<List<(Book, String)>> _similarTo(
    _Heard seed, {
    required Set<String> knownWorks,
    required _Taste authorTaste,
    required int day,
    required int limit,
  }) async {
    final pks = <int>{};
    for (final v in seed.volumes) {
      pks.addAll(await _search(_phrase('series', v.series), 100));
    }
    for (final a in seed.authors) {
      pks.addAll(await _search(_phrase('authors', a), 100));
    }
    for (final n in seed.narrators) {
      pks.addAll(await _search(_phrase('narrators', n), 80));
    }
    for (final g in seed.genres.take(4)) {
      pks.addAll(await _inGenre(g, day, 200));
    }
    if (pks.isEmpty) return const [];

    final seedAuthors = {for (final a in seed.authors) a.toLowerCase()};
    final seedNarrators = {for (final n in seed.narrators) n.toLowerCase()};
    final seedGenres = {for (final g in seed.genres) g.toLowerCase(): g};
    final luck = math.Random(day ^ seed.id.hashCode);

    final scored = <(double, _Candidate, String)>[];
    for (final c in await _load(pks.toList())) {
      if (knownWorks.contains(c.work)) continue;
      if (c.authors.any((a) => authorTaste.of(a) < 0)) continue;

      final sameAuthor = c.authors.any(
        (a) => seedAuthors.contains(a.toLowerCase()),
      );
      final sameNarrator = c.narrators.any(
        (n) => seedNarrators.contains(n.toLowerCase()),
      );
      var sameSeries = false;
      var nextInSeries = false;
      var seriesDistance = double.infinity;
      for (final sv in seed.volumes) {
        for (final cv in c.volumes) {
          if (cv.series != sv.series) continue;
          if (seedAuthors.isNotEmpty && !sameAuthor) continue;
          sameSeries = true;
          if (cv.first > sv.last && (cv.first - sv.last) < seriesDistance) {
            nextInSeries = true;
            seriesDistance = cv.first - sv.last;
          }
        }
      }
      final sharedGenres = [
        for (final g in c.genres)
          if (seedGenres.containsKey(g.toLowerCase()))
            seedGenres[g.toLowerCase()]!,
      ];

      var score = 0.0;
      String? reason;
      if (nextInSeries) {
        score += 120 - math.min(seriesDistance, 20) * 0.5;
        reason = 'Next in series';
      } else if (sameSeries) {
        score += 80;
        reason = 'Same series';
      }
      if (sameAuthor) {
        score += 60;
        reason ??= 'Same author';
      }
      if (sameNarrator) {
        score += 40;
        reason ??= 'Same narrator';
      }
      if (sharedGenres.isNotEmpty) {
        score += 20 * math.min(sharedGenres.length, 3);
        reason ??= sharedGenres.first;
      }
      if (score <= 0 || reason == null) continue;

      if (!sameSeries &&
          c.volumes.isNotEmpty &&
          c.volumes.every((v) => v.first > 1)) {
        score *= 0.35;
      }
      if (seed.language != null &&
          c.language != null &&
          c.language != seed.language) {
        score *= 0.25;
      }
      score += 0.05 * luck.nextDouble();
      scored.add((score, c, reason));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));

    final taken = <String>{};
    final byAuthor = <String, int>{};
    final inSeries = <String>{};
    final out = <(Book, String)>[];
    for (final (_, c, reason) in scored) {
      if (out.length >= limit) break;
      final authorKey = c.authors.firstOrNull?.toLowerCase() ?? '';
      final seriesKey = c.volumes.firstOrNull?.series;
      if (taken.contains(c.work)) continue;
      if (reason != 'Next in series' &&
          seriesKey != null &&
          inSeries.contains(seriesKey)) {
        continue;
      }
      if (authorKey.isNotEmpty && (byAuthor[authorKey] ?? 0) >= 3) continue;
      taken.add(c.work);
      if (authorKey.isNotEmpty) {
        byAuthor[authorKey] = (byAuthor[authorKey] ?? 0) + 1;
      }
      if (seriesKey != null) inSeries.add(seriesKey);
      out.add((c.book, reason));
    }
    return out;
  }

  Future<List<Suggestions>> _suggest(List<_Heard> heard, int day) async {
    final authors = _Taste(), narrators = _Taste(), genres = _Taste();
    // The furthest volume heard of each series, and who wrote it.
    final series = <String, ({double last, double weight, Set<String> by})>{};
    final languages = <String>{};
    for (final h in heard) {
      for (final a in h.authors) {
        authors.add(a, h.weight);
      }
      for (final n in h.narrators) {
        narrators.add(n, h.weight);
      }
      for (final g in h.genres) {
        // Many genres on one book say less each.
        genres.add(g, h.weight / math.sqrt(h.genres.length));
      }
      for (final v in h.volumes) {
        final known = series[v.series];
        series[v.series] = (
          last: math.max(known?.last ?? 0, v.last),
          weight: (known?.weight ?? 0) + h.weight,
          by: {...?known?.by, for (final a in h.authors) a.toLowerCase()},
        );
      }
      if (h.weight > 0) languages.add(h.language ?? '');
    }
    languages.remove('');

    final total =
        (await db
                .customSelect(
                  'SELECT COUNT(*) AS n FROM item i '
                  'WHERE i.removed_at IS NULL AND i.num_tracks > 0',
                )
                .getSingle())
            .read<int>('n');
    // What most books have in common says nothing about taste.
    Future<void> weigh(
      _Taste taste,
      Future<int> Function(String name) count,
    ) async {
      final names = taste.best(25);
      for (final name in names) {
        final n = math.max(1, await count(name));
        final rare = total < 2 ? 0.0 : math.log(total / n) / math.log(total);
        rare <= 0.02 ? taste.drop(name) : taste.scale(name, rare);
      }
    }

    await weigh(narrators, (n) => _count(_phrase('narrators', n)));
    await weigh(
      genres,
      (g) async =>
          (await db
                  .customSelect(
                    'SELECT COUNT(*) AS n FROM item_facet '
                    "WHERE kind = 'genre' AND value = ?",
                    variables: [Variable(g)],
                  )
                  .getSingle())
              .read<int>('n'),
    );

    final liked = [
      for (final e in series.entries)
        if (e.value.weight > 0) e,
    ]..sort((a, b) => b.value.weight.compareTo(a.value.weight));
    final found = <int>{};
    for (final s in liked.take(20)) {
      found.addAll(await _search(_phrase('series', s.key), 200));
    }
    for (final a in authors.best(15)) {
      found.addAll(await _search(_phrase('authors', a), 150));
    }
    for (final n in narrators.best(8)) {
      found.addAll(await _search(_phrase('narrators', n), 80));
    }
    final favourites = genres.best(6);
    for (final g in favourites) {
      found.addAll(await _inGenre(g, day, 300));
    }

    final known = {for (final h in heard) h.work};
    final books = [
      for (final c in await _load(found.toList()))
        if (!known.contains(c.work) && !c.authors.any((a) => authors.of(a) < 0))
          c,
    ];
    final luck = math.Random(day);
    for (final c in books) {
      for (final a in c.authors) {
        c.author = math.max(c.author, authors.of(a));
      }
      for (final n in c.narrators) {
        c.narrator = math.max(c.narrator, narrators.of(n));
      }
      var best = 0.0;
      for (final g in c.genres) {
        final value = genres.of(g);
        c.genre += value / math.sqrt(c.genres.length);
        if (value > best && favourites.contains(g)) {
          best = value;
          c.bestGenre = g;
        }
      }
      // A little luck, so equal books take turns from day to day.
      c.score =
          2 * c.author +
          0.8 * c.narrator +
          1.2 * c.genre +
          0.1 * luck.nextDouble();
      // Starting in the middle of a series is no fun.
      if (c.volumes.isNotEmpty && c.volumes.every((v) => v.first > 1)) {
        c.score *= 0.25;
      }
      if (c.language != null &&
          languages.isNotEmpty &&
          !languages.contains(c.language)) {
        c.score *= 0.2;
      }
    }
    books.sort((a, b) => b.score.compareTo(a.score));

    final taken = <String>{};
    final groups = <Suggestions>[];
    void group(String reason, Iterable<_Candidate> from, {int perAuthor = 2}) {
      final by = <String, int>{}, inSeries = <String>{};
      final list = <Book>[];
      for (final c in from) {
        if (list.length == 24) break;
        final author = c.authors.firstOrNull?.toLowerCase() ?? '';
        final name = c.volumes.firstOrNull?.series;
        if (c.score <= 0 ||
            taken.contains(c.work) ||
            (by[author] ?? 0) >= perAuthor ||
            (name != null && inSeries.contains(name))) {
          continue;
        }
        taken.add(c.work);
        by[author] = (by[author] ?? 0) + 1;
        if (name != null) inSeries.add(name);
        list.add(c.book);
      }
      if (list.isNotEmpty) groups.add(Suggestions(reason, list));
    }

    // The next volume of each series, in the order of how much it was liked.
    final next = <_Candidate>[];
    for (final MapEntry(key: name, value: s) in liked) {
      _Candidate? best;
      var number = double.infinity;
      for (final c in books) {
        // Different series can share a name, so the author must fit too.
        if (s.by.isNotEmpty &&
            !c.authors.any((a) => s.by.contains(a.toLowerCase()))) {
          continue;
        }
        for (final v in c.volumes) {
          if (v.series == name && v.first > s.last && v.first < number) {
            best = c;
            number = v.first;
          }
        }
      }
      if (best != null) next.add(best);
    }
    // The volumes after the next one must not turn up elsewhere.
    bool later(_Candidate c) => c.volumes.any((v) => series[v.series] != null);
    group('Next in your series', next, perAuthor: 24);
    final rest = [
      for (final c in books)
        if (!later(c)) c,
    ];
    group(
      'More from authors you like',
      rest.where((c) => c.author > 0),
      perAuthor: 3,
    );
    for (final g in favourites.take(3)) {
      group(
        'Because you like $g',
        rest.where((c) => c.author <= 0 && c.bestGenre == g),
      );
    }
    group(
      'Read by narrators you like',
      rest.where((c) => c.author <= 0 && c.narrator > 0),
    );
    return groups;
  }

  static String? _phrase(String column, String text) {
    final words = RegExp(
      r'[\p{L}\p{N}\p{M}]+',
      unicode: true,
    ).allMatches(text).map((m) => m[0]);
    return words.isEmpty ? null : '$column : "${words.join(' ')}"';
  }

  Future<int> _count(String? match) async => match == null
      ? 0
      : (await db
                .customSelect(
                  'SELECT COUNT(*) AS n FROM item_fts WHERE item_fts MATCH ?',
                  variables: [Variable(match)],
                )
                .getSingle())
            .read<int>('n');

  Future<List<int>> _search(String? match, int limit) async => match == null
      ? const []
      : [
          for (final r
              in await db
                  .customSelect(
                    'SELECT rowid AS pk FROM item_fts '
                    'WHERE item_fts MATCH ? LIMIT ?',
                    variables: [Variable(match), Variable(limit)],
                  )
                  .get())
            r.read<int>('pk'),
        ];

  /// Some books of a genre, others each day. A genre can have tens of
  /// thousands, so they are not all looked at.
  Future<List<int>> _inGenre(String genre, int day, int limit) async {
    final from = math.Random(day)
        .nextInt(0x7fffffff)
        .toRadixString(16)
        .padLeft(8, '0');
    final found = <int>[];
    for (final where in ['>=', '<']) {
      if (found.length >= limit) break;
      final rows = await db
          .customSelect(
            'SELECT i.pk FROM item_facet f CROSS JOIN item i '
            "ON i.id = f.item_id WHERE f.kind = 'genre' AND f.value = ? "
            'AND f.item_id $where ? ORDER BY f.item_id LIMIT ?',
            variables: [
              Variable(genre),
              Variable(from),
              Variable(limit - found.length),
            ],
          )
          .get();
      found.addAll([for (final r in rows) r.read<int>('pk')]);
    }
    return found;
  }

  /// Those of [pks] that can be suggested.
  Future<List<_Candidate>> _load(List<int> pks) async {
    final found = <_Candidate>[];
    for (var n = 0; n < pks.length; n += 500) {
      final some = pks.sublist(n, math.min(n + 500, pks.length));
      final rows = await db
          .customSelect(
            '${LibraryQueries.bookColumns}, i.narrator_display, '
            'i.series_display, i.language, $_genreList '
            'FROM item i LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE i.pk IN (${some.join(', ')}) '
            'AND i.removed_at IS NULL AND i.num_tracks > 0 '
            'AND COALESCE(p.is_finished, 0) = 0 '
            'AND COALESCE(p.position_s, 0) = 0 '
            'AND NOT EXISTS (SELECT 1 FROM planned s WHERE s.item_id = i.id)',
          )
          .get();
      found.addAll([for (final r in rows) _Candidate(r, bookFrom(r))]);
    }
    return found;
  }
}
