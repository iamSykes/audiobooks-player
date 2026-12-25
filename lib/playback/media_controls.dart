import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../core/db/database.dart';
import 'book_player.dart';

/// Connects the player to the media keys and the media overlay of Windows.
/// The other side is in windows/runner.
///
/// The overlay shows the current chapter, like the player's own scrubber.
class MediaControls {
  MediaControls(this._player, this._cover) {
    channel.setMethodCallHandler(_pressed);
    _player
      ..addListener(_update)
      ..position.addListener(_moved);
  }

  static const channel = MethodChannel('audiobooks/media');

  final BookPlayer _player;
  final Future<File?> Function(ItemRow item) _cover;

  Object? _shown;
  double _position = 0;
  DateTime _at = DateTime(0);
  String? _coverOf, _coverPath;

  Future<void> _pressed(MethodCall call) async {
    switch (call.method) {
      case 'play':
        await _player.play();
      case 'pause':
        await _player.pause();
      case 'next':
        if (_player.mediaButtonMode == MediaButtonMode.chapters) {
          await _player.nextChapter();
        } else {
          await _player.skip(_player.skipForwardSeconds.toDouble());
        }
      case 'previous':
        if (_player.mediaButtonMode == MediaButtonMode.chapters) {
          await _player.previousChapter();
        } else {
          await _player.skip(-_player.skipBackSeconds.toDouble());
        }
      case 'seek':
        final book = _player.book;
        if (book == null) return;
        final start = book.chapters[_player.chapter].startS;
        await _player.seek(start + (call.arguments as num), undoable: true);
    }
  }

  /// Windows does not count along by itself, so tell it now and then, and at
  /// once after a jump.
  void _moved() {
    final passed = DateTime.now().difference(_at);
    final expected = _position + passed.inMilliseconds / 1000 * _player.speed;
    if (passed > const Duration(seconds: 5) ||
        (_player.position.value - expected).abs() > 2) {
      _shown = null;
      _update();
    }
  }

  void _update() {
    final book = _player.book;
    final now = (book, _player.chapter, _player.playing, _coverPath);
    if (now == _shown) return;
    _shown = now;
    if (book == null) return _send('clear');
    _position = _player.position.value;
    _at = DateTime.now();
    final chapter = book.chapters[_player.chapter];
    _send('update', {
      'title': book.item.title,
      'author': book.item.authorDisplay ?? '',
      'chapter': chapter.title,
      'cover': _coverPath ?? '',
      'playing': _player.playing,
      'position': _position - chapter.startS,
      'duration': chapter.endS - chapter.startS,
    });
    if (_coverOf != book.item.id) unawaited(_loadCover(book.item));
  }

  Future<void> _loadCover(ItemRow item) async {
    _coverOf = item.id;
    _coverPath = null;
    final file = item.hasCover ? await _cover(item) : null;
    if (_coverOf != item.id) return;
    _coverPath = file?.absolute.path;
    _update();
  }

  void _send(String method, [Object? arguments]) => unawaited(
    channel
        .invokeMethod<void>(method, arguments)
        // Playing matters more than the overlay.
        .catchError(
          (_) {},
          test: (e) => e is PlatformException || e is MissingPluginException,
        ),
  );

  void dispose() {
    _player
      ..removeListener(_update)
      ..position.removeListener(_moved);
    channel.setMethodCallHandler(null);
    _coverOf = null;
    _send('clear');
  }
}
