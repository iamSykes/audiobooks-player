import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/foundation.dart';

import '../../core/api/abs_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/db/database.dart';

/// Syncs personal ratings and notes across devices via a dedicated empty
/// private playlist ("Audiobooks Notes"), mirroring the pattern used by
/// `ProfilePictures` since Audiobookshelf has no native notes/ratings fields.
/// Also provides JSON export/import backup helpers.
class NotesSync {
  NotesSync(this._client, this._db);

  static const listName = 'Audiobooks Notes';

  final AbsClient _client;
  final AppDatabase _db;
  Future<void> _syncing = Future.value();
  bool _closed = false;

  Future<void> sync() => _syncing = _syncing.then((_) => _doSync());
  Future<void> get idle => _syncing;

  Future<void> _doSync() async {
    if (_closed) return;
    try {
      final libraries = [
        for (final l in await _client.libraries()) l['id'] as String,
      ];
      if (libraries.isEmpty || _closed) return;
      final lists = <Json>[
        for (final id in libraries)
          for (final list in await _client.playlists(id))
            if (list['name'] == listName) list,
      ]..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));

      for (final list in lists) {
        await _adopt(list['description']);
      }
      if (_closed) return;

      final payload = await exportJson();
      // Keep the description safely bounded for ABS playlist descriptions.
      if (payload.length > 100000) return;

      if (lists.isEmpty) {
        final rows = await _db.select(_db.itemNote).get();
        if (rows.isEmpty) return;
        await _client.createPlaylist(
          libraries.first,
          listName,
          const [],
          description: payload,
        );
      } else if (lists.first['description'] != payload) {
        await _client.describePlaylist(lists.first['id'] as String, payload);
      }
    } on ApiException catch (_) {
      // Retry on next connection.
    }
  }

  Future<void> _adopt(Object? description) async {
    if (description == null) return;
    final Object? decoded;
    try {
      decoded = jsonDecode('$description');
    } on FormatException {
      return;
    }
    if (decoded is! Map) return;
    final notesMap = decoded['notes'];
    if (notesMap is! Map) return;
    await importMap(notesMap.cast<String, dynamic>());
  }

  /// Exports all ratings & notes as a portable JSON backup string.
  Future<String> exportJson() async {
    final rows = await (_db.select(_db.itemNote)
          ..orderBy([(t) => OrderingTerm(expression: t.itemId)]))
        .get();
    final map = <String, Map<String, Object?>>{
      for (final r in rows)
        r.itemId: {
          if (r.rating != null) 'r': r.rating,
          if (r.note != null && r.note!.isNotEmpty) 'n': r.note,
          't': r.updatedAt,
        },
    };
    return jsonEncode({'v': 1, 'notes': map});
  }

  /// Imports notes from a JSON backup string. Newer `updatedAt` timestamps win.
  Future<int> importJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['notes'] is! Map) return 0;
    return importMap((decoded['notes'] as Map).cast<String, dynamic>());
  }

  @visibleForTesting
  Future<int> importMap(Map<String, dynamic> notesMap) async {
    var applied = 0;
    for (final entry in notesMap.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final incomingAt = (value['t'] as num?)?.toInt() ?? 0;
      final rating = (value['r'] as num?)?.toInt();
      final note = value['n'] as String?;
      if (rating != null && (rating < 1 || rating > 5)) continue;
      final existing = await (_db.select(_db.itemNote)
            ..where((t) => t.itemId.equals(entry.key)))
          .getSingleOrNull();
      if (existing != null && existing.updatedAt >= incomingAt) continue;
      await _db.into(_db.itemNote).insertOnConflictUpdate(
            ItemNoteRow(
              itemId: entry.key,
              rating: rating,
              note: note,
              updatedAt: incomingAt,
            ),
          );
      applied++;
    }
    return applied;
  }

  void dispose() {
    _closed = true;
  }
}
