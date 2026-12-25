import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../core/api/abs_client.dart';
import '../core/db/database.dart';
import 'planned_store.dart';

/// How a bookmark change is named in the outbox. A later one replaces it.
String bookmarkKey(String itemId, int time) => 'bookmark:$itemId:$time';

String? _text(Object? v) {
  final s = v?.toString().trim();
  return s == null || s.isEmpty ? null : s;
}

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _real(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
List<Json> _maps(Object? v) => v is List ? v.whereType<Json>().toList() : [];
List<String> _strings(Object? v) =>
    v is List ? [for (final e in v) ?_text(e)] : const [];

/// Writes server data into the local cache. Every method is one transaction,
/// so screens never see a half-written book.
class LibraryStore {
  LibraryStore(this.db);

  final AppDatabase db;

  /// Stores the book libraries and drops those no longer on the server.
  Future<List<String>> saveLibraries(List<Json> libraries) => db.transaction(
    () async {
      final books = libraries.where((l) => l['mediaType'] == 'book').toList();
      final ids = [for (final l in books) l['id'] as String];
      for (final l in books) {
        final row = LibraryCompanion(
          id: Value(l['id'] as String),
          name: Value(_text(l['name']) ?? 'Library'),
          icon: Value(_text(l['icon'])),
          displayOrder: Value(_int(l['displayOrder'])),
        );
        await db.into(db.library).insert(row, onConflict: DoUpdate((_) => row));
      }
      final gone = await (db.select(
        db.library,
      )..where((l) => l.id.isNotIn(ids))).get();
      for (final l in gone) {
        // The search index has no foreign key, so clear it by hand.
        await db.customStatement(
          'DELETE FROM item_fts WHERE rowid IN '
          '(SELECT pk FROM item WHERE library_id = ?)',
          [l.id],
        );
        await (db.delete(db.library)..where((t) => t.id.equals(l.id))).go();
      }
      return ids;
    },
  );

  int? _lastCrawlId;

  /// A number later than any used before, even if the clock moved back.
  Future<int> nextCrawlId() async {
    if (_lastCrawlId == null) {
      final row = await db
          .customSelect('SELECT MAX(last_seen_crawl) AS m FROM item')
          .getSingle();
      _lastCrawlId = math.max(_lastCrawlId ?? 0, row.read<int?>('m') ?? 0);
    }
    return _lastCrawlId = math.max(
      DateTime.now().millisecondsSinceEpoch,
      _lastCrawlId! + 1,
    );
  }

  /// Stores items in the server's light or full format.
  ///
  /// [seenAt] marks them as still existing for the crawl that [markMissing]
  /// will finish. Everything goes to the database in one batch: with hundreds
  /// of thousands of books, one statement at a time takes far too long.
  Future<void> saveItems(
    List<Json> items, {
    required int seenAt,
    required bool full,
  }) => db.transaction(() async {
    final books = {
      for (final j in items)
        if (j['mediaType'] == 'book') j['id'] as String: j,
    };
    if (books.isEmpty) return;
    final marks = List.filled(books.length, '?').join(', ');
    final old = {
      for (final r
          in await db
              .customSelect(
                'SELECT id, updated_at, title, author_display, '
                'narrator_display, series_display, removed_at '
                'FROM item WHERE id IN ($marks)',
                variables: [for (final id in books.keys) Variable(id)],
              )
              .get())
        r.read<String>('id'): r,
    };

    final changed = <Json>[], same = <String>[];
    for (final MapEntry(key: id, value: j) in books.entries) {
      (full || _differs(old[id], j)) ? changed.add(j) : same.add(id);
    }
    if (same.isNotEmpty) {
      // Not announced to the screens, since nothing they show has changed.
      await db.customStatement(
        'UPDATE item SET last_seen_crawl = ?, removed_at = NULL '
        'WHERE id IN (${List.filled(same.length, '?').join(', ')})',
        [seenAt, ...same],
      );
      if (same.any((id) => old[id]!.read<int?>('removed_at') != null)) {
        db.notifyUpdates({TableUpdate.onTable(db.item)});
      }
    }
    if (changed.isEmpty) return;
    await db.batch((b) {
      for (final j in changed) {
        _saveItem(b, j, old[j['id']], seenAt: seenAt, full: full);
      }
    });
  });

  /// Renaming an author may not touch the book's own timestamp, so names are
  /// compared as well.
  bool _differs(QueryRow? old, Json j) {
    if (old == null) return true;
    final meta = (j['media'] as Json)['metadata'] as Json;
    return old.read<int>('updated_at') != _int(j['updatedAt']) ||
        old.read<String>('title') != (_text(meta['title']) ?? 'Untitled') ||
        old.read<String?>('author_display') != _text(meta['authorName']) ||
        old.read<String?>('narrator_display') != _text(meta['narratorName']) ||
        old.read<String?>('series_display') != _text(meta['seriesName']);
  }

  void _saveItem(
    Batch b,
    Json j,
    QueryRow? old, {
    required int seenAt,
    required bool full,
  }) {
    final id = j['id'] as String;
    final media = j['media'] as Json;
    final meta = media['metadata'] as Json;
    final updatedAt = _int(j['updatedAt']);
    final title = _text(meta['title']) ?? 'Untitled';
    final subtitle = _text(meta['subtitle']);
    final author = _text(meta['authorName']);
    final narrator = _text(meta['narratorName']);
    final series = _text(meta['seriesName']);
    final genres = _strings(meta['genres']);

    final row = ItemCompanion(
      id: Value(id),
      libraryId: Value(j['libraryId'] as String),
      mediaId: Value(media['id'] as String),
      title: Value(title),
      titleSort: Value(title.toLowerCase()),
      subtitle: Value(subtitle),
      authorDisplay: Value(author),
      // Books without an author go last.
      authorSort: Value(
        _text(meta['authorNameLF'])?.toLowerCase() ?? '\u{FFFF}',
      ),
      narratorDisplay: Value(narrator),
      seriesDisplay: Value(series),
      description: Value(_text(meta['description'])),
      publisher: Value(_text(meta['publisher'])),
      publishedYear: Value(int.tryParse('${meta['publishedYear']}')),
      language: Value(_text(meta['language'])),
      isbn: Value(_text(meta['isbn'])),
      asin: Value(_text(meta['asin'])),
      explicit: Value(meta['explicit'] == true),
      durationS: Value(_real(media['duration'])),
      sizeBytes: Value(_int(j['size'] ?? media['size'])),
      numTracks: Value(_int(media['numTracks'])),
      hasCover: Value(media['coverPath'] != null),
      addedAt: Value(_int(j['addedAt'])),
      updatedAt: Value(updatedAt),
      // Unset means "fetch the details again".
      detailUpdatedAt: Value(full ? updatedAt : null),
      lastSeenCrawl: Value(seenAt),
      removedAt: const Value(null),
      // A changed book may have a new cover.
      coverPalette: old?.read<int>('updated_at') == updatedAt
          ? const Value.absent()
          : const Value(null),
    );
    if (old == null) {
      b.insert(db.item, row);
    } else {
      b
        ..update(db.item, row, where: (i) => i.id.equals(id))
        ..customStatement(
          'DELETE FROM item_fts WHERE rowid = (SELECT pk FROM item WHERE id = ?)',
          [id],
        );
    }
    b.customStatement(
      'INSERT INTO item_fts(rowid, title, subtitle, authors, narrators, series, genres) '
      'SELECT pk, ?, ?, ?, ?, ?, ? FROM item WHERE id = ?',
      [
        title,
        subtitle ?? '',
        author ?? '',
        narrator ?? '',
        series ?? '',
        genres.join(', '),
        id,
      ],
    );
    final facets = {
      'genre': genres,
      'tag': _strings(media['tags']),
      if (full) 'narrator': _strings(meta['narrators']),
    };
    for (final MapEntry(key: kind, value: values) in facets.entries) {
      if (old != null) {
        b.deleteWhere(
          db.itemFacet,
          (f) => f.itemId.equals(id) & f.kind.equals(kind),
        );
      }
      b.insertAll(db.itemFacet, [
        for (final value in values.toSet())
          ItemFacetCompanion.insert(itemId: id, kind: kind, value: value),
      ]);
    }
    if (full) _saveDetails(b, id, media, meta);
  }

  void _saveDetails(Batch b, String id, Json media, Json meta) {
    b
      ..deleteWhere(db.track, (t) => t.itemId.equals(id))
      ..deleteWhere(db.chapter, (t) => t.itemId.equals(id))
      ..deleteWhere(db.itemAuthor, (t) => t.itemId.equals(id))
      ..deleteWhere(db.itemSeries, (t) => t.itemId.equals(id))
      ..insertAll(db.track, [
        for (final (n, t) in _maps(media['tracks']).indexed)
          TrackCompanion.insert(
            itemId: id,
            trackIndex: n,
            ino: '${t['ino']}',
            filename:
                _text(
                  t['metadata'] is Json
                      ? (t['metadata'] as Json)['filename']
                      : null,
                ) ??
                'Track ${n + 1}',
            mimeType: Value(_text(t['mimeType'])),
            codec: Value(_text(t['codec'])),
            startOffsetS: _real(t['startOffset']),
            durationS: _real(t['duration']),
            sizeBytes: Value(
              t['metadata'] is Json ? _int((t['metadata'] as Json)['size']) : 0,
            ),
          ),
      ])
      ..insertAll(db.chapter, [
        for (final (n, c) in _maps(media['chapters']).indexed)
          ChapterCompanion.insert(
            itemId: id,
            chapterIndex: n,
            title: _text(c['title']) ?? 'Chapter ${n + 1}',
            startS: _real(c['start']),
            endS: _real(c['end']),
          ),
      ]);
    for (final (n, a) in _maps(meta['authors']).indexed) {
      b
        ..insertAllOnConflictUpdate(db.author, [
          AuthorCompanion.insert(
            id: a['id'] as String,
            name: _text(a['name']) ?? 'Unknown',
          ),
        ])
        ..insert(
          db.itemAuthor,
          ItemAuthorCompanion.insert(
            itemId: id,
            authorId: a['id'] as String,
            position: n,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    }
    for (final s in _maps(meta['series'])) {
      final sequence = _text(s['sequence']);
      final number = RegExp(r'\d+(\.\d+)?').firstMatch(sequence ?? '');
      b
        ..insertAllOnConflictUpdate(db.series, [
          SeriesCompanion.insert(
            id: s['id'] as String,
            name: _text(s['name']) ?? 'Series',
          ),
        ])
        ..insert(
          db.itemSeries,
          ItemSeriesCompanion.insert(
            itemId: id,
            seriesId: s['id'] as String,
            sequence: Value(sequence),
            sequenceSort: Value(
              number == null ? null : double.parse(number.group(0)!),
            ),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    }
  }

  /// How many books are stored, and when the library was last read in full.
  Future<({int count, int? crawledAt})> crawlState(String libraryId) async {
    final r = await db
        .customSelect(
          'SELECT last_crawl_at, (SELECT COUNT(*) FROM item WHERE '
          'library_id = l.id AND removed_at IS NULL) AS n '
          'FROM library l WHERE id = ?',
          variables: [Variable(libraryId)],
        )
        .getSingle();
    return (count: r.read<int>('n'), crawledAt: r.read<int?>('last_crawl_at'));
  }

  Future<bool> needsDetails(String itemId) async {
    final i = await (db.select(
      db.item,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    return i != null && (i.detailUpdatedAt ?? -1) < i.updatedAt;
  }

  /// Hides books that a complete crawl did not see.
  Future<void> markMissing(String libraryId, int crawlId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction(() async {
      await (db.update(db.item)..where(
            (i) =>
                i.libraryId.equals(libraryId) &
                i.removedAt.isNull() &
                i.lastSeenCrawl.isSmallerThanValue(crawlId),
          ))
          .write(ItemCompanion(removedAt: Value(now)));
      await (db.update(db.library)..where((l) => l.id.equals(libraryId))).write(
        LibraryCompanion(lastCrawlAt: Value(now)),
      );
    });
  }

  Future<void> markRemoved(String itemId) =>
      (db.update(db.item)..where((i) => i.id.equals(itemId))).write(
        ItemCompanion(removedAt: Value(DateTime.now().millisecondsSinceEpoch)),
      );

  /// Books with progress that are not stored yet, latest first.
  Future<List<String>> startedButMissing() async {
    final rows = await db
        .customSelect(
          'SELECT item_id FROM progress WHERE item_id NOT IN '
          '(SELECT id FROM item) ORDER BY updated_at DESC',
        )
        .get();
    return [for (final r in rows) r.read<String>('item_id')];
  }

  /// Books to fetch full details for ahead of time.
  ///
  /// That is every book in libraries of up to [smallLibrary] books. In larger
  /// ones it is those started or in a playlist; others wait until opened.
  Future<List<String>> itemsNeedingDetails({int smallLibrary = 5000}) async {
    final rows = await db
        .customSelect(
          'SELECT id FROM item WHERE removed_at IS NULL AND '
          '(detail_updated_at IS NULL OR detail_updated_at < updated_at) AND ('
          'id IN (SELECT item_id FROM progress) OR '
          'id IN (SELECT si.item_id FROM shelf_item si JOIN shelf s '
          "ON s.id = si.shelf_id WHERE s.kind = 'playlist') OR "
          'library_id IN (SELECT library_id FROM item WHERE removed_at IS NULL '
          'GROUP BY library_id HAVING COUNT(*) <= ?)) '
          'ORDER BY id IN (SELECT item_id FROM progress) DESC, added_at DESC',
          variables: [Variable(smallLibrary)],
        )
        .get();
    return [for (final r in rows) r.read<String>('id')];
  }

  Future<void> saveShelves(
    String libraryId, {
    required List<Json> collections,
    required List<Json> playlists,
  }) => db.transaction(() async {
    await (db.delete(
      db.shelf,
    )..where((s) => s.libraryId.equals(libraryId))).go();
    Future<void> save(Json j, String kind, Iterable<Object?> itemIds) async {
      final id = j['id'] as String;
      await db
          .into(db.shelf)
          .insert(
            ShelfCompanion.insert(
              id: id,
              kind: kind,
              libraryId: libraryId,
              name: _text(j['name']) ?? 'Untitled',
              description: Value(_text(j['description'])),
              updatedAt: Value(_int(j['lastUpdate'])),
            ),
          );
      for (final (n, item) in itemIds.whereType<String>().indexed) {
        await db
            .into(db.shelfItem)
            .insert(
              ShelfItemCompanion.insert(shelfId: id, itemId: item, position: n),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }

    for (final c in collections) {
      await save(c, 'collection', _maps(c['books']).map((b) => b['id']));
    }
    for (final p in playlists) {
      await save(
        p,
        'playlist',
        _maps(p['items']).map((i) => i['libraryItemId']),
      );
    }
    final planned = playlists
        .where((p) => _text(p['name']) == plannedName)
        .firstOrNull;
    await PlannedStore(db).adopt(libraryId, [
      for (final i in _maps(planned?['items'])) ?_text(i['libraryItemId']),
    ], DateTime.now().millisecondsSinceEpoch);
  });

  Future<void> upsertShelf({
    required String id,
    required String kind,
    required String libraryId,
    required String name,
    String? description,
    List<String> itemIds = const [],
    int? updatedAt,
  }) => db.transaction(() async {
    await db
        .into(db.shelf)
        .insertOnConflictUpdate(
          ShelfCompanion.insert(
            id: id,
            kind: kind,
            libraryId: libraryId,
            name: name,
            description: Value(description),
            updatedAt: Value(updatedAt),
          ),
        );
    await (db.delete(db.shelfItem)..where((si) => si.shelfId.equals(id))).go();
    for (final (n, itemId) in itemIds.indexed) {
      await db
          .into(db.shelfItem)
          .insert(
            ShelfItemCompanion.insert(shelfId: id, itemId: itemId, position: n),
            mode: InsertMode.insertOrIgnore,
          );
    }
  });

  Future<void> deleteShelfLocal(String id) =>
      (db.delete(db.shelf)..where((s) => s.id.equals(id))).go();

  Future<void> addShelfItemsLocal(String shelfId, List<String> itemIds) =>
      db.transaction(() async {
        final existing =
            await (db.select(db.shelfItem)
                  ..where((si) => si.shelfId.equals(shelfId))
                  ..orderBy([(si) => OrderingTerm.desc(si.position)]))
                .get();
        final have = {for (final r in existing) r.itemId};
        var pos = existing.isEmpty ? 0 : existing.first.position + 1;
        for (final itemId in itemIds) {
          if (have.contains(itemId)) continue;
          await db
              .into(db.shelfItem)
              .insert(
                ShelfItemCompanion.insert(
                  shelfId: shelfId,
                  itemId: itemId,
                  position: pos++,
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
      });

  Future<void> removeShelfItemLocal(String shelfId, String itemId) =>
      (db.delete(db.shelfItem)
            ..where(
              (si) => si.shelfId.equals(shelfId) & si.itemId.equals(itemId),
            ))
          .go();

  /// Stores all progress and bookmarks from the server's user object.
  ///
  /// The answer may be older than what was agreed with the server since it was
  /// asked for, at [askedAt] in server time. Such progress is left alone.
  Future<void> saveUser(
    Json user, {
    required int askedAt,
  }) => db.transaction(() async {
    if (user['permissions'] case final Json allowed) {
      await db
          .into(db.kv)
          .insertOnConflictUpdate(
            KvCompanion.insert(
              key: 'can_download',
              value: allowed['download'] == false ? '0' : '1',
            ),
          );
    }
    final seen = <String>[];
    for (final p in _maps(user['mediaProgress'])) {
      final id = await _saveProgress(p, newerThan: askedAt);
      if (id != null) seen.add(id);
    }
    // Local changes that have not been sent yet are never removed or replaced.
    await (db.delete(db.progress)..where(
          (p) =>
              p.dirty.equals(false) &
              p.updatedAt.isSmallerThanValue(askedAt) &
              p.itemId.isNotIn(seen),
        ))
        .go();

    final waiting = {
      for (final r in await (db.select(
        db.outbox,
      )..where((o) => o.kind.like('bookmark.%'))).get())
        r.entityKey,
    };
    await (db.delete(db.bookmark)..where((b) => b.onServer.equals(true))).go();
    for (final b in _maps(user['bookmarks'])) {
      final item = b['libraryItemId'];
      if (item is! String) continue;
      final time = _real(b['time']).floor();
      if (waiting.contains(bookmarkKey(item, time))) continue;
      final row = BookmarkCompanion.insert(
        itemId: item,
        timeS: time,
        title: _text(b['title']) ?? 'Bookmark',
        createdAt: _int(b['createdAt']),
        onServer: const Value(true),
      );
      await db.into(db.bookmark).insertOnConflictUpdate(row);
    }
  });

  /// Stores one progress record from a live event.
  Future<void> saveProgress(Json progress) =>
      db.transaction(() => _saveProgress(progress, newerThan: 0));

  /// Keeps what is here if it is newer than [p] and changed since [newerThan].
  Future<String?> _saveProgress(Json p, {required int newerThan}) async {
    final item = p['libraryItemId'];
    // Podcast episodes are out of scope.
    if (item is! String || p['episodeId'] != null) return null;
    final updatedAt = _int(p['lastUpdate']);
    final old = await (db.select(
      db.progress,
    )..where((t) => t.itemId.equals(item))).getSingleOrNull();
    if (old != null &&
        (old.dirty ||
            (old.updatedAt > updatedAt && old.updatedAt >= newerThan))) {
      return item;
    }
    final position = _real(p['currentTime']);
    final finished = p['isFinished'] == true;
    final row = ProgressCompanion.insert(
      itemId: item,
      serverId: Value(_text(p['id'])),
      positionS: Value(position),
      durationS: Value(_real(p['duration'])),
      isFinished: Value(finished),
      startedAt: Value(p['startedAt'] == null ? null : _int(p['startedAt'])),
      finishedAt: Value(p['finishedAt'] == null ? null : _int(p['finishedAt'])),
      hidden: Value(p['hideFromContinueListening'] == true),
      updatedAt: updatedAt,
      basePositionS: Value(position),
      baseIsFinished: Value(finished),
      baseUpdatedAt: Value(updatedAt),
    );
    await db.into(db.progress).insertOnConflictUpdate(row);
    return item;
  }
}
