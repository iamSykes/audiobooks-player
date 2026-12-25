import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/api/abs_client.dart';
import '../core/api/api_exception.dart';
import 'library_sync.dart';

/// Listens for changes made on the server or on other devices.
///
/// Events can be missed while disconnected, so every reconnection also asks
/// for a normal sync.
class LiveUpdates {
  LiveUpdates(
    this._client,
    this._sync, {
    this.onConnected,
    this.onPlaylist,
    this.onProgressEvent,
  });

  static const _events = [
    'item_added',
    'item_updated',
    'items_added',
    'items_updated',
    'item_removed',
    'user_updated',
    'user_item_progress_updated',
    'collection_added',
    'collection_updated',
    'collection_removed',
    'playlist_added',
    'playlist_updated',
    'playlist_removed',
    'library_added',
    'library_updated',
    'library_removed',
  ];

  final AbsClient _client;
  final LibrarySync _sync;
  final void Function()? onConnected;

  /// Told the name of each playlist that was added, changed or removed.
  final void Function(Object? name)? onPlaylist;

  /// Told when another device updates progress for an item.
  final void Function(String itemId, Json payload)? onProgressEvent;
  final connected = ValueNotifier(false);
  io.Socket? _socket;
  bool _wasConnected = false;
  bool _triedRefresh = false;
  bool _disposed = false;
  Future<void> _queue = Future.value();

  void start() {
    final base = _client.baseUrl;
    final socket = _socket = io.io(
      base.origin,
      io.OptionBuilder()
          .setPath('${base.path}/socket.io')
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );
    socket.onConnect((_) => socket.emit('auth', _client.accessToken));
    socket.on('init', (_) {
      if (_disposed) return;
      _triedRefresh = false;
      connected.value = true;
      if (_wasConnected) unawaited(_sync.syncAll());
      _wasConnected = true;
      onConnected?.call();
    });
    socket.on('auth_failed', (_) => unawaited(_renewAndRetry()));
    socket.onDisconnect((_) {
      if (!_disposed) connected.value = false;
    });
    for (final name in _events) {
      // One at a time, in the order they arrived.
      socket.on(name, (data) {
        _queue = _queue.then((_) => _apply(name, data));
      });
    }
    socket.connect();
  }

  Future<void> _apply(String name, Object? data) async {
    if (!_disposed && name.startsWith('playlist_') && data is Map) {
      onPlaylist?.call(data['name']);
    }
    if (!_disposed &&
        name == 'user_item_progress_updated' &&
        data is Map<String, dynamic>) {
      final inner = data['data'];
      final itemId = inner is Map ? inner['libraryItemId'] : data['libraryItemId'];
      if (itemId is String) onProgressEvent?.call(itemId, data);
    }
    try {
      await _sync.applyEvent(name, data);
    } on ApiException catch (_) {
      // The next full sync will catch up.
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
    }
  }

  /// The access token usually expired while the app was asleep.
  Future<void> _renewAndRetry() async {
    if (_triedRefresh || _disposed) return;
    _triedRefresh = true;
    try {
      await _client.refresh();
      if (!_disposed) _socket?.emit('auth', _client.accessToken);
    } on ApiException catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _socket?.dispose();
    connected.dispose();
  }
}
