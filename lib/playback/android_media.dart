import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:rxdart/rxdart.dart' show BehaviorSubject, ValueStream;

import '../core/android.dart';
import '../core/db/database.dart';
import 'book_player.dart';
import 'car_library.dart';

/// Connects the player to Android: the notification, the lock screen, headset
/// buttons, phone calls, Android Auto, and the service that keeps audio going
/// without a screen.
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
        androidBrowsableRootExtras: CarLibrary.rootExtras,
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

  /// What the speed button goes through. Each has an icon of its own.
  static const _speeds = [1.0, 1.25, 1.5, 1.75, 2.0];

  BookPlayer? _player;
  CarLibrary? _car;
  bool Function()? _signInExpired;

  /// The car's lists, which are told about changes for as long as the app
  /// runs, whoever is signed in.
  final _lists = <String, BehaviorSubject<Map<String, dynamic>>>{};
  final _listChanges = <StreamSubscription<void>>[];

  /// Completes when it is known whether someone is signed in.
  final _begun = Completer<void>();

  /// Shown in the car for a moment.
  String? _message;
  Timer? _messageEnds;
  Future<File?> Function(ItemRow item)? _cover;
  Object? _shown, _shownBook;
  double _position = 0;
  DateTime _at = DateTime(0);
  String? _coverOf;
  Uri? _coverUri;
  Timer? _idle;

  /// Paused by something else, such as a call, that will end again.
  bool _interrupted = false;

  void started() {
    if (!_begun.isCompleted) _begun.complete();
  }

  void attach(
    BookPlayer player,
    Future<File?> Function(ItemRow item) cover, {
    CarLibrary? car,
    bool Function()? signInExpired,
  }) {
    _player = player
      ..addListener(_update)
      ..position.addListener(_moved);
    _cover = cover;
    _car = car;
    _signInExpired = signInExpired;
    _message = null;
    _lists.keys.forEach(_follow);
    started();
    _update();
    _listsChanged();
  }

  void detach(BookPlayer player) {
    if (_player != player) return;
    player
      ..removeListener(_update)
      ..position.removeListener(_moved);
    _player = null;
    _car = null;
    _messageEnds?.cancel();
    _message = null;
    for (final s in _listChanges) {
      unawaited(s.cancel());
    }
    _listChanges.clear();
    _cover = null;
    _coverOf = null;
    _interrupted = false;
    _clear();
    _listsChanged();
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

  /// Without a book to go on with, it is the one listened to last anywhere.
  @override
  Future<void> play() async {
    final player = await _ready();
    if (player == null) return;
    _message = null;
    await player.restored;
    if (player.book != null) return player.play();
    final books = await _car?.books(CarLibrary.listening) ?? const [];
    if (books.isNotEmpty) await player.open(books.first.id);
  }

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

  @override
  Future<void> skipToNext() async {
    final p = _player;
    if (p == null) return;
    if (p.mediaButtonMode == MediaButtonMode.chapters) {
      await p.nextChapter();
    } else {
      await p.skip(p.skipForwardSeconds.toDouble());
    }
  }

  @override
  Future<void> skipToPrevious() async {
    final p = _player;
    if (p == null) return;
    if (p.mediaButtonMode == MediaButtonMode.chapters) {
      await p.previousChapter();
    } else {
      await p.skip(-p.skipBackSeconds.toDouble());
    }
  }

  @override
  Future<void> fastForward() async =>
      _player?.skip((_player?.skipForwardSeconds ?? 30).toDouble());
  @override
  Future<void> rewind() async =>
      _player?.skip(-(_player?.skipBackSeconds ?? 15).toDouble());

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async => switch (name) {
    'back' => rewind(),
    'ahead' => fastForward(),
    'speed' => _nextSpeed(),
    'sleep_15' => _player?.extendSleep(const Duration(minutes: 15)),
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

  Future<void> _nextSpeed() async {
    final player = _player;
    if (player == null) return;
    await player.setSpeed(
      _speeds.firstWhere(
        (s) => s > player.speed + 0.01,
        orElse: () => _speeds.first,
      ),
    );
  }

  // ───────────────────────── Android Auto ─────────────────────────

  /// The car may ask before the app has started completely.
  Future<BookPlayer?> _ready() async {
    if (_player == null) await _begun.future;
    return _player;
  }

  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) async {
    final player = await _ready(), car = _car;
    if (player == null || car == null) {
      if (parentMediaId == AudioService.browsableRootId) {
        _say('Open Audiobooks on your phone and sign in.', signIn: true);
      }
      return const [];
    }
    switch (parentMediaId) {
      case AudioService.browsableRootId:
        // Show the active listening list directly without a redundant tab bar.
        await player.restored;
        return car.books(CarLibrary.listening);
      case AudioService.recentRootId:
        // Android offers this one after a restart.
        await player.restored;
        return [?mediaItem.value];
      default:
        return car.books(parentMediaId);
    }
  }

  @override
  ValueStream<Map<String, dynamic>> subscribeToChildren(String parentMediaId) =>
      _lists.putIfAbsent(parentMediaId, () {
        _follow(parentMediaId);
        return BehaviorSubject();
      });

  void _follow(String list) {
    final target = list == AudioService.browsableRootId
        ? CarLibrary.listening
        : list;
    final changes = _car?.changes(target);
    if (changes == null) return;
    _listChanges.add(changes.listen((_) => _lists[list]?.add(const {})));
  }

  void _listsChanged() {
    for (final list in _lists.values) {
      list.add(const {});
    }
  }

  @override
  Future<void> playFromMediaId(
    String mediaId, [
    Map<String, dynamic>? extras,
  ]) async => (await _ready())?.open(mediaId);

  @override
  Future<List<MediaItem>> search(
    String query, [
    Map<String, dynamic>? extras,
  ]) async {
    await _ready();
    return await _car?.search(query) ?? const [];
  }

  /// "Play Dune on Audiobooks". Without a name it means: go on.
  @override
  Future<void> playFromSearch(
    String query, [
    Map<String, dynamic>? extras,
  ]) async {
    final player = await _ready();
    if (player == null) return;
    _message = null;
    if (query.trim().isEmpty) return play();
    final id = await _car?.bestMatch(
      query,
      offline: !(player.isOnline?.call() ?? true),
    );
    if (id == null) return _say('No book found for "$query".');
    await player.open(id);
  }

  /// Shows [text] in the car.
  void _say(String text, {bool signIn = false}) {
    if (_player?.book != null) {
      _message = text;
      _messageEnds?.cancel();
      _messageEnds = Timer(const Duration(seconds: 8), () {
        _message = null;
        _update();
      });
      _shown = null;
      _update();
      return;
    }
    playbackState.add(
      PlaybackState(
        processingState: AudioProcessingState.error,
        // Android's own numbers: "sign-in expired" and "app error".
        errorCode: signIn ? 3 : 1,
        errorMessage: text,
      ),
    );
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
    // Short and clear, because it may be read while driving.
    final online = player.isOnline?.call() ?? true;
    final failed = player.retrying || player.error != null;
    final problem = failed && (_signInExpired?.call() ?? false)
        ? 'Open Audiobooks on your phone and sign in again.'
        : failed && !online
        ? 'Connect to the internet or play a download.'
        : player.error ?? _message;
    final chapter = book.chapters[player.chapter];
    final sleepActive = player.sleep?.until != null;
    final now = (
      book,
      player.chapter,
      player.playing,
      player.waiting,
      player.speed,
      sleepActive,
      problem,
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
          playable: true,
          extras: {
            'android.media.extra.PLAYBACK_STATUS': 1,
            if (book.duration > 0)
              'androidx.media.MediaItem.Extras.COMPLETION_PERCENTAGE':
                  (player.position.value / book.duration).clamp(0, 1).toDouble(),
          },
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
          if (sleepActive) _sleepExtendButton else _speedButton(player.speed),
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {
          MediaAction.seek,
          MediaAction.setSpeed,
          MediaAction.play,
          MediaAction.pause,
          MediaAction.playPause,
          MediaAction.playFromMediaId,
          MediaAction.playFromSearch,
        },
        processingState: player.waiting
            ? AudioProcessingState.buffering
            : AudioProcessingState.ready,
        playing: player.playing,
        updatePosition: _duration(_position - chapter.startS),
        speed: player.speed,
        errorCode: problem == null ? null : 1,
        errorMessage: problem,
      ),
    );
    const widgetChannel = MethodChannel('audiobooks/widget');
    unawaited(
      widgetChannel
          .invokeMethod<void>('update', {
            'title': book.item.title,
            'subtitle': chapter.title,
            'playing': player.playing,
            'progress': book.duration > 0
                ? ((_position / book.duration) * 1000).round().clamp(0, 1000)
                : 0,
          })
          .catchError((_) {}),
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

  static final _sleepExtendButton = MediaControl.custom(
    androidIcon: 'drawable/ic_skip_ahead',
    label: '+15m sleep',
    name: 'sleep_15',
  );

  static MediaControl _speedButton(double speed) => MediaControl.custom(
    androidIcon: _speeds.contains(speed)
        ? 'drawable/ic_speed_${(speed * 100).round()}'
        : 'drawable/ic_speed',
    label: 'Speed $speed',
    name: 'speed',
  );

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
    _coverUri = file == null ? null : CarLibrary.coverUri(file);
    _update();
  }
}
