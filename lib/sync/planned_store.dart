import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../core/api/abs_client.dart';
import '../core/db/database.dart';

/// The name of the private playlist that holds the shelf in each library.
const plannedName = 'Planned to Listen';

/// A change to the shelf of one library that the server does not have yet.
class PlannedChange {
  PlannedChange._(this.row, Json payload)
    : libraryId = payload['library'] as String,
      base = (payload['base'] as List).cast();

  final OutboxRow row;
  final String libraryId;

  /// The shelf before the first change that is still to be sent.
  final List<String> base;
}

/// The books someone wants to listen to, in their order.
class PlannedStore {
  PlannedStore(this.db);
  final AppDatabase db;

  static String _key(String libraryId) => 'planned:$libraryId';

  Future<List<String>> ids(String libraryId) async => [
    for (final p
        in await (db.select(db.planned)
              ..where((p) => p.libraryId.equals(libraryId))
              ..orderBy([(p) => OrderingTerm(expression: p.position)]))
            .get())
      p.itemId,
  ];

  /// Puts a book at the end, or at [at].
  Future<void> add(String libraryId, String itemId, int now, {int? at}) =>
      _edit(libraryId, now, (ids) {
        if (ids.contains(itemId)) return ids;
        return [...ids]..insert(math.min(at ?? ids.length, ids.length), itemId);
      });

  /// Returns where the book was, or -1.
  Future<int> remove(String libraryId, String itemId, int now) async {
    var was = -1;
    await _edit(libraryId, now, (ids) {
      was = ids.indexOf(itemId);
      return [...ids]..remove(itemId);
    });
    return was;
  }

  /// Moves a book to just before [before], or to the end.
  Future<void> move(String libraryId, String itemId, String? before, int now) =>
      _edit(libraryId, now, (ids) {
        if (!ids.contains(itemId) || before == itemId) return ids;
        final next = [...ids]..remove(itemId);
        final to = before == null ? -1 : next.indexOf(before);
        return next..insert(to < 0 ? next.length : to, itemId);
      });

  Future<void> _edit(
    String libraryId,
    int now,
    List<String> Function(List<String>) change,
  ) => db.transaction(() async {
    final old = await ids(libraryId);
    final next = change(old);
    if (listEquals(old, next)) return;
    final waiting = await _waiting(libraryId);
    await _write(libraryId, next, now);
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            entityKey: _key(libraryId),
            kind: 'planned.push',
            payload: jsonEncode({
              'library': libraryId,
              'base': waiting?.base ?? old,
            }),
            createdAt: now,
          ),
          mode: InsertMode.insertOrReplace,
        );
  });

  Future<PlannedChange?> _waiting(String libraryId) async {
    final row = await (db.select(
      db.outbox,
    )..where((o) => o.entityKey.equals(_key(libraryId)))).getSingleOrNull();
    return row == null
        ? null
        : PlannedChange._(row, jsonDecode(row.payload) as Json);
  }

  Future<void> _write(String libraryId, List<String> ids, int now) async {
    final since = {
      for (final p in await (db.select(
        db.planned,
      )..where((p) => p.libraryId.equals(libraryId))).get())
        p.itemId: p.addedAt,
    };
    await (db.delete(
      db.planned,
    )..where((p) => p.libraryId.equals(libraryId))).go();
    for (final (n, id) in ids.indexed) {
      await db
          .into(db.planned)
          .insert(
            PlannedCompanion.insert(
              itemId: id,
              libraryId: libraryId,
              position: n,
              addedAt: since[id] ?? now,
            ),
            mode: InsertMode.insertOrReplace,
          );
    }
  }

  /// Takes over the server's shelf, unless there are changes still to send.
  Future<void> adopt(String libraryId, List<String> server, int now) =>
      db.transaction(() async {
        if (await _waiting(libraryId) != null) return;
        if (listEquals(await ids(libraryId), server)) return;
        await _write(libraryId, server, now);
      });

  Future<List<PlannedChange>> unsent() async => [
    for (final o
        in await (db.select(db.outbox)
              ..where(
                (o) => o.kind.equals('planned.push') & o.lastError.isNull(),
              )
              ..orderBy([(o) => OrderingTerm(expression: o.seq)]))
            .get())
      PlannedChange._(o, jsonDecode(o.payload) as Json),
  ];

  /// Those of [ids] that are known to be gone from the server.
  Future<Set<String>> removed(List<String> ids) async => {
    for (final i in await (db.select(
      db.item,
    )..where((i) => i.id.isIn(ids) & i.removedAt.isNotNull())).get())
      i.id,
  };

  /// The server now has [result], made from [sent] and its own changes.
  Future<void> accepted(
    PlannedChange change,
    List<String> sent,
    List<String> result,
    int now,
  ) => db.transaction(() async {
    final waiting = await _waiting(change.libraryId);
    if (waiting == null) return;
    if (waiting.row.seq == change.row.seq) {
      await (db.delete(
        db.outbox,
      )..where((o) => o.seq.equals(change.row.seq))).go();
      await _write(change.libraryId, result, now);
      return;
    }
    // Changed again meanwhile. The next round starts from what was sent now.
    await (db.update(
      db.outbox,
    )..where((o) => o.seq.equals(waiting.row.seq))).write(
      OutboxCompanion(
        payload: Value(jsonEncode({'library': change.libraryId, 'base': sent})),
      ),
    );
  });
}

/// Joins the changes made here and elsewhere since [base]. The order here
/// wins, and books added elsewhere go to the end.
List<String> mergePlanned({
  required List<String> base,
  required List<String> here,
  required List<String> there,
}) => [
  for (final id in here)
    if (!base.contains(id) || there.contains(id)) id,
  for (final id in there)
    if (!base.contains(id) && !here.contains(id)) id,
];
