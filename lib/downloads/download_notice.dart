import 'dart:async';

import '../core/android.dart';
import 'download_manager.dart';

/// Tells Android that a download is running, so it keeps the app alive and
/// shows how far it is. The other side is DownloadService.kt.
class DownloadNotice {
  DownloadNotice(this._downloads) {
    _downloads.active.addListener(_changed);
  }

  /// Between two books there is a short gap, and Android does not always let
  /// the service start again from the background.
  static const _gap = Duration(seconds: 3);
  static const _every = Duration(seconds: 1);

  final DownloadManager _downloads;
  Timer? _end;
  Object? _shown;
  DateTime _at = DateTime(0);
  String? _titleOf;
  String _title = '';
  bool _running = false, _waiting = false, _disposed = false;

  void _changed() {
    final now = _downloads.active.value;
    if (now == null) {
      if (_running) _end ??= Timer(_gap, _stop);
      return;
    }
    _end?.cancel();
    _end = null;
    final percent = now.waiting ? -1 : (now.fraction * 100).floor();
    final state = (now.itemId, percent);
    // A new book, and losing or finding the connection, show at once.
    final small = _titleOf == now.itemId && now.waiting == _waiting && _running;
    if (state == _shown || (small && DateTime.now().difference(_at) < _every)) {
      return;
    }
    _shown = state;
    _waiting = now.waiting;
    _at = DateTime.now();
    unawaited(_show(now.itemId, percent));
  }

  Future<void> _show(String itemId, int percent) async {
    if (!_running) {
      _running = true;
      tellAndroid('askForNotifications');
    }
    if (_titleOf != itemId) {
      final title = await _downloads.title(itemId) ?? '';
      if (_disposed || _downloads.active.value?.itemId != itemId) return;
      _titleOf = itemId;
      _title = title;
    }
    tellAndroid('downloading', {'title': _title, 'percent': percent});
  }

  void _stop() {
    _end?.cancel();
    _end = null;
    _shown = null;
    if (!_running) return;
    _running = false;
    tellAndroid('downloaded');
  }

  void dispose() {
    _downloads.active.removeListener(_changed);
    _disposed = true;
    _stop();
  }
}
