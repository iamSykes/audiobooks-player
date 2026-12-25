import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/api/abs_client.dart';
import '../core/db/database.dart';
import 'library_store.dart';

/// Closer to the end than this counts as finished, as on the server.
const finishedWithin = 10.0;

/// One continuous stretch of listening. Holds totals, never increments.
class Listening {
  Listening({
    required this.itemId,
    required this.mediaId,
    required this.title,
    required this.author,
    required this.duration,
    required this.startPosition,
    required this.startedAt,
    this.local = false,
  }) : id = const Uuid().v4();

  final String id, itemId, mediaId, title;
  final String? author;
  final double duration, startPosition;
  final int startedAt;

  /// Played from a download.
  final bool local;

  /// Real seconds spent listening, whatever the speed.
  double listened = 0;
}

/// A position that lost against a newer one, kept so it can be returned to.
@immutable
class OtherPosition {
  const OtherPosition({
    required this.conflictId,
    required this.fromHere,
    required this.position,
    required this.finished,
    required this.finishedAt,
  });

  final int conflictId;

  /// True if this is where this device was, false if another device.
  final bool fromHere;
  final double position;
  final bool finished;
  final int? finishedAt;
}

/// Sessions and changes the server has not accepted yet.
typedef Waiting = ({int sessions, int refused});

/// Everything about listening that must survive a crash or a lost connection.
/// All times are in server time.
class ProgressStore {
  ProgressStore(this.db);
  final AppDatabase db;

  static const _refused = "('gone', 'forbidden')";
  static const _refusedItems =
      'SELECT item_id FROM listening_session WHERE last_error IN $_refused '
      'UNION SELECT substr(entity_key, 10) FROM outbox '
      "WHERE kind = 'progress.set'";

  Future<String?> setting(String key) async => (await (db.select(
    db.kv,
  )..where((k) => k.key.equals(key))).getSingleOrNull())?.value;

  Future<void> saveSetting(String key, String value) => db
      .into(db.kv)
      .insertOnConflictUpdate(KvCompanion.insert(key: key, value: value));

  /// Saves all of them or none.
  Future<void> saveSettings(Map<String, String> values) => db.batch(
    (b) => b.insertAllOnConflictUpdate(db.kv, [
      for (final MapEntry(:key, :value) in values.entries)
        KvCompanion.insert(key: key, value: value),
    ]),
  );

  Future<ProgressRow?> progress(String itemId) => (db.select(
    db.progress,
  )..where((p) => p.itemId.equals(itemId))).getSingleOrNull();

  Stream<ProgressRow?> watchProgress(String itemId) => (db.select(
    db.progress,
  )..where((p) => p.itemId.equals(itemId))).watchSingleOrNull();

  /// Saves where the listener is, with the listening that led there. Returns
  /// the time it was saved under.
  Future<int> savePosition(
    String itemId,
    double position, {
    required double duration,
    required int now,
    Listening? listening,
  }) => db.transaction(() async {
    final old = await progress(itemId);
    // What the listener does now comes after what was shown to them, even if
    // another device with a fast clock has written a later time.
    final at = math.max(now, (old?.updatedAt ?? 0) + 1);
    final finished = duration > 0 && duration - position < finishedWithin;
    final row = ProgressCompanion(
      itemId: Value(itemId),
      positionS: Value(position),
      durationS: Value(duration),
      isFinished: Value(finished),
      startedAt: Value(old?.startedAt ?? now),
      finishedAt: Value(
        !finished
            ? null
            : (old?.isFinished ?? false)
            ? old!.finishedAt
            : now,
      ),
      hidden: const Value(false),
      updatedAt: Value(at),
      dirty: const Value(true),
    );
    await db.into(db.progress).insert(row, onConflict: DoUpdate((_) => row));
    if (listening != null) {
      final session = ListeningSessionCompanion(
        id: Value(listening.id),
        itemId: Value(itemId),
        mediaId: Value(listening.mediaId),
        displayTitle: Value(listening.title),
        displayAuthor: Value(listening.author),
        durationS: Value(listening.duration),
        startPositionS: Value(listening.startPosition),
        positionS: Value(position),
        listenedS: Value(listening.listened),
        // As the server numbers them: direct play, and local.
        playMethod: Value(listening.local ? 3 : 0),
        startedAt: Value(listening.startedAt),
        updatedAt: Value(at),
      );
      await db
          .into(db.listeningSession)
          .insert(session, onConflict: DoUpdate((_) => session));
    }
    return at;
  });

  /// Marks a book finished, or not started when [finished] is false.
  Future<void> setFinished(
    String itemId, {
    required bool finished,
    required int now,
    int? finishedAt,
  }) => db.transaction(() async {
    final old = await progress(itemId);
    final row = ProgressCompanion(
      itemId: Value(itemId),
      positionS: finished ? const Value.absent() : const Value(0),
      isFinished: Value(finished),
      startedAt: Value(old?.startedAt ?? now),
      finishedAt: Value(finished ? finishedAt ?? now : null),
      updatedAt: Value(math.max(now, (old?.updatedAt ?? 0) + 1)),
      dirty: const Value(true),
    );
    await db.into(db.progress).insert(row, onConflict: DoUpdate((_) => row));
  });

  /// Hides or restores a book on Continue Listening, queuing a sync update.
  Future<void> setHidden(
    String itemId, {
    required bool hidden,
    required int now,
  }) => db.transaction(() async {
    final old = await progress(itemId);
    if (old != null) {
      await (db.update(db.progress)..where((p) => p.itemId.equals(itemId)))
          .write(ProgressCompanion(hidden: Value(hidden)));
    }
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            entityKey: 'hide:$itemId',
            kind: 'progress.hide',
            payload: jsonEncode({'item': itemId, 'hidden': hidden}),
            createdAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
  });

  Future<List<OutboxRow>> unsentHides() =>
      (db.select(db.outbox)
            ..where((o) => o.kind.equals('progress.hide') & o.lastError.isNull())
            ..orderBy([(o) => OrderingTerm(expression: o.seq)]))
          .get();

  Future<void> hideSent(OutboxRow sent) =>
      (db.delete(db.outbox)..where((o) => o.seq.equals(sent.seq))).go();

  Future<List<ProgressRow>> unsentProgress() async {
    final rows = await db
        .customSelect(
          'SELECT item_id FROM progress WHERE dirty = 1 '
          'AND item_id NOT IN ($_refusedItems)',
        )
        .get();
    final ids = [for (final r in rows) r.read<String>('item_id')];
    return (db.select(db.progress)..where((p) => p.itemId.isIn(ids))).get();
  }

  Future<List<ListeningSessionRow>> unsentSessions() =>
      (db.select(db.listeningSession)
            ..where(
              (s) =>
                  (s.syncedAt.isNull() |
                      s.syncedAt.isSmallerThan(s.updatedAt)) &
                  s.lastError.isNull(),
            )
            ..orderBy([(s) => OrderingTerm(expression: s.updatedAt)])
            ..limit(100))
          .get();

  Future<void> sessionSent(ListeningSessionRow sent) =>
      (db.update(db.listeningSession)..where((s) => s.id.equals(sent.id)))
      // Listening may have gone on since, so only up to what was sent.
      .write(ListeningSessionCompanion(syncedAt: Value(sent.updatedAt)));

  Future<void> sessionRefused(String id, String reason) =>
      (db.update(db.listeningSession)..where((s) => s.id.equals(id))).write(
        ListeningSessionCompanion(lastError: Value(reason)),
      );

  Future<void> progressRefused(String itemId, String reason, int now) => db
      .into(db.outbox)
      .insert(
        OutboxCompanion.insert(
          entityKey: 'progress:$itemId',
          kind: 'progress.set',
          payload: '{}',
          createdAt: now,
          lastError: Value(reason),
        ),
        mode: InsertMode.insertOrReplace,
      );

  /// The server now has [sent]. Changes made since then still need sending.
  Future<void> agreed(ProgressRow sent) => db.transaction(() async {
    await (db.update(
      db.progress,
    )..where((p) => p.itemId.equals(sent.itemId))).write(
      ProgressCompanion(
        basePositionS: Value(sent.positionS),
        baseIsFinished: Value(sent.isFinished),
        baseUpdatedAt: Value(sent.updatedAt),
      ),
    );
    await (db.update(db.progress)..where(
          (p) =>
              p.itemId.equals(sent.itemId) & p.updatedAt.equals(sent.updatedAt),
        ))
        .write(const ProgressCompanion(dirty: Value(false)));
  });

  /// Drops the local change in favour of the server's, unless the listener has
  /// done something since [seen] was read.
  Future<bool> takeRemote(ProgressRow seen, Json remote) =>
      db.transaction(() async {
        final cleared =
            await (db.update(db.progress)..where(
                  (p) =>
                      p.itemId.equals(seen.itemId) &
                      p.updatedAt.equals(seen.updatedAt),
                ))
                .write(
                  const ProgressCompanion(
                    dirty: Value(false),
                    updatedAt: Value(0),
                  ),
                );
        if (cleared == 0) return false;
        await LibraryStore(db).saveProgress(remote);
        return true;
      });

  Future<void> addConflict({
    required String itemId,
    required bool keptLocal,
    required Json local,
    required Json remote,
    required int now,
  }) => db.transaction(() async {
    await (db.update(db.syncConflict)
          ..where((c) => c.itemId.equals(itemId) & c.resolvedAt.isNull()))
        .write(SyncConflictCompanion(resolvedAt: Value(now)));
    await db
        .into(db.syncConflict)
        .insert(
          SyncConflictCompanion.insert(
            itemId: itemId,
            kept: keptLocal ? 'local' : 'remote',
            localState: jsonEncode(local),
            remoteState: jsonEncode(remote),
            detectedAt: now,
          ),
        );
  });

  /// The position offered as "go back to", for a week.
  Stream<OtherPosition?> watchConflict(String itemId, int now) =>
      (db.select(db.syncConflict)
            ..where(
              (c) =>
                  c.itemId.equals(itemId) &
                  c.resolvedAt.isNull() &
                  c.detectedAt.isBiggerThanValue(
                    now - const Duration(days: 7).inMilliseconds,
                  ),
            )
            ..orderBy([(c) => OrderingTerm.desc(c.id)])
            ..limit(1))
          .watchSingleOrNull()
          .map((c) {
            if (c == null) return null;
            final fromHere = c.kept == 'remote';
            final j =
                jsonDecode(fromHere ? c.localState : c.remoteState) as Json;
            return OtherPosition(
              conflictId: c.id,
              fromHere: fromHere,
              position: (j['position'] as num).toDouble(),
              finished: j['finished'] == true,
              finishedAt: j['finishedAt'] as int?,
            );
          });

  Future<void> resolveConflict(int id, int now) =>
      (db.update(db.syncConflict)..where((c) => c.id.equals(id))).write(
        SyncConflictCompanion(resolvedAt: Value(now)),
      );

  Stream<List<BookmarkRow>> watchBookmarks(String itemId) =>
      (db.select(db.bookmark)
            ..where((b) => b.itemId.equals(itemId))
            ..orderBy([(b) => OrderingTerm(expression: b.timeS)]))
          .watch();

  Future<void> saveBookmark(String itemId, int time, String title, int now) =>
      db.transaction(() async {
        final row = BookmarkCompanion(
          itemId: Value(itemId),
          timeS: Value(time),
          title: Value(title),
        );
        await db
            .into(db.bookmark)
            .insert(
              row.copyWith(createdAt: Value(now)),
              onConflict: DoUpdate((_) => row),
            );
        await _queue(itemId, time, 'bookmark.put', now, title);
      });

  Future<void> deleteBookmark(String itemId, int time, int now) =>
      db.transaction(() async {
        await (db.delete(
          db.bookmark,
        )..where((b) => b.itemId.equals(itemId) & b.timeS.equals(time))).go();
        await _queue(itemId, time, 'bookmark.delete', now);
      });

  Future<void> _queue(
    String itemId,
    int time,
    String kind,
    int now, [
    String? title,
  ]) => db
      .into(db.outbox)
      .insert(
        OutboxCompanion.insert(
          entityKey: bookmarkKey(itemId, time),
          kind: kind,
          payload: jsonEncode({'item': itemId, 'time': time, 'title': ?title}),
          createdAt: now,
        ),
        mode: InsertMode.insertOrReplace,
      );

  Future<List<OutboxRow>> unsentBookmarks() =>
      (db.select(db.outbox)
            ..where((o) => o.kind.like('bookmark.%') & o.lastError.isNull())
            ..orderBy([(o) => OrderingTerm(expression: o.seq)]))
          .get();

  /// [sent] is matched by its number: a newer change has another one.
  Future<void> bookmarkSent(OutboxRow sent) => db.transaction(() async {
    final done = await (db.delete(
      db.outbox,
    )..where((o) => o.seq.equals(sent.seq))).go();
    if (done == 0 || sent.kind != 'bookmark.put') return;
    final j = jsonDecode(sent.payload) as Json;
    await (db.update(db.bookmark)..where(
          (b) =>
              b.itemId.equals(j['item'] as String) &
              b.timeS.equals(j['time'] as int),
        ))
        .write(const BookmarkCompanion(onServer: Value(true)));
  });

  Future<void> bookmarkRefused(OutboxRow sent, String reason) =>
      (db.update(db.outbox)..where((o) => o.seq.equals(sent.seq))).write(
        OutboxCompanion(lastError: Value(reason)),
      );

  Stream<Waiting> watchWaiting() => db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM listening_session WHERE '
        'last_error IS NULL AND (synced_at IS NULL OR synced_at < updated_at)) '
        'AS waiting, (SELECT COUNT(*) FROM listening_session WHERE last_error '
        'IS NOT NULL) + (SELECT COUNT(*) FROM outbox WHERE last_error IS NOT '
        'NULL) AS refused',
        readsFrom: {db.listeningSession, db.outbox},
      )
      .watchSingle()
      .map(
        (r) =>
            (sessions: r.read<int>('waiting'), refused: r.read<int>('refused')),
      );

  /// Gives everything the server refused another chance.
  Future<void> retryRefused() => db.transaction(() async {
    await (db.update(db.listeningSession)
          ..where((s) => s.lastError.isNotNull()))
        .write(const ListeningSessionCompanion(lastError: Value(null)));
    await (db.delete(
      db.outbox,
    )..where((o) => o.kind.equals('progress.set'))).go();
    await (db.update(db.outbox)..where((o) => o.lastError.isNotNull())).write(
      const OutboxCompanion(lastError: Value(null)),
    );
  });

  /// Forgets accepted sessions after 30 days. The server keeps the history.
  Future<void> prune(int now) =>
      (db.delete(db.listeningSession)..where(
            (s) =>
                s.syncedAt.isBiggerOrEqual(s.updatedAt) &
                s.updatedAt.isSmallerThanValue(
                  now - const Duration(days: 30).inMilliseconds,
                ),
          ))
          .go();
}
