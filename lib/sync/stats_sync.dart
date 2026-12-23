import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api/abs_client.dart';
import '../core/api/api_exception.dart';
import '../core/db/database.dart';

/// Keeps the listening time per day, as the server counts it.
class StatsSync {
  StatsSync(this._client, this.db);

  static const totalKey = 'listened_total', askedKey = 'stats_asked_at';
  static const _pause = Duration(minutes: 1);

  final AbsClient _client;
  final AppDatabase db;
  bool _visible = false, _disposed = false;
  DateTime? _last;
  Future<void>? _running;

  /// The server adds up every session for each answer, so it is only asked
  /// while someone is looking.
  set visible(bool value) {
    _visible = value;
    if (value) unawaited(refresh());
  }

  /// At most once a minute.
  Future<void> refresh() {
    final last = _last;
    if (_disposed ||
        !_visible ||
        (last != null && DateTime.now().difference(last) < _pause)) {
      return Future.value();
    }
    return _running ??= _load().whenComplete(() => _running = null);
  }

  Future<void> _load() async {
    final asked = _client.clock.now();
    try {
      final stats = await _client.listeningStats();
      if (_disposed) return;
      await _save(stats, asked);
      _last = DateTime.now();
    } on ApiException catch (_) {
      // The last known figures stay.
    } catch (e, stack) {
      if (_disposed) return;
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
    }
  }

  Future<void> _save(Json stats, int asked) => db.transaction(() async {
    final day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    final days = stats['days'], total = stats['totalTime'];
    if (days is! Map || total is! num) {
      throw const ApiException(ApiError.unexpected, 'listening stats');
    }
    await db.delete(db.listeningDay).go();
    await db.batch(
      (b) => b.insertAll(db.listeningDay, [
        for (final MapEntry(:key, :value) in days.entries)
          if (value is num && day.hasMatch('$key'))
            ListeningDayCompanion.insert(
              day: '$key',
              seconds: value.toDouble(),
            ),
      ]),
    );
    for (final (key, value) in [(totalKey, '$total'), (askedKey, '$asked')]) {
      await db
          .into(db.kv)
          .insertOnConflictUpdate(KvCompanion.insert(key: key, value: value));
    }
  });

  Future<void> dispose() async {
    _disposed = true;
    await _running;
  }
}
