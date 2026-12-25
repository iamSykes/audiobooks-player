import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/api/abs_client.dart';
import '../core/api/api_exception.dart';
import '../core/db/database.dart';
import '../core/update/update_source.dart';
import 'library_store.dart';
import 'planned_store.dart';
import 'progress_store.dart';

/// Sends listening, positions and bookmarks to the server, and settles cases
/// where another device changed the same book.
///
/// The server simply keeps whatever has the later time. Before sending, this
/// compares both sides with the last state they agreed on, so the position
/// that loses can still be offered to the listener.
class ProgressSync {
  ProgressSync(this._client, this.store, {this.onSent})
    : _library = LibraryStore(store.db);

  final AbsClient _client;
  final ProgressStore store;

  /// Runs whenever the server has everything.
  final void Function()? onSent;
  final LibraryStore _library;
  late final planned = PlannedStore(store.db);

  /// Changes made this close together are the same listening, seen twice.
  static const _sameMoment = 60 * 1000;

  /// Positions this close are not worth asking about.
  static const _samePlace = 30.0;

  /// The times of what was sent. If an answer got lost, this is how our own
  /// change is told apart from another device's.
  final _sent = <String, Set<int>>{};

  Future<bool>? _running;
  Future<void>? _loaded;
  bool _again = false, _disposed = false;
  Timer? _retry;
  int _failures = 0;
  Json? _device;

  int get now => _client.clock.now();

  /// Must finish before anything is saved, so the clock correction from the
  /// last connection also applies offline.
  Future<void> load() => _loaded ??= _load();

  Future<void> _load() async {
    final saved = int.tryParse(await store.setting('clock_offset') ?? '');
    if (saved != null && _client.clock.offset == 0) {
      _client.clock.offset = saved;
    }
    _client.clock.onChanged = (offset) {
      if (!_disposed) unawaited(store.saveSetting('clock_offset', '$offset'));
    };
    await store.prune(now);
  }

  Future<Json> deviceInfo() async {
    if (_device != null) return _device!;
    var id = await store.setting('device_id');
    if (id == null) {
      id = const Uuid().v4();
      await store.saveSetting('device_id', id);
    }
    return _device = {
      'deviceId': id,
      'clientName': 'Audiobooks',
      'clientVersion': appVersion,
      'model': Platform.isWindows ? 'Windows' : Platform.operatingSystem,
    };
  }

  /// Sends everything that is waiting. True if nothing is left to send. Calls
  /// during a run lead to one more run.
  Future<bool> push() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<bool> _loop() async {
    _retry?.cancel();
    await load();
    var ok = true;
    do {
      _again = false;
      if (_disposed) return false;
      try {
        ok = await _pushOnce();
        if (ok) _failures = 0;
      } on ApiException catch (_) {
        ok = false;
      } catch (e, stack) {
        if (_disposed) return false; // The database closed underneath.
        FlutterError.reportError(
          FlutterErrorDetails(exception: e, stack: stack),
        );
        ok = false;
      }
    } while (_again && ok);
    if (ok && !_disposed) onSent?.call();
    if (!ok && !_disposed) {
      final wait = math.min(300, 5 << math.min(_failures++, 6));
      _retry = Timer(Duration(seconds: wait), () => unawaited(push()));
    }
    return ok;
  }

  Future<bool> _pushOnce() async {
    final changed = {for (final p in await store.unsentProgress()) p.itemId: p};
    final sessions = await store.unsentSessions();
    if (changed.isNotEmpty || sessions.isNotEmpty) {
      final remote = await _remote(changed.keys.toList());
      if (_disposed) return false;
      for (final p in changed.values.toList()) {
        final r = remote[p.itemId];
        if (r != null && await _remoteWins(p, r)) changed.remove(p.itemId);
      }
      if (!await _sendSessions(sessions, changed)) return false;
      for (final p in changed.values) {
        if (_disposed) return false;
        await _sendProgress(p, remote[p.itemId]);
      }
    }
    await _sendHides();
    await _sendBookmarks();
    for (final change in await planned.unsent()) {
      if (_disposed) return false;
      await _sendPlanned(change);
    }
    // A hundred sessions at a time.
    if (sessions.length == 100) _again = true;
    return true;
  }

  Future<Map<String, Json>> _remote(List<String> ids) async {
    if (ids.isEmpty) return const {};
    if (ids.length <= 3) {
      return {for (final id in ids) id: ?await _client.progress(id)};
    }
    final all = (await _client.me())['mediaProgress'] as List? ?? const [];
    return {
      for (final p in all.whereType<Json>())
        if (p['episodeId'] == null && ids.contains(p['libraryItemId']))
          p['libraryItemId'] as String: p,
    };
  }

  /// Settles a book changed here. True if the server's version was taken.
  Future<bool> _remoteWins(ProgressRow here, Json there) async {
    final at = (there['lastUpdate'] as num).toInt();
    final position = (there['currentTime'] as num? ?? 0).toDouble();
    final finished = there['isFinished'] == true;
    if (at <= (here.baseUpdatedAt ?? -1) ||
        (_sent[here.itemId]?.contains(at) ?? false)) {
      return false; // Nothing new there.
    }
    final samePlace =
        finished == here.isFinished &&
        (finished || (position - here.positionS).abs() < _samePlace);
    final keepLocal = here.updatedAt >= at;
    if (!samePlace && (here.updatedAt - at).abs() > _sameMoment) {
      await store.addConflict(
        itemId: here.itemId,
        keptLocal: keepLocal,
        local: {
          'position': here.positionS,
          'finished': here.isFinished,
          'finishedAt': here.finishedAt,
          'at': here.updatedAt,
        },
        remote: {
          'position': position,
          'finished': finished,
          'finishedAt': there['finishedAt'],
          'at': at,
        },
        now: now,
      );
    }
    if (keepLocal) return false;
    // False if the listener did something just now: then theirs is newer.
    return store.takeRemote(here, there);
  }

  /// Returns false if the server had trouble with a session.
  Future<bool> _sendSessions(
    List<ListeningSessionRow> sessions,
    Map<String, ProgressRow> changed,
  ) async {
    if (sessions.isEmpty) return true;
    final times = {
      for (final s in sessions)
        s.id: _sendable(s.updatedAt, changed[s.itemId]?.baseUpdatedAt),
    };
    for (final s in sessions) {
      _remember(s.itemId, times[s.id]!);
    }
    final results = await _client.sendSessions([
      for (final s in sessions)
        {
          'id': s.id,
          'libraryItemId': s.itemId,
          'bookId': s.mediaId,
          'episodeId': null,
          'mediaType': 'book',
          'displayTitle': s.displayTitle,
          'displayAuthor': s.displayAuthor,
          'duration': s.durationS,
          'playMethod': s.playMethod,
          'mediaPlayer': 'audiobooks',
          'startTime': s.startPositionS,
          'currentTime': s.positionS,
          'timeListening': s.listenedS,
          'startedAt': s.startedAt,
          'updatedAt': times[s.id],
        },
    ], await deviceInfo());
    if (_disposed) return false;
    var ok = true;
    final byId = {for (final r in results) r['id']: r};
    for (final s in sessions) {
      final r = byId[s.id];
      if (r != null && r['success'] == true) {
        await store.sessionSent(s);
        final p = changed[s.itemId];
        if (p != null && p.updatedAt == s.updatedAt) {
          if (r['progressSynced'] == true) {
            await store.agreed(p);
          } else {
            // Another device got in between. Look again and settle it.
            _again = true;
          }
          changed.remove(s.itemId);
        }
      } else if (r?['statusCode'] == 403) {
        await store.sessionRefused(s.id, 'forbidden');
        changed.remove(s.itemId);
      } else if ('${r?['error']}'.contains('not found')) {
        await store.sessionRefused(s.id, 'gone');
        changed.remove(s.itemId);
      } else {
        ok = false;
      }
    }
    return ok;
  }

  /// For changes that no listening session carries: moving while paused, and
  /// marking as finished or not finished.
  Future<void> _sendProgress(ProgressRow p, Json? there) async {
    final time = _sendable(p.updatedAt, p.baseUpdatedAt);
    _remember(p.itemId, time);
    final was = there?['isFinished'] == true;
    final at = {'lastUpdate': time};
    try {
      if (p.isFinished) {
        await _client.setProgress(p.itemId, {
          'isFinished': true,
          'finishedAt': p.finishedAt,
          'duration': p.durationS,
          ...at,
        });
      } else {
        // The server goes back to the start when a book is un-finished, so
        // the position needs a request of its own.
        if (was) {
          await _client.setProgress(p.itemId, {'isFinished': false, ...at});
        }
        if (!was || p.positionS > 0) {
          await _client.setProgress(p.itemId, {
            'currentTime': p.positionS,
            'duration': p.durationS,
            'progress': p.durationS > 0
                ? (p.positionS / p.durationS).clamp(0, 1)
                : 0,
            ...at,
          });
        }
      }
      if (!_disposed) await store.agreed(p);
    } on ApiException catch (e) {
      final reason = _refusal(e);
      if (reason == null) rethrow;
      await store.progressRefused(p.itemId, reason, now);
    }
  }

  /// Hides or restores a book on Continue Listening locally and syncs it.
  Future<void> hideFromContinue(
    String itemId, {
    required bool hidden,
  }) async {
    await load();
    await store.setHidden(itemId, hidden: hidden, now: now);
    unawaited(push());
  }

  Future<void> _sendHides() async {
    for (final o in await store.unsentHides()) {
      if (_disposed) return;
      final j = jsonDecode(o.payload) as Json;
      final item = j['item'] as String;
      final hidden = j['hidden'] == true;
      try {
        await _client.setProgress(item, {'hideFromContinueListening': hidden});
        if (_disposed) return;
        await store.hideSent(o);
      } on ApiException catch (e) {
        final reason = _refusal(e);
        if (reason == null) rethrow;
        await store.bookmarkRefused(o, reason);
      }
    }
  }

  Future<void> _sendBookmarks() async {
    for (final o in await store.unsentBookmarks()) {
      if (_disposed) return;
      final j = jsonDecode(o.payload) as Json;
      final item = j['item'] as String, time = j['time'] as int;
      try {
        if (o.kind == 'bookmark.delete') {
          await _client.deleteBookmark(item, time);
        } else {
          await _client.putBookmark(item, time, j['title'] as String);
        }
        if (_disposed) return;
        await store.bookmarkSent(o);
      } on ApiException catch (e) {
        final reason = _refusal(e);
        if (reason == null) rethrow;
        await store.bookmarkRefused(o, reason);
      }
    }
  }

  /// Brings the playlist of one library in line with the shelf here, keeping
  /// what other devices changed.
  Future<void> _sendPlanned(PlannedChange change) async {
    final library = change.libraryId;
    try {
      final sent = await planned.ids(library);
      final gone = await planned.removed(sent);
      final playlist = (await _client.playlists(library))
          .where((p) => p['name'] == plannedName)
          .firstOrNull;
      final there = [
        for (final i in (playlist?['items'] as List? ?? const []))
          if (i is Json && i['libraryItemId'] is String)
            i['libraryItemId'] as String,
      ];
      var result = mergePlanned(
        base: change.base,
        here: [
          for (final id in sent)
            if (!gone.contains(id)) id,
        ],
        there: there,
      );
      var id = playlist?['id'] as String?;
      final refused = <String>{};
      Future<void> add(List<String> books) async {
        try {
          if (id == null) {
            id = await _client.createPlaylist(library, plannedName, books);
          } else {
            await _client.addToPlaylist(id!, books);
          }
        } on ApiException catch (e) {
          if (!e.isRejected) rethrow;
          // It no longer has one of them. Find out which.
          if (books.length == 1) {
            refused.add(books.single);
            return;
          }
          for (final book in books) {
            await add([book]);
          }
        }
      }

      final missing = [
        for (final book in result)
          if (!there.contains(book)) book,
      ];
      if (missing.isNotEmpty) await add(missing);
      final extra = [
        for (final book in there)
          if (!result.contains(book)) book,
      ];
      if (extra.isNotEmpty) await _client.removeFromPlaylist(id!, extra);
      result = [
        for (final book in result)
          if (!refused.contains(book)) book,
      ];
      final order = [
        ...there.where((book) => !extra.contains(book)),
        ...missing.where((book) => !refused.contains(book)),
      ];
      if (!listEquals(order, result)) await _client.orderPlaylist(id!, result);
      if (!_disposed) await planned.accepted(change, sent, result, now);
    } on ApiException catch (e) {
      if (e.error != ApiError.forbidden) rethrow;
      await store.bookmarkRefused(change.row, 'forbidden');
    }
  }

  /// Changes the planned shelf and sends it.
  Future<T> editPlanned<T>(
    Future<T> Function(PlannedStore store, int now) edit,
  ) async {
    await load();
    final result = await edit(planned, now);
    unawaited(push());
    return result;
  }

  static String? _refusal(ApiException e) => switch (e.error) {
    ApiError.notFound => 'gone',
    ApiError.forbidden => 'forbidden',
    _ => null,
  };

  /// A time in the future would beat every other device, so it is only sent if
  /// the server itself already has one.
  int _sendable(int updatedAt, int? base) =>
      math.min(updatedAt, math.max(now, (base ?? 0) + 1));

  void _remember(String itemId, int at) =>
      _sent.putIfAbsent(itemId, () => {}).add(at);

  /// Gets the latest position before a book is played, so listening goes on
  /// where another device stopped. Does nothing without a connection.
  Future<void> refresh(String itemId) async {
    try {
      await load();
      if ((await store.progress(itemId))?.dirty ?? false) {
        await push();
        return;
      }
      final there = await _client.progress(itemId);
      if (there != null && !_disposed) await _library.saveProgress(there);
    } on ApiException catch (_) {}
  }

  Future<void> setFinished(
    String itemId, {
    required bool finished,
    int? finishedAt,
  }) async {
    await load();
    await store.setFinished(
      itemId,
      finished: finished,
      now: now,
      finishedAt: finishedAt,
    );
    unawaited(push());
  }

  Future<void> addBookmark(String itemId, int time, String title) async {
    await store.saveBookmark(itemId, time, title, now);
    unawaited(push());
  }

  Future<void> deleteBookmark(String itemId, int time) async {
    await store.deleteBookmark(itemId, time, now);
    unawaited(push());
  }

  Future<void> retryRefused() async {
    await store.retryRefused();
    await push();
  }

  /// Lets a run in progress finish, so nothing uses the database afterwards.
  Future<void> dispose() async {
    _disposed = true;
    _retry?.cancel();
    _client.clock.onChanged = null;
    await _running;
  }
}
