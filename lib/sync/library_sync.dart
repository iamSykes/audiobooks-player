import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api/abs_client.dart';
import '../core/api/api_exception.dart';
import 'library_store.dart';

@immutable
class SyncStatus {
  const SyncStatus({
    this.running = false,
    this.message,
    this.progress,
    this.error,
    this.lastSuccess,
  });

  final bool running;
  final String? message;

  /// 0 to 1, or null when unknown.
  final double? progress;
  final String? error;
  final DateTime? lastSuccess;
}

/// Keeps the local cache in step with the server.
///
/// The server cannot say what changed since a given time, so the light list is
/// read in full and compared. For large libraries that takes minutes. There, a
/// quick look at the newest books is enough most of the time, and the full
/// read happens once a day or when asked for.
class LibrarySync {
  LibrarySync(
    this._client,
    this._store, {
    this.pageSize = 500,
    this.detailBatch = 50,
    this.largeLibrary = 5000,
    this.largePage = 5000,
  });

  final AbsClient _client;
  final LibraryStore _store;
  final int pageSize;
  final int detailBatch;

  /// Above this many books, a full read is not done at every start.
  final int largeLibrary;

  /// Page size for those. The server spends most of its time on finding where
  /// a page starts, however small the page is. Must be a multiple of
  /// [pageSize].
  final int largePage;

  final status = ValueNotifier(const SyncStatus());
  Future<void>? _running;
  bool _again = false, _full = false;
  bool _disposed = false;

  /// Brings everything up to date. A call during a sync asks for one more run
  /// afterwards. With [full], large libraries are read completely as well.
  Future<void> syncAll({bool full = false}) {
    _full |= full;
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      final full = _full;
      _full = false;
      await _syncOnce(full);
    } while (_again && !_disposed);
  }

  Future<void> _syncOnce(bool full) async {
    _report('Checking your libraries');
    try {
      final libraries = await _store.saveLibraries(await _client.libraries());
      final asked = _client.clock.now();
      await _store.saveUser(await _client.me(), askedAt: asked);
      // First what someone is most likely to open: a full read can take long.
      await _fetchDetails(await _store.startedButMissing());
      for (final id in libraries) {
        if (_disposed) return;
        if (full || !await _quickCheck(id)) await _crawl(id);
        if (_disposed) return;
        await refreshShelves(id);
      }
      await _fetchDetails(
        await _store.itemsNeedingDetails(smallLibrary: largeLibrary),
      );
      _set(SyncStatus(lastSuccess: DateTime.now()));
    } on ApiException catch (e) {
      _set(SyncStatus(error: e.message, lastSuccess: status.value.lastSuccess));
    } catch (e, stack) {
      // Closing the app mid-sync also ends up here.
      if (_disposed) return;
      // Unexpected data must not take the app down; what is cached still works.
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      _set(
        SyncStatus(
          error: 'Part of the library could not be read.',
          lastSuccess: status.value.lastSuccess,
        ),
      );
    }
  }

  /// Stores the newest books of a large library. True if it is then complete.
  Future<bool> _quickCheck(String libraryId) async {
    final before = await _store.crawlState(libraryId);
    final crawledAt = before.crawledAt;
    if (before.count <= largeLibrary ||
        crawledAt == null ||
        DateTime.now().millisecondsSinceEpoch - crawledAt >
            const Duration(days: 1).inMilliseconds) {
      return false;
    }
    final newest = await _client.libraryItems(
      libraryId,
      page: 0,
      limit: pageSize,
      newestFirst: true,
    );
    await _store.saveItems(
      newest.items,
      seenAt: await _store.nextCrawlId(),
      full: false,
    );
    return (await _store.crawlState(libraryId)).count == newest.total;
  }

  Future<void> _crawl(String libraryId) async {
    // Oldest first, so books added meanwhile only extend the end. A removal
    // shifts later pages and may hide a book from us: then start again, and if
    // it keeps happening, treat nothing as missing. Large libraries get one
    // try, because the next sync is soon enough.
    var largePages = largePage > pageSize;
    for (var attempt = 0; attempt < 3 && !_disposed; attempt++) {
      final crawlId = await _store.nextCrawlId();
      final seen = <String>{};
      var total = 0;
      var steady = true;
      var size = pageSize, offset = 0;
      Future<ItemPage> read() =>
          _client.libraryItems(libraryId, page: offset ~/ size, limit: size);
      var request = read();
      while (!_disposed) {
        final ItemPage result;
        try {
          result = await request;
        } on ApiException catch (_) {
          // Too much at once for this server, or for a proxy before it.
          if (size == pageSize) rethrow;
          size = pageSize;
          largePages = false;
          request = read();
          continue;
        }
        if (_disposed) return;
        if (result.total < total) steady = false;
        total = result.total;
        final last = result.items.isEmpty || offset + size >= total;
        if (!last) {
          if (largePages && size == pageSize && total > largeLibrary) {
            // The small page shows something at once. Now again, but large.
            size = largePage;
          } else {
            offset += size;
          }
          // The server can look for the next page while this one is stored.
          // An error is dealt with when its turn comes.
          request = read()..ignore();
        }
        await _store.saveItems(result.items, seenAt: crawlId, full: false);
        seen.addAll(result.items.map((i) => i['id'] as String));
        _report(
          'Reading your library',
          total == 0 ? null : seen.length / total,
        );
        if (last) break;
      }
      if (_disposed) return;
      if (steady && seen.length == total) {
        await _store.markMissing(libraryId, crawlId);
        return;
      }
      if (total > largeLibrary) return;
    }
  }

  /// Fetches chapters and files for a book about to be shown.
  Future<void> ensureDetails(String itemId) async {
    if (await _store.needsDetails(itemId)) await _fetchBatch([itemId]);
  }

  Future<void> refreshShelves(String libraryId) async {
    final collections = await _client.collections(libraryId);
    final playlists = await _client.playlists(libraryId);
    if (_disposed) return;
    await _store.saveShelves(
      libraryId,
      collections: collections,
      playlists: playlists,
    );
  }

  Future<void> _fetchDetails(List<String> ids) async {
    for (var i = 0; i < ids.length && !_disposed; i += detailBatch) {
      _report('Fetching chapters and details', i / ids.length);
      final end = i + detailBatch < ids.length ? i + detailBatch : ids.length;
      await _fetchBatch(ids.sublist(i, end));
    }
  }

  Future<void> _fetchBatch(List<String> ids) async {
    if (ids.isEmpty || _disposed) return;
    try {
      final items = await _client.itemDetails(ids);
      if (_disposed) return;
      await _store.saveItems(
        items,
        seenAt: await _store.nextCrawlId(),
        full: true,
      );
    } on ApiException catch (e) {
      if (e.error != ApiError.forbidden) rethrow;
      if (ids.length == 1) return _store.markRemoved(ids.single);
      final half = ids.length ~/ 2;
      await _fetchBatch(ids.sublist(0, half));
      await _fetchBatch(ids.sublist(half));
    }
  }

  /// Applies a live event from the server.
  Future<void> applyEvent(String name, Object? data) async {
    if (_disposed) return;
    switch (name) {
      case 'item_added' || 'item_updated' when data is Json:
        await _saveLive([data]);
      case 'items_added' || 'items_updated' when data is List:
        await _saveLive(data.whereType<Json>().toList());
      case 'item_removed' when data is Json && data['id'] is String:
        await _store.markRemoved(data['id'] as String);
      case 'user_item_progress_updated'
          when data is Json && data['data'] is Json:
        await _store.saveProgress(data['data'] as Json);
      case 'user_updated' when data is Json && data['mediaProgress'] is List:
        await _store.saveUser(data, askedAt: _client.clock.now() - 60000);
      case 'collection_added' ||
              'collection_updated' ||
              'collection_removed' ||
              'playlist_added' ||
              'playlist_updated' ||
              'playlist_removed'
          when data is Json && data['libraryId'] is String:
        await refreshShelves(data['libraryId'] as String);
      case 'library_added' || 'library_updated' || 'library_removed':
        await syncAll();
    }
  }

  Future<void> _saveLive(List<Json> items) async =>
      _store.saveItems(items, seenAt: await _store.nextCrawlId(), full: true);

  void _report(String message, [double? progress]) => _set(
    SyncStatus(
      running: true,
      message: message,
      progress: progress,
      lastSuccess: status.value.lastSuccess,
    ),
  );

  void _set(SyncStatus s) {
    if (!_disposed) status.value = s;
  }

  void dispose() {
    _disposed = true;
    status.dispose();
  }
}
