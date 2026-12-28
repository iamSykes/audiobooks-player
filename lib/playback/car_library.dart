import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:path/path.dart' as p;

import '../downloads/download_manager.dart';
import '../features/library/library_queries.dart';
import '../features/profile/profile_queries.dart';
import '../features/recommended/recommender.dart';
import '../features/trending/audible_charts.dart';
import '../sync/progress_store.dart';

/// The books a car can show and find. The car draws them itself.
class CarLibrary {
  CarLibrary(this._queries, this._cover, {this._charts, this._progress});

  static const listening = 'listening',
      recommended = 'recommended',
      trending = 'trending',
      downloaded = 'downloaded',
      planned = 'planned',
      recent = 'recent';
  static const _package = 'dev.audiobooks.audiobooks';

  /// Nobody should scroll further than this while driving, and Android limits
  /// the size of a list.
  static const _most = 50;

  /// The car waits for the whole list, so a slow cover stays out of it.
  static const _coverWait = Duration(milliseconds: 1500);

  static const _style = 'android.media.browse.CONTENT_STYLE_PLAYABLE_HINT';
  static const _asList = 1;

  static const rootExtras = {
    'android.media.browse.CONTENT_STYLE_SUPPORTED': true,
    _style: _asList,
    'android.media.browse.SEARCH_SUPPORTED': true,
  };

  static final tabs = [
    _tab(listening, 'Listening', 'ic_playing', _asList),
    _tab(recommended, 'Recommended', 'ic_recommended', _asList),
    _tab(trending, 'Trending', 'ic_trending', _asList),
  ];

  static MediaItem _tab(String id, String title, String icon, int style) =>
      MediaItem(
        id: id,
        title: title,
        playable: false,
        artUri: Uri.parse('android.resource://$_package/drawable/$icon'),
        extras: {_style: style},
      );

  final LibraryQueries _queries;
  final Future<File?> Function(String itemId, int version) _cover;
  final AudibleCharts? _charts;
  final ProgressStore? _progress;

  Future<List<MediaItem>> books(String tab) async => switch (tab) {
    listening => _items([
      for (final b
          in await _queries.shelf(PersonalShelf.current, limit: _most).first)
        (b.id, b.title, b.author, b.hasCover, b.version, b.progress),
    ]),
    recommended => _recommended(),
    trending => _trending(),
    downloaded => _items(await _downloaded()),
    planned => _items([
      for (final b
          in await _queries.shelf(PersonalShelf.planned, limit: _most).first)
        (b.id, b.title, b.author, b.hasCover, b.version, b.progress),
    ]),
    recent => _items([
      for (final b in await _queries.recentlyAdded(_most).first)
        (
          b.id,
          b.title,
          b.author,
          b.hasCover,
          b.version,
          b.finished ? 1.0 : b.progress,
        ),
    ]),
    _ => const [],
  };

  Future<List<MediaItem>> _recommended() async {
    final recs = await _queries
        .recommendations(() => DateTime.now().millisecondsSinceEpoch)
        .first;
    final seen = <String>{};
    final entries = <_Entry>[];
    for (final group in recs.groups) {
      for (final b in group.books) {
        if (!seen.add(b.id)) continue;
        entries.add((
          b.id,
          b.title,
          b.author,
          b.hasCover,
          b.version,
          b.finished ? 1.0 : b.progress,
        ));
        if (entries.length >= _most) break;
      }
      if (entries.length >= _most) break;
    }
    return _items(entries);
  }

  Future<List<MediaItem>> _trending() async {
    final charts = _charts;
    final progress = _progress;
    if (charts == null || progress == null) return const [];
    try {
      final cached = await charts.getCached(progress, AudibleList.mostListened);
      final Chart chart;
      if (cached != null) {
        chart = cached;
        final age = DateTime.now().difference(cached.fetchedAt);
        if (age.isNegative || age >= AudibleCharts.fresh) {
          unawaited(
            charts
                .get(progress, AudibleList.mostListened)
                .catchError((_) => cached),
          );
        }
      } else {
        chart = await charts
            .get(progress, AudibleList.mostListened)
            .timeout(const Duration(seconds: 3));
      }
      final matches = await _queries.inLibrary(chart.books);
      final ids = matches.values.toSet().toList();
      if (ids.isEmpty) return const [];
      final marks = List.filled(ids.length, '?').join(', ');
      final rows = await _queries.db
          .customSelect(
            '${LibraryQueries.bookColumns} '
            'FROM item i LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE i.id IN ($marks) AND i.removed_at IS NULL '
            'AND i.num_tracks > 0',
            variables: [for (final id in ids) Variable(id)],
          )
          .get();
      final byId = {
        for (final r in rows) _queries.bookFrom(r).id: _queries.bookFrom(r),
      };
      final entries = <_Entry>[];
      final seen = <String>{};
      for (final cb in chart.books) {
        final id = matches[cb.asin];
        if (id == null || !seen.add(id)) continue;
        final b = byId[id];
        if (b == null) continue;
        entries.add((
          b.id,
          b.title,
          b.author,
          b.hasCover,
          b.version,
          b.finished ? 1.0 : b.progress,
        ));
        if (entries.length >= _most) break;
      }
      return await _items(entries);
    } catch (_) {
      return const [];
    }
  }

  /// From what was saved with the files, so books no longer on the server are
  /// there too.
  Future<List<_Entry>> _downloaded() async {
    final rows = await _queries.downloads().first;
    final done = rows.where((r) => r.status == 'complete').take(_most);
    final places = {
      for (final r in await _queries.db.select(_queries.db.progress).get())
        r.itemId: r,
    };
    return [
      for (final r in done)
        if (SavedBook.fromJson(r.metadata).item case final item)
          (
            item.id,
            item.title,
            item.authorDisplay,
            item.hasCover,
            item.updatedAt,
            switch (places[item.id]) {
              null => 0.0,
              final at when at.isFinished => 1.0,
              final at =>
                item.durationS <= 0 ? 0.0 : at.positionS / item.durationS,
            },
          ),
    ];
  }

  /// Fires when [tab] would look different. The place in a book moves all the
  /// time, so only larger steps count.
  Stream<void> changes(String tab) => switch (tab) {
    listening =>
      _queries
          .shelf(PersonalShelf.current, limit: _most)
          .map(
            (books) =>
                [for (final b in books) '${b.id} ${(b.progress * 20).floor()}']
                    .join(','),
          )
          .distinct()
          .skip(1),
    downloaded =>
      _queries
          .downloads()
          .map(
            (rows) => [
              for (final r in rows)
                if (r.status == 'complete') r.itemId,
            ].join(','),
          )
          .distinct()
          .skip(1),
    planned =>
      _queries
          .shelf(PersonalShelf.planned, limit: _most)
          .map((books) => [for (final b in books) b.id].join(','))
          .distinct()
          .skip(1),
    recent =>
      _queries
          .recentlyAdded(_most)
          .map((books) => [for (final b in books) b.id].join(','))
          .distinct()
          .skip(1),
    _ => const Stream.empty(),
  };

  Future<List<MediaItem>> search(String text) async => _items([
    for (final b in await _find(text))
      (
        b.id,
        b.title,
        b.author,
        b.hasCover,
        b.version,
        b.finished ? 1 : b.progress,
      ),
  ]);

  /// The book someone most likely means by [spoken], such as "Dune by Frank
  /// Herbert". Without a connection, a downloaded one if there is any.
  Future<String?> bestMatch(String spoken, {required bool offline}) async {
    final found = await _find(spoken);
    final playable = found.where((b) => b.downloaded).toList();
    final books = offline && playable.isNotEmpty ? playable : found;
    final title = _words(spoken).join(' ');
    int score(Book b) =>
        (_words(b.title).join(' ') == title ? 2 : 0) + (b.progress > 0 ? 1 : 0);
    Book? best;
    for (final b in books) {
      if (best == null || score(b) > score(best)) best = b;
    }
    return best?.id;
  }

  /// Words people say around a title. They are only left out when nothing is
  /// found with them.
  static const _fillers = {
    'a', 'an', 'the', 'by', 'my', 'from', 'on', 'in', 'of', //
    'play', 'read', 'listen', 'to', 'book', 'audiobook', 'audiobooks',
  };

  static List<String> _words(String text) => [
    for (final m in RegExp(
      r'[\p{L}\p{N}\p{M}]+',
      unicode: true,
    ).allMatches(text.toLowerCase()))
      m[0]!,
  ];

  Future<List<Book>> _find(String text) async {
    final short = _words(text).where((w) => !_fillers.contains(w)).join(' ');
    for (final attempt in {text, short}) {
      final match = searchExpression(attempt);
      if (match == null) continue;
      final rows = await _queries.db
          .customSelect(
            '${LibraryQueries.bookColumns} '
            'FROM item_fts f JOIN item i ON i.pk = f.rowid '
            'LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE item_fts MATCH ? AND i.removed_at IS NULL '
            'AND i.num_tracks > 0 ORDER BY rank LIMIT ?',
            variables: [Variable(match), const Variable(_most)],
          )
          .get();
      if (rows.isNotEmpty) return [for (final r in rows) _queries.bookFrom(r)];
    }
    return const [];
  }

  Future<List<MediaItem>> _items(List<_Entry> books) =>
      Future.wait([for (final b in books) _item(b)]);

  static String? _shortAuthor(String? author) {
    if (author == null) return null;
    final trimmed = author.trim();
    if (trimmed.isEmpty) return null;
    final first = trimmed.split(',').first.trim();
    return first.isEmpty ? trimmed : first;
  }

  Future<MediaItem> _item(_Entry book) async {
    final (id, title, author, hasCover, version, progress) = book;
    final cover = hasCover
        ? await Future<File?>(() => _cover(id, version))
              .timeout(_coverWait, onTimeout: () => null)
        : null;
    final pct = (progress.clamp(0, 1) * 100).round();
    final shortAuthor = _shortAuthor(author);
    final subtitle = [
      ?shortAuthor,
      if (pct > 0 && pct < 100) '$pct%',
    ].join(' · ');
    return MediaItem(
      id: id,
      title: title,
      artist: subtitle.isEmpty ? null : subtitle,
      artUri: cover == null ? null : coverUri(cover),
      extras: {
        // Not started, started, finished.
        'android.media.extra.PLAYBACK_STATUS': progress <= 0
            ? 0
            : progress < 1
            ? 1
            : 2,
        'androidx.media.MediaItem.Extras.COMPLETION_PERCENTAGE': progress
            .clamp(0, 1)
            .toDouble(),
      },
    );
  }

  /// The car runs apart from this app and cannot open its files, so covers go
  /// through CoverProvider.kt: account/covers/book/version.img
  static Uri coverUri(File file) {
    final parts = p.split(file.absolute.path);
    if (parts.length < 4) return file.absolute.uri;
    return Uri(
      scheme: 'content',
      host: '$_package.covers',
      pathSegments: parts.sublist(parts.length - 4),
    );
  }
}

typedef _Entry = (
  String id,
  String title,
  String? author,
  bool hasCover,
  int version,
  double progress,
);
