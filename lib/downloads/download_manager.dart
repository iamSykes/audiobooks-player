import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart' show CancelToken, DioException;
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../core/api/abs_client.dart';
import '../core/api/api_exception.dart';
import '../core/db/database.dart';

/// What a download needs to be listed and played without the server or the
/// library cache.
@immutable
class SavedBook {
  const SavedBook(this.item, this.chapters, this.tracks);

  factory SavedBook.fromJson(String text) {
    final j = jsonDecode(text) as Json;
    List<T> all<T>(String key, T Function(Json) read) => [
      for (final e in (j[key] as List).cast<Json>()) read(e),
    ];
    return SavedBook(
      ItemRow.fromJson(j['item'] as Json),
      all('chapters', ChapterRow.fromJson),
      all('tracks', TrackRow.fromJson),
    );
  }

  final ItemRow item;
  final List<ChapterRow> chapters;
  final List<TrackRow> tracks;

  String toJson() => jsonEncode({
    'item': item.toJson(),
    'chapters': [for (final c in chapters) c.toJson()],
    'tracks': [for (final t in tracks) t.toJson()],
  });

  bool sameFiles(SavedBook other) => listEquals(
    [for (final t in tracks) (t.ino, t.sizeBytes, t.durationS)],
    [for (final t in other.tracks) (t.ino, t.sizeBytes, t.durationS)],
  );
}

/// A downloaded book with its files on this device.
typedef LocalBook = ({SavedBook book, List<StreamTrack> tracks});

/// The download running now. Changes several times a second, so it is not
/// kept in the database.
@immutable
class ActiveDownload {
  const ActiveDownload(
    this.itemId,
    this.received,
    this.total, {
    this.waiting = false,
  });

  final String itemId;
  final int received, total;

  /// Waiting for the connection to come back.
  final bool waiting;

  double get fraction => total <= 0 ? 0 : math.min(1, received / total);
}

/// Saves books to this device, one file at a time, and picks up where it
/// stopped after a pause, a lost connection or a restart.
class DownloadManager {
  DownloadManager({
    required this.db,
    required this._client,
    required this.ensureDetails,
    required this.folder,
    this.fetchCover,
    this.releaseFiles,
  });

  static const _show = Duration(milliseconds: 200);

  final AppDatabase db;
  final AbsClient _client;
  final Future<void> Function(String itemId) ensureDetails;
  final Directory folder;

  /// Stores the cover of a book, so it is there without a connection.
  final Future<Object?> Function(ItemRow item)? fetchCover;

  /// Asks the player to let go of a book whose files are about to go.
  final Future<void> Function(String itemId)? releaseFiles;

  final active = ValueNotifier<ActiveDownload?>(null);
  Future<void>? _worker;
  Future<void>? _fetching;
  String? _current;
  CancelToken? _cancel;
  Completer<void>? _pause;
  bool _again = false, _disposed = false;

  /// Goes on with what was running when the app closed.
  Future<void> start() async {
    await (db.update(db.download)..where((d) => d.status.equals('running')))
        .write(const DownloadCompanion(status: Value('queued')));
    await _sweep();
    _wake();
  }

  /// Removes leftovers of deleted downloads, such as files that were in use.
  Future<void> _sweep() async {
    if (!await folder.exists()) return;
    final known = {
      for (final d in await db.select(db.download).get()) d.itemId,
    };
    await for (final entry in folder.list()) {
      if (entry is Directory && !known.contains(p.basename(entry.path))) {
        await _deleteFolder(entry);
      }
    }
  }

  // ───────────────────────── Requests ─────────────────────────

  /// Queues a book, or tries a failed one again. Returns what went wrong, as
  /// text to show, or null.
  Future<String?> add(String itemId) async {
    // The id becomes a folder name.
    if (!RegExp(r'^[\w-]+$').hasMatch(itemId)) {
      return 'This book cannot be downloaded.';
    }
    try {
      await ensureDetails(itemId);
    } on ApiException catch (e) {
      return e.message;
    }
    final item = await (db.select(
      db.item,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    if (item == null) return 'This book is no longer available.';
    final book = SavedBook(
      item,
      await (db.select(db.chapter)
            ..where((c) => c.itemId.equals(itemId))
            ..orderBy([(c) => OrderingTerm(expression: c.chapterIndex)]))
          .get(),
      await (db.select(db.track)
            ..where((t) => t.itemId.equals(itemId))
            ..orderBy([(t) => OrderingTerm(expression: t.trackIndex)]))
          .get(),
    );
    if (book.tracks.isEmpty) return 'This book has no audio.';

    final old = await _row(itemId);
    if (old != null) {
      if (old.status == 'complete') return null;
      if (SavedBook.fromJson(old.metadata).sameFiles(book)) {
        await resume(itemId);
        return null;
      }
      // The files on the server were replaced, so start over.
      await remove(itemId);
    }
    await db.transaction(() async {
      await db
          .into(db.download)
          .insert(
            DownloadCompanion.insert(
              itemId: itemId,
              status: 'queued',
              itemUpdatedAt: item.updatedAt,
              metadata: book.toJson(),
              totalBytes: Value(
                book.tracks.fold(0, (sum, t) => sum + (t.sizeBytes ?? 0)),
              ),
              requestedAt: DateTime.now().millisecondsSinceEpoch,
            ),
          );
      for (final t in book.tracks) {
        final ending = p.extension(t.filename).toLowerCase();
        await db
            .into(db.downloadFile)
            .insert(
              DownloadFileCompanion.insert(
                itemId: itemId,
                trackIndex: t.trackIndex,
                relativePath:
                    '$itemId/${'${t.trackIndex + 1}'.padLeft(3, '0')}'
                    '${RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(ending) ? ending : ''}',
                status: 'queued',
              ),
            );
      }
    });
    _wake();
    return null;
  }

  Future<void> pause(String itemId) async {
    await _set(itemId, 'paused');
    _stop(itemId);
  }

  Future<void> resume(String itemId) async {
    await _set(itemId, 'queued');
    _wake();
  }

  Future<void> remove(String itemId) async {
    await (db.delete(db.download)..where((d) => d.itemId.equals(itemId))).go();
    if (_current == itemId) {
      _stop(itemId);
      await _fetching;
    }
    await releaseFiles?.call(itemId);
    await _deleteFolder(Directory(p.join(folder.path, itemId)));
  }

  Future<void> setKeep(String itemId, {required bool keep}) =>
      (db.update(db.download)..where((d) => d.itemId.equals(itemId))).write(
        DownloadCompanion(keep: Value(keep)),
      );

  /// Ends a wait for the connection.
  void retryNow() {
    if (_pause case final pause? when !pause.isCompleted) pause.complete();
  }

  /// Deletes books finished since they were downloaded, once the server knows
  /// that they are. [except] is still in use.
  Future<void> deleteFinished({String? except, int olderThanDays = 0}) async {
    final cutoff = olderThanDays <= 0
        ? DateTime.now().millisecondsSinceEpoch
        : DateTime.now()
              .subtract(Duration(days: olderThanDays))
              .millisecondsSinceEpoch;
    final rows = await db
        .customSelect(
          'SELECT d.item_id FROM download d '
          'JOIN progress p ON p.item_id = d.item_id '
          "WHERE d.status = 'complete' AND d.keep = 0 "
          'AND p.is_finished = 1 AND p.dirty = 0 '
          'AND p.finished_at > d.completed_at '
          'AND p.finished_at <= ? '
          'AND NOT EXISTS (SELECT 1 FROM listening_session s '
          'WHERE s.item_id = d.item_id '
          'AND (s.synced_at IS NULL OR s.synced_at < s.updated_at))',
          variables: [Variable(cutoff)],
        )
        .get();
    for (final r in rows) {
      final id = r.read<String>('item_id');
      if (id != except && !_disposed) await remove(id);
    }
  }

  /// Removes oldest non-pinned completed downloads until total size is within
  /// [maxBytes]. Skips [except] (the currently loaded book).
  Future<void> enforceSizeCap(int maxBytes, {String? except}) async {
    if (maxBytes <= 0) return;
    final rows = await db
        .customSelect(
          'SELECT item_id, total_bytes, keep, completed_at FROM download '
          "WHERE status = 'complete' ORDER BY completed_at ASC",
        )
        .get();
    var total = rows.fold<int>(0, (s, r) => s + r.read<int>('total_bytes'));
    for (final r in rows) {
      if (total <= maxBytes || _disposed) break;
      final id = r.read<String>('item_id');
      final keep = r.read<bool>('keep');
      if (keep || id == except) continue;
      total -= r.read<int>('total_bytes');
      await remove(id);
    }
  }

  /// The files of a finished download, or null if it has to be streamed.
  Future<LocalBook?> local(String itemId) async {
    final row = await _row(itemId);
    if (row == null || row.status != 'complete') return null;
    final book = SavedBook.fromJson(row.metadata);
    final files = await _files(itemId);
    var whole = files.length == book.tracks.length;
    for (final f in files) {
      final file = _file(f);
      if (await file.exists() &&
          (f.expectedBytes == null || await file.length() == f.expectedBytes)) {
        continue;
      }
      whole = false;
      await _setFile(f, const DownloadFileCompanion(status: Value('queued')));
    }
    if (!whole) {
      await _set(itemId, 'failed', 'Some files are missing.');
      return null;
    }
    return (
      book: book,
      tracks: [
        for (final (i, t) in book.tracks.indexed)
          StreamTrack(
            Uri.file(_file(files[i]).absolute.path),
            t.startOffsetS,
            t.durationS,
          ),
      ],
    );
  }

  // ───────────────────────── Work ─────────────────────────

  void _wake() {
    if (_disposed) return;
    _again = true;
    _worker ??= _work().whenComplete(() => _worker = null);
  }

  Future<void> _work() async {
    while (_again && !_disposed) {
      _again = false;
      final next =
          await (db.select(db.download)
                ..where((d) => d.status.equals('queued'))
                ..orderBy([(d) => OrderingTerm(expression: d.requestedAt)])
                ..limit(1))
              .getSingleOrNull();
      if (next == null) continue;
      _again = true;
      _current = next.itemId;
      final cancel = _cancel = CancelToken();
      try {
        await (_fetching = _fetch(next, cancel));
      } catch (e, stack) {
        if (_disposed || cancel.isCancelled) continue;
        FlutterError.reportError(
          FlutterErrorDetails(exception: e, stack: stack),
        );
        await _set(next.itemId, 'failed', 'The download did not work.');
      } finally {
        _current = null;
        if (!_disposed) active.value = null;
      }
    }
  }

  void _stop(String itemId) {
    if (_current != itemId) return;
    _cancel?.cancel();
    retryNow();
  }

  Future<void> _fetch(DownloadRow row, CancelToken cancel) async {
    final id = row.itemId;
    final book = SavedBook.fromJson(row.metadata);
    final tracks = book.tracks;
    final files = await _files(id);
    // Nothing to do if it was paused or deleted in this moment.
    final begun =
        await (db.update(db.download)
              ..where((d) => d.itemId.equals(id) & d.status.equals('queued')))
            .write(const DownloadCompanion(status: Value('running')));
    if (begun == 0 || cancel.isCancelled) return;
    if (book.item.hasCover) unawaited(fetchCover?.call(book.item));
    await Directory(p.join(folder.path, id)).create(recursive: true);

    var done = 0;
    final watch = Stopwatch()..start();
    void show(int received, {bool now = false, bool waiting = false}) {
      if (_disposed || cancel.isCancelled) return;
      if (!now && watch.elapsed < _show) return;
      watch.reset();
      active.value = ActiveDownload(
        id,
        done + received,
        row.totalBytes,
        waiting: waiting,
      );
    }

    for (final (i, f) in files.indexed) {
      var failures = 0;
      while (true) {
        if (cancel.isCancelled || _disposed) return;
        var received = 0;
        try {
          done += await _fetchFile(f, tracks[i], cancel, (n) {
            if (n > received && received > 0) failures = 0;
            show(received = n);
          });
          break;
        } on ApiException catch (e) {
          if (cancel.isCancelled || _disposed) return;
          if (e.error case ApiError.notFound || ApiError.forbidden) {
            return _set(id, 'failed', e.message);
          }
        } on FileSystemException catch (e) {
          if (cancel.isCancelled || _disposed) return;
          final code = e.osError?.errorCode;
          return _set(
            id,
            'failed',
            // "Disk full" on Windows and on Android.
            code == 112 || code == 28
                ? 'There is not enough space on this device.'
                : 'The files could not be saved on this device.',
          );
        }
        // The connection: wait, longer each time, or until it is back.
        show(received, now: true, waiting: true);
        final pause = _pause = Completer<void>();
        final timer = Timer(
          Duration(seconds: math.min(300, 2 << math.min(failures++, 8))),
          retryNow,
        );
        await pause.future;
        timer.cancel();
        show(received, now: true);
      }
    }
    if (cancel.isCancelled || _disposed) return;
    await (db.update(
      db.download,
    )..where((d) => d.itemId.equals(id) & d.status.equals('running'))).write(
      DownloadCompanion(
        status: const Value('complete'),
        completedAt: Value(_client.clock.now()),
        totalBytes: Value(done),
        lastError: const Value(null),
      ),
    );
  }

  /// Fetches what is missing of one file and returns its size.
  Future<int> _fetchFile(
    DownloadFileRow f,
    TrackRow track,
    CancelToken cancel,
    void Function(int received) progress,
  ) async {
    final target = _file(f), part = File('${target.path}.part');
    if (f.status == 'complete' && await target.exists()) return target.length();

    // The row in hand may be older than what the last try found out.
    var expected = (await _files(f.itemId))
        .where((r) => r.trackIndex == f.trackIndex)
        .firstOrNull
        ?.expectedBytes;
    var from = await part.exists() ? await part.length() : 0;
    if (from > 0 && from == expected) return _keep(f, part, target, from);
    if (expected == null || from > expected) from = 0;

    final body = await _client.file(
      f.itemId,
      track.ino,
      from: from,
      cancel: cancel,
    );
    final range = RegExp(r'bytes (\d+)-\d+/(\d+)')
        .firstMatch(body.headers['content-range']?.firstOrNull ?? '');
    if (body.statusCode == 206 &&
        (range == null ||
            int.parse(range[1]!) != from ||
            int.parse(range[2]!) != expected)) {
      // The file was changed meanwhile, so the first part is worthless.
      unawaited(body.stream.listen(null).cancel());
      await part.delete();
      throw const ApiException(ApiError.unexpected, 'file changed');
    }
    if (body.statusCode != 206) {
      from = 0;
      expected = int.tryParse(
        body.headers['content-length']?.firstOrNull ?? '',
      );
      await _setFile(f, DownloadFileCompanion(expectedBytes: Value(expected)));
    }

    var received = from;
    final out = await part.open(
      mode: from > 0 ? FileMode.writeOnlyAppend : FileMode.writeOnly,
    );
    try {
      await for (final bytes in body.stream) {
        if (cancel.isCancelled || _disposed) {
          throw const ApiException(ApiError.unreachable, 'stopped');
        }
        await out.writeFrom(bytes);
        progress(received += bytes.length);
      }
    } on FileSystemException {
      rethrow;
    } on Exception catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        ApiError.unreachable,
        e is DioException ? e.type.name : 'broken off',
      );
    } finally {
      await out.close();
    }
    if (expected != null && received != expected) {
      throw const ApiException(ApiError.unreachable, 'incomplete');
    }
    return _keep(f, part, target, received);
  }

  Future<int> _keep(DownloadFileRow f, File part, File target, int size) async {
    await part.rename(target.path);
    await _setFile(
      f,
      DownloadFileCompanion(
        status: const Value('complete'),
        expectedBytes: Value(size),
        receivedBytes: Value(size),
      ),
    );
    return size;
  }

  // ───────────────────────── Small things ─────────────────────────

  Future<String?> title(String itemId) async {
    final row = await _row(itemId);
    return row == null ? null : SavedBook.fromJson(row.metadata).item.title;
  }

  Future<DownloadRow?> _row(String itemId) => (db.select(
    db.download,
  )..where((d) => d.itemId.equals(itemId))).getSingleOrNull();

  Future<List<DownloadFileRow>> _files(String itemId) =>
      (db.select(db.downloadFile)
            ..where((f) => f.itemId.equals(itemId))
            ..orderBy([(f) => OrderingTerm(expression: f.trackIndex)]))
          .get();

  File _file(DownloadFileRow f) =>
      File(p.joinAll([folder.path, ...f.relativePath.split('/')]));

  Future<void> _set(String itemId, String status, [String? error]) =>
      (db.update(db.download)..where((d) => d.itemId.equals(itemId))).write(
        DownloadCompanion(status: Value(status), lastError: Value(error)),
      );

  Future<void> _setFile(DownloadFileRow f, DownloadFileCompanion change) =>
      (db.update(db.downloadFile)..where(
            (t) =>
                t.itemId.equals(f.itemId) & t.trackIndex.equals(f.trackIndex),
          ))
          .write(change);

  /// Windows cannot delete a file the player has only just let go of. What
  /// still remains is removed at the next start.
  static Future<void> _deleteFolder(Directory folder) async {
    for (var i = 0; i < 5; i++) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
        return;
      } on FileSystemException catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _cancel?.cancel();
    retryNow();
    await _worker;
    active.dispose();
  }
}
