import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show SystemSound, SystemSoundType;

import '../core/api/abs_client.dart';
import '../core/api/api_exception.dart';
import '../core/db/database.dart';
import '../core/format.dart';
import '../downloads/download_manager.dart';
import '../sync/progress_store.dart';
import '../sync/progress_sync.dart';
import 'audio_engine.dart';

enum MediaButtonMode {
  skip('Skip seconds'),
  chapters('Change chapters');

  const MediaButtonMode(this.label);
  final String label;
}

@immutable
class RemoteActivity {
  const RemoteActivity({
    required this.itemId,
    required this.positionS,
    required this.updatedAt,
  });

  final String itemId;
  final double positionS;
  final DateTime updatedAt;
}

@immutable
class ListeningEvent {
  const ListeningEvent({
    required this.atMs,
    required this.positionS,
    required this.label,
  });

  final int atMs;
  final double positionS;
  final String label;

  Map<String, dynamic> toJson() => {
    'at': atMs,
    'pos': positionS,
    'label': label,
  };

  static ListeningEvent? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = (raw['at'] as num?)?.toInt();
    final pos = (raw['pos'] as num?)?.toDouble();
    final label = raw['label'] as String?;
    if (at == null || pos == null || label == null) return null;
    return ListeningEvent(atMs: at, positionS: pos, label: label);
  }
}

@immutable
class LoadedBook {
  const LoadedBook(this.item, this.chapters);
  final ItemRow item;

  /// Never empty: a book without chapters is one long chapter.
  final List<ChapterRow> chapters;

  double get duration => item.durationS;

  int chapterAt(double position) {
    var low = 0, high = chapters.length - 1;
    while (low < high) {
      final middle = (low + high + 1) ~/ 2;
      chapters[middle].startS <= position + 0.05
          ? low = middle
          : high = middle - 1;
    }
    return low;
  }
}

@immutable
class SleepTimer {
  const SleepTimer.after(DateTime this.until) : endOfChapter = null;
  const SleepTimer.chapter(int this.endOfChapter) : until = null;

  final DateTime? until;

  /// The chapter whose end stops playback.
  final int? endOfChapter;
}

/// Plays one book at a time and keeps track of the listening.
///
/// Knows nothing about screens, so a car or a headset can drive it too.
class BookPlayer extends ChangeNotifier {
  BookPlayer({
    required this.db,
    required this._client,
    required this.sync,
    required this.ensureDetails,
    required this.createEngine,
    this.localBook,
    this.isOnline,
  }) {
    unawaited(_loadGlobalPrefs());
  }

  static const minSpeed = 0.5, maxSpeed = 3.0;
  static const defaultSpeedPresets = [
    0.75,
    1.0,
    1.1,
    1.25,
    1.5,
    1.75,
    2.0,
    2.5,
    3.0,
  ];
  static const smartRewindKey = 'smart_rewind';
  static const voiceBoostKey = 'voice_boost';
  static const skipSilenceKey = 'skip_silence';
  static const eqKey = 'eq_preset';
  static const monoAudioKey = 'mono_audio';
  static const shakeToExtendKey = 'shake_to_extend';
  static const autoSleepMinutesKey = 'auto_sleep_minutes';
  static const skipBackKey = 'skip_back_seconds';
  static const skipForwardKey = 'skip_forward_seconds';
  static const mediaButtonModeKey = 'media_button_mode';
  static const speedPresetsKey = 'speed_presets';
  static const sleepChimeKey = 'sleep_chime';
  static const playNextQueueKey = 'play_next_queue';
  static const _saveEvery = 5, _sendEvery = 15;
  static const _fade = Duration(seconds: 30);
  static const _maxLogEntries = 50;

  /// After a pause this long, listening counts as a new session.
  static const _longPause = Duration(minutes: 30);
  static const _retries = [
    Duration(seconds: 1),
    Duration(seconds: 4),
    Duration(seconds: 10),
  ];

  final AppDatabase db;
  final AbsClient _client;
  final ProgressSync sync;
  final Future<void> Function(String itemId) ensureDetails;
  final AudioEngine Function() createEngine;

  /// Finds the files of a downloaded book.
  final Future<LocalBook?> Function(String itemId)? localBook;
  final bool Function()? isOnline;
  ProgressStore get _store => sync.store;

  LoadedBook? get book => _book;
  LoadedBook? _book;

  /// Seconds from the start of the book. Changes several times a second, so
  /// it has listeners of its own.
  final position = ValueNotifier<double>(0);

  /// Set when another device actively updates progress for the currently
  /// playing book so the UI can warn the listener.
  final otherDeviceActive = ValueNotifier<String?>(null);

  /// Set when a live progress update arrives from another device while this
  /// device is not actively playing that book (e.g. listening on phone while
  /// browsing on desktop). Auto-expires after 90 seconds of silence.
  final remoteActivity = ValueNotifier<RemoteActivity?>(null);
  Timer? _remoteTimer;

  /// Set when a book finishes naturally so the UI can offer the next book in
  /// its series (or queued next book).
  final justFinishedId = ValueNotifier<String?>(null);

  /// What the listener asked for, even while the audio is still loading.
  bool get playing => _playing;
  bool _playing = false;

  /// Waiting for audio.
  bool get waiting => _playing && (_opening || _buffering);
  bool _opening = false, _buffering = false;

  /// The audio did not load, but it is being tried again.
  bool get retrying => waiting && _attempt > 0;

  String? get error => _error;
  String? _error;

  double get speed => _speed;
  double _speed = 1;

  double get defaultSpeed => _defaultSpeed;
  double _defaultSpeed = 1;

  bool get hasCustomSpeed => _hasCustomSpeed;
  bool _hasCustomSpeed = false;

  List<double> get speedPresets => List.unmodifiable(_speedPresets);
  List<double> _speedPresets = List.of(defaultSpeedPresets);

  int get skipBackSeconds => _skipBackSeconds;
  int _skipBackSeconds = 15;

  int get skipForwardSeconds => _skipForwardSeconds;
  int _skipForwardSeconds = 30;

  MediaButtonMode get mediaButtonMode => _mediaButtonMode;
  MediaButtonMode _mediaButtonMode = MediaButtonMode.skip;

  bool get sleepChime => _sleepChime;
  bool _sleepChime = false;

  List<ListeningEvent> get listeningLog => List.unmodifiable(_listeningLog);
  List<ListeningEvent> _listeningLog = [];

  List<String> get playNextQueue => List.unmodifiable(_playNextQueue);
  List<String> _playNextQueue = [];

  bool get voiceBoost => _voiceBoost;
  bool _voiceBoost = false;

  bool get skipSilence => _skipSilence;
  bool _skipSilence = false;

  bool get monoAudio => _monoAudio;
  bool _monoAudio = false;

  EqPreset get eqPreset => _eqPreset;
  EqPreset _eqPreset = EqPreset.flat;

  bool get shakeToExtend => _shakeToExtend;
  bool _shakeToExtend = true;

  /// Minutes of zero user interaction before pausing playback (0 = off).
  int get autoSleepMinutes => _autoSleepMinutes;
  int _autoSleepMinutes = 0;
  DateTime _lastInteraction = DateTime.now();

  bool get smartRewind => _smartRewind;
  bool _smartRewind = false;

  bool get usingHls => _usingHls;
  bool _usingHls = false;
  bool _triedTranscode = false;

  SleepTimer? get sleep => _sleep;
  SleepTimer? _sleep;

  /// Where a jump came from, for a few seconds after it.
  double? get undoPosition => _undo;
  double? _undo;
  Timer? _undoTimer;

  /// A position from here or another device that lost against a newer one.
  OtherPosition? get otherPosition => _other;
  OtherPosition? _other;
  double _listenedSinceOffer = 0;

  AudioEngine? _engine;
  StreamSubscription<EngineEvent>? _engineEvents;
  StreamSubscription<ProgressRow?>? _progressRows;
  StreamSubscription<OtherPosition?>? _conflicts;
  List<StreamTrack>? _tracks;

  /// True while [_tracks] are files on this device.
  bool _local = false;
  Listening? _listening;
  DateTime? _pausedAt;
  Timer? _ticker;
  final _sinceTick = Stopwatch();
  int _ticks = 0, _day = 0, _attempt = 0;

  /// Where the stream last broke off.
  double? _brokeAt;

  /// Goes up whenever another book, stream or press of Play takes over.
  int _turn = 0;
  int _savedAt = 0, _saving = 0;
  bool _seeking = false, _shutDown = false, _faded = false;

  int get chapter => _book?.chapterAt(position.value) ?? 0;

  // ───────────────────────── Loading ─────────────────────────

  /// Done once the last played book is back.
  Future<void> get restored => _restoring ?? Future.value();
  Future<void>? _restoring;

  /// Shows the last played book again after a restart, without playing it.
  Future<void> restore() => _restoring = _restore();

  Future<void> _restore() async {
    try {
      final id = await _store.setting('last_book');
      if (id != null && _book == null && !_shutDown) await _show(id);
    } catch (e) {
      if (!_shutDown) rethrow;
    }
  }

  /// Plays a book from [at], or from where the listener was.
  Future<void> open(String itemId, {double? at}) async {
    if (_book?.item.id == itemId) {
      if (at != null) await seek(at, undoable: true);
      return play();
    }
    await pause();
    if (!await _show(itemId)) return;
    if (at != null) _setPosition(at);
    await play(resume: at == null);
  }

  Future<void> _loadGlobalPrefs() async {
    try {
      final globalSpeed = await _store.setting('speed');
      final skipBack = await _store.setting(skipBackKey);
      final skipFwd = await _store.setting(skipForwardKey);
      final mediaMode = await _store.setting(mediaButtonModeKey);
      final presetsRaw = await _store.setting(speedPresetsKey);
      final chime = await _store.setting(sleepChimeKey);
      final queueRaw = await _store.setting(playNextQueueKey);
      final smartRewindPref = await _store.setting(smartRewindKey);
      if (_shutDown) return;
      var changed = false;
      final nextSmartRewind = smartRewindPref == '1';
      if (nextSmartRewind != _smartRewind) {
        _smartRewind = nextSmartRewind;
        changed = true;
      }
      final nextDefaultSpeed = (double.tryParse(globalSpeed ?? '') ?? 1).clamp(
        minSpeed,
        maxSpeed,
      );
      if (nextDefaultSpeed != _defaultSpeed) {
        _defaultSpeed = nextDefaultSpeed;
        changed = true;
      }
      final nextBack = (int.tryParse(skipBack ?? '') ?? 15).clamp(5, 120);
      if (nextBack != _skipBackSeconds) {
        _skipBackSeconds = nextBack;
        changed = true;
      }
      final nextFwd = (int.tryParse(skipFwd ?? '') ?? 30).clamp(5, 120);
      if (nextFwd != _skipForwardSeconds) {
        _skipForwardSeconds = nextFwd;
        changed = true;
      }
      final nextMode = MediaButtonMode.values.firstWhere(
        (m) => m.name == mediaMode,
        orElse: () => MediaButtonMode.skip,
      );
      if (nextMode != _mediaButtonMode) {
        _mediaButtonMode = nextMode;
        changed = true;
      }
      if (presetsRaw != null && presetsRaw.isNotEmpty) {
        final parsed = jsonDecode(presetsRaw);
        if (parsed is List) {
          final list = parsed
              .whereType<num>()
              .map((n) => n.toDouble().clamp(minSpeed, maxSpeed))
              .toSet()
              .toList()
            ..sort();
          if (list.isNotEmpty && !listEquals(list, _speedPresets)) {
            _speedPresets = list;
            changed = true;
          }
        }
      }
      final nextChime = chime == '1';
      if (nextChime != _sleepChime) {
        _sleepChime = nextChime;
        changed = true;
      }
      if (queueRaw != null && queueRaw.isNotEmpty) {
        final parsed = jsonDecode(queueRaw);
        if (parsed is List) {
          final nextQueue = parsed.whereType<String>().toList();
          if (!listEquals(nextQueue, _playNextQueue)) {
            _playNextQueue = nextQueue;
            changed = true;
          }
        }
      }
      if (changed) notifyListeners();
    } catch (_) {
      // Tests or closing DB may abort early.
    }
  }

  Future<bool> _show(String itemId) async {
    final turn = ++_turn;
    await _closeStream();
    final local = await localBook?.call(itemId);
    final cached = await (db.select(
      db.item,
    )..where((i) => i.id.equals(itemId))).getSingleOrNull();
    // A download outlives the book on the server. Its length and chapters
    // belong to the files, whatever the server has by now.
    final item = local == null
        ? cached
        : cached?.copyWith(durationS: local.book.item.durationS) ??
              local.book.item;
    if (item == null || turn != _turn || _shutDown) return false;
    try {
      if (local == null) await ensureDetails(itemId);
    } on ApiException catch (_) {
      // Without chapters the book is still playable, if the server answers.
    }
    final chapters =
        local?.book.chapters ??
        await (db.select(db.chapter)
              ..where((c) => c.itemId.equals(itemId))
              ..orderBy([(c) => OrderingTerm(expression: c.chapterIndex)]))
            .get();
    final bookSpeed = await _store.setting('speed:$itemId');
    final globalSpeed = await _store.setting('speed');
    final smartRewindPref = await _store.setting(smartRewindKey);
    final voiceBoostPref =
        await _store.setting('$voiceBoostKey:$itemId') ??
        await _store.setting(voiceBoostKey);
    final skipSilencePref =
        await _store.setting('$skipSilenceKey:$itemId') ??
        await _store.setting(skipSilenceKey);
    final eqPref =
        await _store.setting('$eqKey:$itemId') ?? await _store.setting(eqKey);
    final monoPref =
        await _store.setting('$monoAudioKey:$itemId') ??
        await _store.setting(monoAudioKey);
    final shakePref = await _store.setting(shakeToExtendKey);
    final autoSleepPref = await _store.setting(autoSleepMinutesKey);
    final logRaw = await _store.setting('log:$itemId');
    final saved = await _store.progress(itemId);
    if (turn != _turn || _shutDown) return false;

    await _progressRows?.cancel();
    await _conflicts?.cancel();
    if (turn != _turn || _shutDown) return false;
    _book = LoadedBook(item, [
      ...chapters,
      if (chapters.isEmpty)
        ChapterRow(
          itemId: itemId,
          chapterIndex: 0,
          title: item.title,
          startS: 0,
          endS: item.durationS,
        ),
    ]);
    _defaultSpeed = (double.tryParse(globalSpeed ?? '') ?? 1).clamp(
      minSpeed,
      maxSpeed,
    );
    _hasCustomSpeed = bookSpeed != null && bookSpeed.isNotEmpty;
    _speed = _hasCustomSpeed
        ? (double.tryParse(bookSpeed!) ?? _defaultSpeed).clamp(
            minSpeed,
            maxSpeed,
          )
        : _defaultSpeed;
    _smartRewind = smartRewindPref == '1';
    _voiceBoost = voiceBoostPref == '1';
    _skipSilence = skipSilencePref == '1';
    _monoAudio = monoPref == '1';
    _eqPreset = EqPreset.values.firstWhere(
      (e) => e.name == eqPref,
      orElse: () => EqPreset.flat,
    );
    _shakeToExtend = shakePref != '0';
    _autoSleepMinutes = int.tryParse(autoSleepPref ?? '') ?? 0;
    _lastInteraction = DateTime.now();
    _listeningLog = [];
    if (logRaw != null && logRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(logRaw);
        if (decoded is List) {
          _listeningLog = decoded
              .map(ListeningEvent.fromJson)
              .whereType<ListeningEvent>()
              .toList();
        }
      } catch (_) {}
    }
    _usingHls = false;
    _triedTranscode = false;
    otherDeviceActive.value = null;
    _listening = null;
    _pausedAt = null;
    _error = null;
    _undo = null;
    _sleep = null;
    _other = null;
    _savedAt = saved?.updatedAt ?? 0;
    position.value = saved?.positionS ?? 0;
    _progressRows = _store.watchProgress(itemId).listen(_progressChanged);
    _conflicts = _store.watchConflict(itemId, sync.now).listen((c) {
      _other = c;
      _listenedSinceOffer = 0;
      notifyListeners();
    });
    notifyListeners();
    return true;
  }

  /// Follows another device while nothing is playing here.
  void _progressChanged(ProgressRow? row) {
    if (row == null ||
        row.dirty ||
        _playing ||
        _saving > 0 ||
        row.updatedAt <= _savedAt ||
        _book == null) {
      return;
    }
    _savedAt = row.updatedAt;
    if ((row.positionS - position.value).abs() < 1) return;
    _setPosition(row.positionS);
    unawaited(_moveEngine());
  }

  /// Takes the book away from the player.
  Future<void> dismiss() async {
    await pause();
    _turn++;
    await _closeStream();
    await _progressRows?.cancel();
    await _conflicts?.cancel();
    _book = null;
    _sleep = null;
    await _store.saveSetting('last_book', '');
    if (!_shutDown) notifyListeners();
  }

  // ───────────────────────── Playing ─────────────────────────

  Future<void> toggle() => _playing ? pause() : play();

  Future<void> play({bool resume = true}) async {
    final book = _book;
    if (book == null || _playing || _shutDown) return;
    final turn = ++_turn;
    // Whatever was still loading has just been replaced by this.
    if (_opening) _tracks = null;
    _opening = false;
    _playing = true;
    _error = null;
    _attempt = 0;
    _brokeAt = null;
    _remoteTimer?.cancel();
    remoteActivity.value = null;
    recordInteraction();
    _recordLog(position.value < 5 ? 'Started' : 'Resumed');
    // Ran out during a pause.
    if (_sleep?.until?.isBefore(DateTime.now()) ?? false) _sleep = null;
    notifyListeners();
    unawaited(_store.saveSetting('last_book', book.item.id));

    final away = _pausedAt == null
        ? _longPause
        : DateTime.now().difference(_pausedAt!);
    if (away >= _longPause) _listening = null;
    if (resume && away >= const Duration(minutes: 1)) {
      // Another device may have gone further in the meantime.
      _opening = true;
      notifyListeners();
      await sync
          .refresh(book.item.id)
          .timeout(
            Duration(seconds: isOnline?.call() ?? true ? 3 : 1),
            onTimeout: () {},
          );
      if (turn != _turn || _shutDown) return;
      _opening = false;
    }
    final from = position.value;
    final saved = await _store.progress(book.item.id);
    if (turn != _turn || _shutDown) return;
    if (saved != null && saved.updatedAt > _savedAt) {
      _savedAt = saved.updatedAt;
      if (resume) _setPosition(saved.positionS);
    }
    // A finished book starts again, as it does on the server.
    if (book.duration - position.value < finishedWithin ||
        (resume && (saved?.isFinished ?? false))) {
      _setPosition(0);
    } else if (resume && _smartRewind && _pausedAt != null && position.value > 5) {
      final rewindSeconds = away >= const Duration(hours: 2)
          ? 30.0
          : away >= const Duration(minutes: 30)
          ? 15.0
          : away >= const Duration(minutes: 5)
          ? 10.0
          : away >= const Duration(seconds: 30)
          ? 5.0
          : 0.0;
      if (rewindSeconds > 0) {
        final beforeRewind = position.value;
        _setPosition(math.max(0.0, beforeRewind - rewindSeconds));
        _offerUndo(beforeRewind);
        _recordLog('Auto-rewound ${rewindSeconds.round()}s');
      }
    }
    if (!_playing) return notifyListeners();
    _startTicking();
    if (_tracks == null) {
      await _openStream();
    } else {
      if (position.value != from) await _moveEngine();
      if (_playing && turn == _turn) await _engine?.play();
    }
  }

  Future<void> pause() async {
    if (!_playing) return;
    _playing = false;
    _pausedAt = DateTime.now();
    _recordLog('Paused');
    _count();
    _stopTicking();
    notifyListeners();
    // Nothing heard means nothing to report: the audio may not have loaded.
    // Saving starts before anything is waited for, so that it cannot end up
    // being about the next book.
    final saved = _listening == null ? null : _save();
    await _engine?.pause();
    await _restoreVolume();
    if (saved == null) return;
    await saved;
    unawaited(sync.push());
  }

  Future<void> _openStream({bool transcode = false}) async {
    final book = _book!, turn = ++_turn;
    _opening = true;
    notifyListeners();
    try {
      final local = await localBook?.call(book.item.id);
      final tracks =
          local?.tracks ??
          await _client.stream(
            book.item.id,
            await sync.deviceInfo(),
            player: 'audiobooks',
            allowTranscode: transcode,
          );
      if (turn != _turn || _shutDown) return;
      if (tracks.isEmpty) {
        throw const PlaybackException('This book has no audio.');
      }
      final engine = _engine ??= createEngine();
      _engineEvents ??= engine.events.listen(_engineEvent);
      _tracks = tracks;
      _local = local != null;
      _usingHls = local == null && (transcode || tracks.any((t) => t.hls));
      final (index, offset) = _locate(position.value);
      final from = position.value;
      await engine.open(tracks, index: index, offset: offset, speed: _speed);
      await engine.setVoiceBoost(_voiceBoost);
      await engine.setSkipSilence(_skipSilence);
      await engine.setEqPreset(_eqPreset);
      await engine.setMonoAudio(_monoAudio);
      if (turn != _turn || _shutDown) return;
      _opening = false;
      _sinceTick.reset();
      if (position.value != from) await _moveEngine();
      if (_playing && turn == _turn) await engine.play();
      notifyListeners();
    } on ApiException catch (e) {
      _openFailed(
        turn,
        e.message,
        // Trying again cannot help with these.
        permanent:
            e.error == ApiError.notFound ||
            e.error == ApiError.forbidden ||
            e.error == ApiError.unauthorized ||
            e.error == ApiError.rateLimited,
      );
    } on PlaybackException catch (e) {
      if (!transcode && !_local && !_triedTranscode && _playing && !_shutDown) {
        _triedTranscode = true;
        unawaited(_openStream(transcode: true));
        return;
      }
      _openFailed(turn, e.message);
    }
  }

  void _openFailed(int turn, String message, {bool permanent = false}) {
    if (turn != _turn || _shutDown) return;
    _tracks = null;
    if (!permanent && _playing && _attempt < _retries.length) {
      final wait = _retries[_attempt++];
      notifyListeners();
      Timer(wait, () {
        if (turn == _turn && _playing && !_shutDown) unawaited(_openStream());
      });
      return;
    }
    _opening = false;
    _error = message;
    unawaited(pause());
    notifyListeners();
  }

  Future<void> _closeStream() async {
    _tracks = null;
    _opening = false;
    _buffering = false;
    await _engine?.pause();
  }

  void _engineEvent(EngineEvent event) {
    final tracks = _tracks, book = _book;
    if (tracks == null || book == null || _opening || _shutDown) return;
    switch (event) {
      case EnginePosition(:final index, :final seconds, :final buffering):
        if (buffering != _buffering) {
          _buffering = buffering;
          notifyListeners();
        }
        if (_seeking || !_playing) return;
        if (!buffering) _attempt = 0;
        final before = chapter;
        position.value = math.min(tracks[index].start + seconds, book.duration);
        if (chapter != before) {
          _checkSleep(before);
          notifyListeners();
        }
      case EngineCompleted():
        if (!_playing) return;
        position.value = book.duration;
        _recordLog('Finished');
        justFinishedId.value = book.item.id;
        unawaited(pause());
      case EngineFailed():
        // The server may have restarted, which ends the old address.
        _tracks = null;
        if (!_playing) return;
        final at = position.value;
        if (_brokeAt != null && (at - _brokeAt!).abs() < 5) {
          // Twice at the same spot: the file is shorter than the server
          // says. Go on with the next one.
          final next = tracks.where((t) => t.start > at).firstOrNull;
          position.value = next?.start ?? book.duration;
          _brokeAt = null;
          if (next == null) {
            unawaited(pause());
            return;
          }
        } else {
          _brokeAt = at;
        }
        unawaited(_openStream());
    }
  }

  /// Lets go of a book's files on this device, because they are going to be
  /// deleted. If it is playing, it goes on as a stream.
  Future<void> releaseFiles(String itemId) async {
    if (_book?.item.id != itemId || !_local || _tracks == null) return;
    _turn++;
    _local = false;
    await _closeStream();
    await _engine?.stop();
    if (_playing && !_shutDown) await _openStream();
  }

  (int, double) _locate(double position) {
    final tracks = _tracks!;
    var i = tracks.length - 1;
    while (i > 0 && tracks[i].start > position) {
      i--;
    }
    final offset = position - tracks[i].start;
    // The very end cannot be played from.
    final last = math.max(0.0, tracks[i].duration - 0.5);
    return (i, offset.clamp(0.0, last));
  }

  // ───────────────────────── Moving ─────────────────────────

  void _setPosition(double seconds) =>
      position.value = seconds.clamp(0.0, _book?.duration ?? 0.0);

  void _offerUndo(double before) {
    _undo = before;
    _undoTimer?.cancel();
    _undoTimer = Timer(const Duration(seconds: 7), () {
      _undo = null;
      if (!_shutDown) notifyListeners();
    });
  }

  /// Goes to [seconds]. With [undoable], the old spot is offered for a while.
  Future<void> seek(double seconds, {bool undoable = false}) async {
    if (_book == null) return;
    recordInteraction();
    final before = position.value;
    if (undoable) _offerUndo(before);
    _setPosition(seconds);
    if ((position.value - before).abs() >= 30 || undoable) {
      _recordLog(undoable ? 'Jumped' : 'Skipped', before);
    }
    notifyListeners();
    await _moveEngine();
    await _save(listened: _playing);
    if (!_playing) unawaited(sync.push());
  }

  Future<void> undo() async {
    final back = _undo;
    if (back == null) return;
    _undo = null;
    _undoTimer?.cancel();
    await seek(back);
  }

  /// Brings the engine to [position]. Quick taps add up: only the last one is
  /// carried out.
  Future<void> _moveEngine() async {
    final tracks = _tracks;
    if (_seeking || _opening || tracks == null) return;
    _seeking = true;
    try {
      double at;
      do {
        at = position.value;
        final (index, offset) = _locate(at);
        await _engine!.seek(index, offset);
      } while (at != position.value && identical(tracks, _tracks));
    } on PlaybackException catch (_) {
      if (identical(tracks, _tracks)) {
        _tracks = null;
        if (_playing) unawaited(_openStream());
      }
    } finally {
      _seeking = false;
    }
  }

  Future<void> skip(double seconds) => seek(position.value + seconds);

  Future<void> goToChapter(int index) async {
    final chapters = _book?.chapters;
    if (chapters == null) return;
    await seek(
      chapters[index.clamp(0, chapters.length - 1)].startS,
      undoable: true,
    );
  }

  Future<void> nextChapter() async {
    if (chapter + 1 < (_book?.chapters.length ?? 0)) {
      await goToChapter(chapter + 1);
    }
  }

  /// To the start of this chapter, or of the one before when already there.
  Future<void> previousChapter() async {
    final book = _book;
    if (book == null) return;
    final into = position.value - book.chapters[chapter].startS;
    await goToChapter(into > 3 ? chapter : chapter - 1);
  }

  /// Sets playback speed for the current book only unless [saveAsDefault] is
  /// true. Changing one book's speed no longer overwrites the global default.
  Future<void> setSpeed(double value, {bool saveAsDefault = false}) async {
    final book = _book;
    if (book == null) return;
    // In steps of 0.05, without rounding errors adding up.
    recordInteraction();
    _speed = ((value * 20).round() / 20).clamp(minSpeed, maxSpeed);
    if (saveAsDefault) {
      _defaultSpeed = _speed;
      _hasCustomSpeed = false;
      await _store.saveSetting('speed', '$_defaultSpeed');
      await _store.saveSetting('speed:${book.item.id}', '');
    } else {
      _hasCustomSpeed = (_speed - _defaultSpeed).abs() > 0.001;
      await _store.saveSetting('speed:${book.item.id}', '$_speed');
    }
    notifyListeners();
    await _engine?.setSpeed(_speed);
  }

  /// Updates the global default speed used for books without a custom speed.
  Future<void> setDefaultSpeed(double value) async {
    recordInteraction();
    _defaultSpeed = ((value * 20).round() / 20).clamp(minSpeed, maxSpeed);
    await _store.saveSetting('speed', '$_defaultSpeed');
    if (!_hasCustomSpeed) {
      _speed = _defaultSpeed;
      await _engine?.setSpeed(_speed);
    }
    notifyListeners();
  }

  /// Clears this book's saved speed and falls back to the global default.
  Future<void> resetBookSpeed() async {
    final book = _book;
    if (book == null) return;
    _hasCustomSpeed = false;
    final globalSpeed = await _store.setting('speed');
    _defaultSpeed = (double.tryParse(globalSpeed ?? '') ?? 1).clamp(
      minSpeed,
      maxSpeed,
    );
    _speed = _defaultSpeed;
    await _store.saveSetting('speed:${book.item.id}', '');
    await _engine?.setSpeed(_speed);
    notifyListeners();
  }

  Future<void> setSkipBackSeconds(int seconds) async {
    _skipBackSeconds = seconds.clamp(5, 120);
    await _store.saveSetting(skipBackKey, '$_skipBackSeconds');
    notifyListeners();
  }

  Future<void> setSkipForwardSeconds(int seconds) async {
    _skipForwardSeconds = seconds.clamp(5, 120);
    await _store.saveSetting(skipForwardKey, '$_skipForwardSeconds');
    notifyListeners();
  }

  Future<void> setMediaButtonMode(MediaButtonMode mode) async {
    _mediaButtonMode = mode;
    await _store.saveSetting(mediaButtonModeKey, mode.name);
    notifyListeners();
  }

  Future<void> setSpeedPresets(List<double> presets) async {
    final clean = presets
        .map((v) => ((v * 20).round() / 20).clamp(minSpeed, maxSpeed))
        .toSet()
        .toList()
      ..sort();
    if (clean.isEmpty) return;
    _speedPresets = clean;
    await _store.saveSetting(speedPresetsKey, jsonEncode(clean));
    notifyListeners();
  }

  Future<void> setSleepChime(bool enabled) async {
    _sleepChime = enabled;
    await _store.saveSetting(sleepChimeKey, enabled ? '1' : '0');
    notifyListeners();
  }

  Future<void> setVoiceBoost(bool enabled) async {
    _voiceBoost = enabled;
    final id = _book?.item.id;
    if (id != null) {
      await _store.saveSetting('$voiceBoostKey:$id', enabled ? '1' : '0');
    }
    await _store.saveSetting(voiceBoostKey, enabled ? '1' : '0');
    await _engine?.setVoiceBoost(enabled);
    notifyListeners();
  }

  Future<void> setSkipSilence(bool enabled) async {
    _skipSilence = enabled;
    final id = _book?.item.id;
    if (id != null) {
      await _store.saveSetting('$skipSilenceKey:$id', enabled ? '1' : '0');
    }
    await _store.saveSetting(skipSilenceKey, enabled ? '1' : '0');
    await _engine?.setSkipSilence(enabled);
    notifyListeners();
  }

  Future<void> setSmartRewind(bool enabled) async {
    _smartRewind = enabled;
    await _store.saveSetting(smartRewindKey, enabled ? '1' : '0');
    notifyListeners();
  }

  Future<void> setEqPreset(EqPreset preset) async {
    _eqPreset = preset;
    final id = _book?.item.id;
    if (id != null) await _store.saveSetting('$eqKey:$id', preset.name);
    await _store.saveSetting(eqKey, preset.name);
    await _engine?.setEqPreset(preset);
    notifyListeners();
  }

  Future<void> setMonoAudio(bool enabled) async {
    _monoAudio = enabled;
    final id = _book?.item.id;
    if (id != null) {
      await _store.saveSetting('$monoAudioKey:$id', enabled ? '1' : '0');
    }
    await _store.saveSetting(monoAudioKey, enabled ? '1' : '0');
    await _engine?.setMonoAudio(enabled);
    notifyListeners();
  }

  Future<void> setShakeToExtend(bool enabled) async {
    _shakeToExtend = enabled;
    await _store.saveSetting(shakeToExtendKey, enabled ? '1' : '0');
    notifyListeners();
  }

  Future<void> setAutoSleepMinutes(int minutes) async {
    _autoSleepMinutes = minutes.clamp(0, 240);
    _lastInteraction = DateTime.now();
    await _store.saveSetting(autoSleepMinutesKey, '$_autoSleepMinutes');
    notifyListeners();
  }

  /// Resets the inactivity timer when the user interacts with playback.
  void recordInteraction() {
    _lastInteraction = DateTime.now();
  }

  /// Called when a live progress event arrives from another device.
  void noteRemotePlayback(String itemId, {double? remotePosition}) {
    final sameBook = _book?.item.id == itemId;
    if (sameBook && _playing) {
      if (remotePosition != null &&
          (remotePosition - position.value).abs() < 8) {
        return;
      }
      otherDeviceActive.value = remotePosition == null
          ? 'This book is also being played on another device.'
          : 'Another device updated this book to ${formatClock(remotePosition)}.';
      notifyListeners();
      return;
    }
    // Ignore immediate echoes of our own recent pause/save.
    if (sameBook &&
        _pausedAt != null &&
        DateTime.now().difference(_pausedAt!) < const Duration(seconds: 6) &&
        (remotePosition == null ||
            (remotePosition - position.value).abs() < 8)) {
      return;
    }
    if (remotePosition != null) {
      remoteActivity.value = RemoteActivity(
        itemId: itemId,
        positionS: remotePosition,
        updatedAt: DateTime.now(),
      );
      _remoteTimer?.cancel();
      _remoteTimer = Timer(const Duration(seconds: 90), () {
        if (!_shutDown) {
          remoteActivity.value = null;
          notifyListeners();
        }
      });
      notifyListeners();
    }
  }

  void dismissRemoteActivity() {
    _remoteTimer?.cancel();
    if (remoteActivity.value == null) return;
    remoteActivity.value = null;
    notifyListeners();
  }

  void dismissOtherDeviceActive() {
    if (otherDeviceActive.value == null) return;
    otherDeviceActive.value = null;
    notifyListeners();
  }

  void clearJustFinished() {
    if (justFinishedId.value == null) return;
    justFinishedId.value = null;
  }

  // ───────────────────────── Sleep timer ─────────────────────────

  void setSleep(SleepTimer? timer) {
    recordInteraction();
    _sleep = timer;
    unawaited(_restoreVolume());
    notifyListeners();
  }

  /// Extends the active sleep timer, or starts a new one for [extra].
  void extendSleep(Duration extra) {
    recordInteraction();
    final current = _sleep;
    final base = current?.until ?? DateTime.now();
    _sleep = SleepTimer.after(
      (base.isBefore(DateTime.now()) ? DateTime.now() : base).add(extra),
    );
    unawaited(_restoreVolume());
    notifyListeners();
  }

  /// Time until the sleep timer stops playback, or null without one.
  Duration? get sleepLeft {
    final sleep = _sleep, book = _book;
    if (sleep == null || book == null) return null;
    if (sleep.until case final until?) {
      final left = until.difference(DateTime.now());
      return left.isNegative ? Duration.zero : left;
    }
    final end = book.chapters[sleep.endOfChapter!].endS;
    final seconds = math.max(0.0, end - position.value) / _speed;
    return Duration(milliseconds: (seconds * 1000).round());
  }

  /// [passed] is the chapter that just ended, if any.
  void _checkSleep([int? passed]) {
    final sleep = _sleep, left = sleepLeft;
    if (sleep == null || left == null) return;
    if (sleep.endOfChapter case final wanted?) {
      if (chapter < wanted) return;
      // Moved past it by hand: then it is about the chapter playing now.
      if (chapter > wanted && passed != wanted) {
        _sleep = SleepTimer.chapter(chapter);
        return;
      }
    }
    if (left == Duration.zero) {
      _sleep = null;
      _recordLog('Sleep timer stopped');
      if (_sleepChime) unawaited(SystemSound.play(SystemSoundType.click));
      unawaited(pause());
    } else if (left < _fade) {
      _faded = true;
      unawaited(_engine?.setVolume(left.inMilliseconds / _fade.inMilliseconds));
    } else {
      unawaited(_restoreVolume());
    }
  }

  Future<void> _restoreVolume() async {
    if (!_faded) return;
    _faded = false;
    await _engine?.setVolume(1);
  }

  // ───────────────────────── Keeping track ─────────────────────────

  static int _today() {
    final d = DateTime.now();
    return d.year * 10000 + d.month * 100 + d.day;
  }

  void _startTicking() {
    _ticks = 0;
    _day = _today();
    _sinceTick
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stopTicking() {
    _ticker?.cancel();
    _ticker = null;
    _sinceTick.stop();
  }

  void _tick() {
    if (_today() != _day) {
      // The server files a whole session under one date.
      _day = _today();
      _listening = null;
    }
    _count();
    _checkSleep();
    if (_autoSleepMinutes > 0 &&
        DateTime.now().difference(_lastInteraction) >=
            Duration(minutes: _autoSleepMinutes)) {
      _lastInteraction = DateTime.now();
      unawaited(pause());
      return;
    }
    _ticks++;
    if (_opening) return;
    if (_ticks % _saveEvery == 0) unawaited(_save());
    if (_ticks % _sendEvery == 0) unawaited(sync.push());
  }

  /// Adds the time since the last call, if there was sound.
  void _count() {
    final seconds = _sinceTick.elapsedMilliseconds / 1000;
    _sinceTick.reset();
    final book = _book;
    if (book == null || _opening || _buffering || _tracks == null) return;
    // More than this means the computer was asleep.
    final heard = math.min(seconds, 5.0);
    if (heard <= 0) return;
    final listening = _listening ??= Listening(
      itemId: book.item.id,
      mediaId: book.item.mediaId,
      title: book.item.title,
      author: book.item.authorDisplay,
      duration: book.duration,
      startPosition: position.value,
      startedAt: sync.now,
      local: _local,
    );
    listening.listened += heard;
    if (_other != null && (_listenedSinceOffer += heard) > 120) {
      unawaited(dismissOther());
    }
  }

  /// Moving while paused is not listening, so it makes no session.
  Future<void> _save({bool listened = true}) async {
    final book = _book;
    if (book == null) return;
    _saving++;
    try {
      _savedAt = await _store.savePosition(
        book.item.id,
        position.value,
        duration: book.duration,
        now: sync.now,
        listening: listened ? _listening : null,
      );
    } finally {
      _saving--;
    }
  }

  // ───────────────────────── Other devices, bookmarks ─────────────────────────

  Future<void> goToOther() async {
    final other = _other, book = _book;
    if (other == null || book == null) return;
    await _store.resolveConflict(other.conflictId, sync.now);
    if (other.finished) {
      await pause();
      await sync.setFinished(
        book.item.id,
        finished: true,
        finishedAt: other.finishedAt,
      );
    } else {
      await seek(other.position);
    }
  }

  Future<void> dismissOther() async {
    final other = _other;
    if (other == null) return;
    _other = null;
    notifyListeners();
    await _store.resolveConflict(other.conflictId, sync.now);
  }

  /// Marks a book finished, or as not started.
  Future<void> setFinished(String itemId, {required bool finished}) async {
    final loaded = _book?.item.id == itemId;
    if (loaded) {
      await pause();
      _listening = null;
    }
    await sync.setFinished(itemId, finished: finished);
    if (loaded && !finished) {
      _setPosition(0);
      await _moveEngine();
    }
  }

  /// Saves a bookmark here and returns its time. Pass [note] to attach a custom
  /// note, or [snippetSeconds] to label it as a clip range (e.g. 30s back).
  Future<int?> addBookmark({String? note, int? snippetSeconds}) async {
    final book = _book;
    if (book == null) return null;
    recordInteraction();
    final end = position.value.floor();
    final start = snippetSeconds == null
        ? end
        : math.max(0, end - snippetSeconds);
    final label = note != null && note.trim().isNotEmpty
        ? note.trim()
        : snippetSeconds == null
        ? '${book.chapters[chapter].title}, ${formatClock(end.toDouble())}'
        : 'Clip ${formatClock(start.toDouble())}–${formatClock(end.toDouble())}';
    await sync.addBookmark(book.item.id, start, label);
    _recordLog('Bookmarked', start.toDouble());
    return start;
  }

  /// Updates the label/note of an existing bookmark at [timeS] without
  /// creating a duplicate entry at the current playback time.
  Future<void> updateBookmark(int timeS, String note) async {
    final book = _book;
    if (book == null) return;
    recordInteraction();
    final trimmed = note.trim();
    if (trimmed.isEmpty) return;
    await sync.addBookmark(book.item.id, timeS, trimmed);
  }

  void _recordLog(String label, [double? atPosition]) {
    final book = _book;
    if (book == null || _shutDown) return;
    final entry = ListeningEvent(
      atMs: DateTime.now().millisecondsSinceEpoch,
      positionS: atPosition ?? position.value,
      label: label,
    );
    _listeningLog = [
      entry,
      ..._listeningLog,
    ].take(_maxLogEntries).toList();
    unawaited(
      _store.saveSetting(
        'log:${book.item.id}',
        jsonEncode([for (final e in _listeningLog) e.toJson()]),
      ),
    );
  }

  Future<void> clearListeningLog() async {
    final book = _book;
    if (book == null) return;
    _listeningLog = [];
    await _store.saveSetting('log:${book.item.id}', '[]');
    notifyListeners();
  }

  Future<void> addToQueue(String itemId, {bool next = false}) async {
    _playNextQueue.remove(itemId);
    if (next) {
      _playNextQueue.insert(0, itemId);
    } else {
      _playNextQueue.add(itemId);
    }
    await _saveQueue();
    notifyListeners();
  }

  Future<void> removeFromQueue(String itemId) async {
    if (!_playNextQueue.remove(itemId)) return;
    await _saveQueue();
    notifyListeners();
  }

  Future<void> reorderQueue(
    int oldIndex,
    int newIndex, {
    bool adjusted = false,
  }) async {
    if (oldIndex < 0 || oldIndex >= _playNextQueue.length) return;
    var target = newIndex;
    if (!adjusted && target > oldIndex) target--;
    target = target.clamp(0, _playNextQueue.length - 1);
    final item = _playNextQueue.removeAt(oldIndex);
    _playNextQueue.insert(target, item);
    await _saveQueue();
    notifyListeners();
  }

  Future<void> clearQueue() async {
    _playNextQueue = [];
    await _saveQueue();
    notifyListeners();
  }

  Future<void> _saveQueue() =>
      _store.saveSetting(playNextQueueKey, jsonEncode(_playNextQueue));

  /// Saves the position and lets go of the audio and the database.
  Future<void> shutDown() async {
    await pause();
    _shutDown = true;
    _turn++;
    _stopTicking();
    _undoTimer?.cancel();
    _remoteTimer?.cancel();
    await _progressRows?.cancel();
    await _conflicts?.cancel();
    await _engineEvents?.cancel();
    await _engine?.dispose();
    otherDeviceActive.dispose();
    remoteActivity.dispose();
    justFinishedId.dispose();
  }
}
