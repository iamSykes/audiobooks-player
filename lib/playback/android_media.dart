import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';

import '../core/android.dart';
import '../core/db/database.dart';
import 'book_player.dart';

/// Connects the player to Android: the notification, the lock screen, headset
/// buttons, phone calls, and the service that keeps audio going without a
/// screen.
///
/// Android allows one of these per app, so it outlives a change of account and
/// is handed the player of each session.
class AndroidMedia extends BaseAudioHandler {
  AndroidMedia();

  static Future<AndroidMedia> start() async {
    final media = await AudioService.init(
      builder: AndroidMedia.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'dev.audiobooks.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationIcon: 'drawable/ic_playing',
        // Android may refuse to bring the service back from the background,
        // for example after a long phone call. So it stays during a pause, and
        // [_idleAfter] ends it.
        androidStopForegroundOnPause: false,
        artDownscaleWidth: 512,
        artDownscaleHeight: 512,
      ),
    );
    await media._listen();
    return media;
  }

  static const _idleAfter = Duration(minutes: 30);
  static final _back = MediaControl.custom(
    androidIcon: 'drawable/ic_skip_back',
    label: 'Back 15 seconds',
    name: 'back',
  );
  static final _ahead = MediaControl.custom(
    androidIcon: 'drawable/ic_skip_ahead',
    label: 'Ahead 30 seconds',
    name: 'ahead',
  );

  BookPlayer? _player;
  Future<File?> Function(ItemRow item)? _cover;
  Object? _shown, _shownBook;
  double _position = 0;
  DateTime _at = DateTime(0);
  String? _coverOf;
  Uri? _coverUri;
  Timer? _idle;

  /// Paused by something else, such as a call, that will end again.
  bool _interrupted = false;

  void attach(BookPlayer player, Future<File?> Function(ItemRow item) cover) {
    _player = player
      ..addListener(_update)
      ..position.addListener(_moved);
    _cover = cover;
    _update();
  }

  void detach(BookPlayer player) {
    if (_player != player) return;
    player
      ..removeListener(_update)
      ..position.removeListener(_moved);
    _player = null;
    _cover = null;
    _coverOf = null;
    _interrupted = false;
    _clear();
  }

  // ───────────────────────── From Android ─────────────────────────

  Future<void> _listen() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());
    session.interruptionEventStream.listen((e) {
      e.begin
          ? interrupted(passing: e.type != AudioInterruptionType.unknown)
          : interruptionEnded();
    });
    // Headphones were pulled out.
    session.becomingNoisyEventStream.listen((_) => unawaited(pause()));
  }

  /// Another app or a call needs the sound. Speech is paused, never made
  /// quieter, so nothing is missed.
  @visibleForTesting
  void interrupted({required bool passing}) {
    final player = _player;
    if (player == null || !player.playing) return;
    unawaited(player.pause());
    _interrupted = passing;
  }

  @visibleForTesting
  void interruptionEnded() {
    if (!_interrupted) return;
    _interrupted = false;
    unawaited(_player?.play());
  }

  @override
  Future<void> play() async => _player?.play();

  @override
  Future<void> pause() async {
    _interrupted = false;
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    await pause();
    _clear();
  }

  // As on Windows: losing the place in a chapter by accident is worse than
  // having to press twice, so these skip instead of changing the chapter.
  @override
  Future<void> skipToNext() async => _player?.skip(30);
  @override
  Future<void> skipToPrevious() async => _player?.skip(-15);
  @override
  Future<void> fastForward() async => _player?.skip(30);
  @override
  Future<void> rewind() async => _player?.skip(-15);

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async => switch (name) {
    'back' => rewind(),
    'ahead' => fastForward(),
    _ => null,
  };

  /// The bar on the lock screen is the current chapter.
  @override
  Future<void> seek(Duration position) async {
    final player = _player, book = player?.book;
    if (player == null || book == null) return;
    final chapter = book.chapters[player.chapter];
    await player.seek(
      chapter.startS + position.inMilliseconds / 1000,
      undoable: true,
    );
  }

  @override
  Future<void> setSpeed(double speed) async => _player?.setSpeed(speed);

  /// The app was swiped away. A paused book need not stay in the notification.
  @override
  Future<void> onTaskRemoved() async {
    if (!(_player?.playing ?? false)) await stop();
  }

  // ───────────────────────── To Android ─────────────────────────

  /// Android counts along by itself, so it only has to hear about jumps.
  void _moved() {
    final player = _player;
    if (player == null) return;
    final passed = player.playing && !player.waiting
        ? DateTime.now().difference(_at).inMilliseconds / 1000 * player.speed
        : 0.0;
    if ((player.position.value - _position - passed).abs() > 1.5) {
      _shown = null;
      _update();
    }
  }

  void _update() {
    final player = _player, book = player?.book;
    if (player == null) return;
    if (book == null) return _clear();
    if (player.playing) _interrupted = false;
    final chapter = book.chapters[player.chapter];
    final now = (
      book,
      player.chapter,
      player.playing,
      player.waiting,
      player.speed,
      _coverUri,
    );
    if (now == _shown) return;
    _shown = now;

    final about = (book, player.chapter, _coverUri);
    if (about != _shownBook) {
      _shownBook = about;
      mediaItem.add(
        MediaItem(
          id: book.item.id,
          title: book.item.title,
          artist: [
            if (book.chapters.length > 1) chapter.title,
            ?book.item.authorDisplay,
          ].join(' · '),
          duration: _duration(chapter.endS - chapter.startS),
          artUri: _coverUri,
        ),
      );
    }
    _position = player.position.value;
    _at = DateTime.now();
    playbackState.add(
      PlaybackState(
        controls: [
          _back,
          player.playing ? MediaControl.pause : MediaControl.play,
          _ahead,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {MediaAction.seek, MediaAction.setSpeed},
        processingState: player.waiting
            ? AudioProcessingState.buffering
            : AudioProcessingState.ready,
        playing: player.playing,
        updatePosition: _duration(_position - chapter.startS),
        speed: player.speed,
      ),
    );
    if (player.playing) {
      _idle?.cancel();
      _idle = null;
    } else {
      if (_idle == null) tellAndroid('playbackPaused');
      _idle ??= Timer(_idleAfter, _clear);
    }
    if (_coverOf != book.item.id) unawaited(_loadCover(book.item));
  }

  static Duration _duration(double seconds) =>
      Duration(milliseconds: (seconds * 1000).round());

  /// Takes the notification away. Playing brings it back.
  void _clear() {
    _idle?.cancel();
    _idle = null;
    _shownBook = null;
    // Keep [_shown] as it is now, or any small change would bring it back.
    tellAndroid('playbackEnded');
    playbackState.add(PlaybackState());
    if (_player?.book == null) mediaItem.add(null);
  }

  Future<void> _loadCover(ItemRow item) async {
    _coverOf = item.id;
    _coverUri = null;
    final file = item.hasCover ? await _cover?.call(item) : null;
    if (_coverOf != item.id) return;
    _coverUri = file?.absolute.uri;
    _update();
  }
}
