import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/abs_client.dart' show Json;
import '../../core/api/http.dart';
import '../../sync/progress_store.dart';
import '../library/library_queries.dart';

/// The lists that Audible shows to everyone, for its US store.
enum AudibleList {
  mostListened('Most listened', ranked: true, byGenre: true),
  bestselling('Bestselling', ranked: true, byGenre: true),
  newReleases('New releases'),
  bestOfYear('Best of the year');

  const AudibleList(this.label, {this.ranked = false, this.byGenre = false});
  final String label;

  /// The order means something.
  final bool ranked;
  final bool byGenre;
}

enum AudibleGenre {
  arts('Arts & Entertainment', 'arts-entertainment', '18571910011'),
  biographies('Biographies & Memoirs', 'biographies-memoirs', '18571951011'),
  business('Business & Careers', 'business-careers', '18572029011'),
  children("Children's", 'childrens-audiobooks', '18572091011'),
  comedy('Comedy & Humor', 'comedy-humor', '24427740011'),
  health('Health & Wellness', 'health-wellness', '18573370011'),
  history('History', 'history', '18573518011'),
  fiction('Literature & Fiction', 'literature-fiction', '18574426011'),
  mystery(
    'Mystery, Thriller & Suspense',
    'mystery-thriller-suspense',
    '18574597011',
  ),
  romance('Romance', 'romance', '18580518011'),
  science('Science & Engineering', 'science-engineering', '18580540011'),
  sciFi('Science Fiction & Fantasy', 'science-fiction-fantasy', '18580606011'),
  teen('Teen & Young Adult', 'teen-young-adult', '18580715011');

  const AudibleGenre(this.label, this._name, this._id);
  final String label, _name, _id;
}

@immutable
class ChartBook {
  const ChartBook({
    required this.asin,
    required this.place,
    required this.title,
    required this.authors,
    this.subtitle,
    this.narrators = const [],
    this.cover,
    this.summary = '',
    this.minutes = 0,
    this.rating,
    this.ratings = 0,
    this.released,
  });

  /// From an entry of Audible's catalog. Null if it is no book to show.
  static ChartBook? parse(Json j, int place) {
    List<String> names(Object? list) => [
      for (final n in list is List ? list : const [])
        if (n case {'name': final String name}) name,
    ];
    final stars = switch (j['rating']) {
      {'overall_distribution': final Map m} => m,
      _ => const {},
    };
    if (j case {'asin': final String asin, 'title': final String title}) {
      return ChartBook(
        asin: asin,
        place: place,
        title: title,
        subtitle: j['subtitle'] as String?,
        authors: names(j['authors']),
        narrators: names(j['narrators']),
        cover: switch (j['product_images']) {
          {'500': final String link} => link,
          _ => null,
        },
        summary: '${j['merchandising_summary'] ?? ''}'
            .replaceAll(RegExp('<[^>]*>'), ' ')
            .replaceAll('&amp;', '&')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim(),
        minutes: (j['runtime_length_min'] as num?)?.toInt() ?? 0,
        rating: (stars['average_rating'] as num?)?.toDouble(),
        ratings: (stars['num_ratings'] as num?)?.toInt() ?? 0,
        released: DateTime.tryParse('${j['release_date']}'),
      );
    }
    return null;
  }

  final String asin, title;

  /// Its position in the list, from 1.
  final int place;
  final String? subtitle, cover;
  final List<String> authors, narrators;
  final String summary;
  final int minutes, ratings;
  final double? rating;
  final DateTime? released;

  String get link => 'https://www.audible.com/pd/$asin';
}

@immutable
class Chart {
  const Chart(this.books, this.fetchedAt);
  final List<ChartBook> books;
  final DateTime fetchedAt;
}

class ChartException implements Exception {
  const ChartException();
}

/// Reads the lists from Audible's public pages. Only their order comes from the
/// page; the books come from the catalog that Audiobookshelf also uses.
///
/// Neither is an official service for apps, so either may change one day.
/// Nothing about the user or the library is sent.
class AudibleCharts {
  AudibleCharts({Uri? site, Uri? catalog, Dio? dio})
    : _site = site ?? Uri.parse('https://www.audible.com'),
      _catalog = catalog ?? Uri.parse('https://api.audible.com'),
      _dio = dio ?? createDio();

  /// Audible updates its lists once a day.
  static const fresh = Duration(hours: 6);
  static const _most = 30;

  final Uri _site, _catalog;

  /// Not the one of the server: its sign-in must not go to other sites.
  final Dio _dio;

  static String _path(AudibleList list, AudibleGenre? genre) {
    final end = genre == null ? null : '${genre._name}-audiobooks/${genre._id}';
    return switch (list) {
      AudibleList.mostListened => '/charts/${end ?? 'most-listened'}',
      AudibleList.bestselling => '/charts/best${end == null ? '' : '/$end'}',
      AudibleList.newReleases => '/newreleases',
      AudibleList.bestOfYear => '/ep/best-of-the-year',
    };
  }

  /// Returns the cached copy in [store] without hitting the network.
  Future<Chart?> getCached(
    ProgressStore store,
    AudibleList list, {
    AudibleGenre? genre,
  }) async {
    final key = 'audible_${list.name}_${genre?.name ?? 'all'}';
    return _read(await store.setting(key));
  }

  /// The copy in [store] while it is fresh, or if Audible cannot be reached.
  Future<Chart> get(
    ProgressStore store,
    AudibleList list, {
    AudibleGenre? genre,
    DateTime? now,
    bool Function()? stopped,
  }) async {
    final at = now ?? DateTime.now();
    final key = 'audible_${list.name}_${genre?.name ?? 'all'}';
    final saved = _read(await store.setting(key));
    if (saved != null) {
      final age = at.difference(saved.fetchedAt);
      if (!age.isNegative && age < fresh) return saved;
    }
    try {
      final entries = await _fetch(_path(list, genre));
      final chart = Chart(_books(entries), at);
      if (chart.books.isEmpty) throw const ChartException();
      if (stopped?.call() ?? false) return chart;
      await store.saveSetting(
        key,
        jsonEncode({'at': at.millisecondsSinceEpoch, 'books': entries}),
      );
      return chart;
    } on ChartException catch (_) {
      if (saved != null) return saved;
      rethrow;
    }
  }

  static List<ChartBook> _books(List<Object?> entries) => [
    for (final (i, e) in entries.indexed)
      if (e is Json) ?ChartBook.parse(e, i + 1),
  ];

  static Chart? _read(String? text) {
    if (text == null) return null;
    try {
      final j = jsonDecode(text) as Json;
      return Chart(
        _books(j['books'] as List),
        DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      );
    } catch (_) {
      return null; // Written by another version. It is fetched again.
    }
  }

  /// One entry per place. Null for what the catalog does not know.
  Future<List<Object?>> _fetch(String path) async {
    try {
      final page = await _dio.getUri<String>(
        _site.replace(path: path),
        options: Options(responseType: ResponseType.plain),
      );
      final asins = {
        for (final m in RegExp(
          r'/pd/[^"?/]+/([A-Z0-9]{10})\b',
        ).allMatches(page.data ?? ''))
          m[1]!,
      }.take(_most).toList();
      if (asins.isEmpty) throw const ChartException();
      final found = await _dio.getUri<Object?>(
        _catalog.replace(
          path: '/1.0/catalog/products',
          queryParameters: {
            'asins': asins.join(','),
            'response_groups':
                'contributors,product_desc,product_attrs,media,rating',
            'image_sizes': '500',
          },
        ),
      );
      final products = switch (found.data) {
        {'products': final List list} => list.whereType<Json>(),
        _ => throw const ChartException(),
      };
      // Only what is shown, so the copy stays small.
      const wanted = [
        'asin',
        'title',
        'subtitle',
        'authors',
        'narrators',
        'product_images',
        'merchandising_summary',
        'runtime_length_min',
        'release_date',
      ];
      final byAsin = {
        for (final p in products)
          p['asin']: <String, dynamic>{
            for (final k in wanted) k: ?p[k],
            if (p['rating'] case {'overall_distribution': final Map m})
              'rating': {
                'overall_distribution': {
                  'average_rating': m['average_rating'],
                  'num_ratings': m['num_ratings'],
                },
              },
          },
      };
      return [for (final a in asins) byAsin[a]];
    } on DioException catch (_) {
      throw const ChartException();
    }
  }

  void close() => _dio.close(force: true);
}

/// Replaced in tests.
final audibleChartsProvider = Provider<AudibleCharts>((ref) {
  final charts = AudibleCharts();
  ref.onDispose(charts.close);
  return charts;
});

extension ChartMatches on LibraryQueries {
  /// The books of a list that are in the library, by their [ChartBook.asin].
  ///
  /// Many files have no Audible number or that of another edition, so the same
  /// title by the same author counts as well.
  Future<Map<String, String>> inLibrary(List<ChartBook> books) async {
    if (books.isEmpty) return const {};
    final marks = List.filled(books.length, '?').join(', ');
    final rows = await db
        .customSelect(
          'SELECT i.id, i.asin, i.title, i.author_display FROM item i '
          'WHERE i.removed_at IS NULL AND i.num_tracks > 0 '
          'AND (i.asin IN ($marks) OR i.title COLLATE NOCASE IN ($marks))',
          variables: [
            for (final b in books) Variable(b.asin),
            for (final b in books) Variable(b.title),
          ],
        )
        .get();
    final byAsin = <String, String>{};
    final byTitle = <String, List<(String id, String author)>>{};
    for (final r in rows) {
      final id = r.read<String>('id');
      if (r.read<String?>('asin') case final asin?) byAsin[asin] = id;
      (byTitle[r.read<String>('title').toLowerCase()] ??= []).add((
        id,
        (r.read<String?>('author_display') ?? '').toLowerCase(),
      ));
    }
    return {
      for (final b in books)
        b.asin:
            ?byAsin[b.asin] ??
            [
              for (final (id, author)
                  in byTitle[b.title.toLowerCase()] ??
                      const <(String, String)>[])
                if (b.authors.any((a) => author.contains(a.toLowerCase()))) id,
            ].firstOrNull,
    };
  }
}
