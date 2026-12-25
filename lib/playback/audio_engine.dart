import 'dart:async';
import 'dart:io';

import 'package:media_kit/media_kit.dart';

import '../core/api/abs_client.dart';
import 'android_engine.dart';

class PlaybackException implements Exception {
  const PlaybackException(this.message);
  final String message;
  @override
  String toString() => message;
}

sealed class EngineEvent {
  const EngineEvent();
}

/// Where playback is, in seconds within one file.
class EnginePosition extends EngineEvent {
  const EnginePosition(this.index, this.seconds, {this.buffering = false});
  final int index;
  final double seconds;
  final bool buffering;
}

/// The last file played to its end.
class EngineCompleted extends EngineEvent {
  const EngineCompleted();
}

/// The stream broke off. The last position sent is still right.
class EngineFailed extends EngineEvent {
  const EngineFailed();
}

enum EqPreset {
  flat('Flat'),
  narration('Narration'),
  bassReduce('Bass cut'),
  bright('Bright'),
  warm('Warm');

  const EqPreset(this.label);
  final String label;
}

/// Plays a list of files as one. There is one engine per platform.
abstract interface class AudioEngine {
  Stream<EngineEvent> get events;

  /// Completes when the audio at that spot is ready, without starting it.
  Future<void> open(
    List<StreamTrack> tracks, {
    required int index,
    required double offset,
    required double speed,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> seek(int index, double offset);

  /// Lets go of all files, until the next [open].
  Future<void> stop();

  /// Changes the speed but not the pitch.
  Future<void> setSpeed(double speed);

  /// 0 to 1.
  Future<void> setVolume(double volume);

  /// Levels narration loudness and lifts voices.
  Future<void> setVoiceBoost(bool enabled);

  /// Shortens long pauses in speech.
  Future<void> setSkipSilence(bool enabled);

  /// Applies an EQ preset suited for speech or listening preference.
  Future<void> setEqPreset(EqPreset preset);

  /// Downmixes stereo audio to mono (useful for single-earbud listening).
  Future<void> setMonoAudio(bool enabled);

  Future<void> dispose();
}

AudioEngine createAudioEngine() =>
    Platform.isAndroid ? ExoEngine() : MpvEngine();

/// Plays with mpv, through media_kit.
///
/// Instead of following media_kit's separate streams, this reads mpv's state
/// a few times a second. File and position then always belong together, and a
/// stream that broke off can be told apart from one that ended: mpv simply
/// goes on to the next file in both cases, which in a book could be hours
/// further on.
class MpvEngine implements AudioEngine {
  /// Tests set [audioOutput] to 'null' to make no sound.
  MpvEngine({this._audioOutput}) {
    MediaKit.ensureInitialized();
    _player = Player(
      configuration: const PlayerConfiguration(title: 'Audiobooks'),
    );
    _errors = _player.stream.error.listen((_) => _sawError = true);
  }

  static const _interval = Duration(milliseconds: 200);
  static const _loadLimit = Duration(seconds: 30);

  /// How close to its end a file must have been to count as played.
  static const _endMargin = 4.0;

  final String? _audioOutput;
  late final Player _player;
  late final StreamSubscription<String> _errors;
  final _events = StreamController<EngineEvent>.broadcast();
  NativePlayer get _mpv => _player.platform! as NativePlayer;

  List<StreamTrack> _tracks = const [];
  int _index = 0;
  double _last = 0;

  /// Where a jump is going. Positions from before it are not passed on.
  double? _target;
  DateTime _targetSince = DateTime(0);
  bool _loading = false, _reading = false, _sawError = false;
  bool _disposed = false;

  /// Goes up with every jump, so an older one that is still loading gives up.
  int _turn = 0;
  Timer? _timer;

  @override
  Stream<EngineEvent> get events => _events.stream;

  @override
  Future<void> open(
    List<StreamTrack> tracks, {
    required int index,
    required double offset,
    required double speed,
  }) async {
    _timer?.cancel();
    _tracks = tracks;
    if (_audioOutput != null) await _mpv.setProperty('ao', _audioOutput);
    // Ride out short network trouble.
    await _mpv.setProperty(
      'stream-lavf-o',
      'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5',
    );
    await _mpv.setProperty('prefetch-playlist', 'yes');
    await _player.setRate(speed);
    await _load(
      index,
      offset,
      () => _player.open(
        Playlist([for (final t in tracks) Media('${t.uri}')], index: index),
        play: false,
      ),
    );
    if (!_disposed) {
      _timer = Timer.periodic(_interval, (_) => unawaited(_read()));
    }
  }

  Future<void> _load(
    int index,
    double offset,
    Future<void> Function() start,
  ) async {
    final turn = ++_turn;
    _loading = true;
    _sawError = false;
    _index = index;
    _last = offset;
    // Starting at the right spot beats jumping there afterwards, which would
    // fetch the beginning of the file first. But media_kit forgets this when
    // another file was loaded before, so stay silent until it is checked.
    await _mpv.setProperty('mute', 'yes');
    await _mpv.setProperty('start', offset.toStringAsFixed(3));
    try {
      await start();
      final limit = DateTime.now().add(_loadLimit);
      var corrected = false;
      while (true) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        if (_disposed || turn != _turn) return;
        final time = double.tryParse(await _get('time-pos'));
        if (await _get('playlist-pos') == '$index' && time != null) {
          if ((time - offset).abs() < 2) break;
          if (!corrected && turn == _turn && !_disposed) {
            corrected = true;
            await _player.seek(Duration(milliseconds: (offset * 1000).round()));
          }
        }
        final idle = _sawError && await _get('idle-active') == 'yes';
        final elsewhere =
            _sawError &&
            (int.tryParse(await _get('playlist-pos')) ?? index) > index;
        if (idle || elsewhere || DateTime.now().isAfter(limit)) {
          await _player.pause();
          throw const PlaybackException('The audio could not be loaded.');
        }
      }
      _aim(offset);
    } finally {
      if (turn == _turn && !_disposed) {
        _loading = false;
        await _mpv.setProperty('start', 'none');
        await _mpv.setProperty('mute', 'no');
      }
    }
  }

  void _aim(double offset) {
    _target = offset;
    _targetSince = DateTime.now();
  }

  Future<String> _get(String name) async {
    if (_disposed) return '';
    return _mpv.getProperty(name);
  }

  Future<void> _read() async {
    if (_loading || _reading || _disposed) return;
    _reading = true;
    final turn = _turn;
    try {
      final before = await _get('playlist-pos');
      final time = double.tryParse(await _get('time-pos'));
      final seeking = await _get('seeking') == 'yes';
      final ended = await _get('eof-reached') == 'yes';
      final waiting = await _get('paused-for-cache') == 'yes';
      final idle = await _get('idle-active') == 'yes';
      final index = int.tryParse(before);
      if (_disposed || _loading || turn != _turn) return;
      if (before != await _get('playlist-pos') || turn != _turn) return;

      final playedOut = _last >= _tracks[_index].duration - _endMargin;
      if (idle || index == null || index < 0) {
        return playedOut && _index == _tracks.length - 1
            ? _finish(const EngineCompleted())
            : _finish(const EngineFailed());
      }
      if (index != _index) {
        if (index != _index + 1 || !playedOut) {
          return _finish(const EngineFailed());
        }
        _index = index;
        _last = 0;
        _target = null;
      }
      if (time == null || seeking) {
        _events.add(EnginePosition(_index, _last, buffering: true));
        return;
      }
      if (_target case final target?) {
        final late =
            DateTime.now().difference(_targetSince) >
            const Duration(seconds: 3);
        if ((time - target).abs() > 3 && !late) return;
        _target = null;
      }
      _last = time;
      _events.add(EnginePosition(_index, time, buffering: waiting));
      if (ended && index == _tracks.length - 1) {
        return _finish(
          time >= _tracks[index].duration - _endMargin
              ? const EngineCompleted()
              : const EngineFailed(),
        );
      }
    } finally {
      _reading = false;
    }
  }

  void _finish(EngineEvent event) {
    _timer?.cancel();
    if (event is EngineFailed) unawaited(_player.pause());
    _events.add(event);
  }

  void _resumeReading() {
    if (_disposed || (_timer?.isActive ?? false)) return;
    _timer = Timer.periodic(_interval, (_) => unawaited(_read()));
  }

  @override
  Future<void> play() async {
    await _player.play();
    _resumeReading();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(int index, double offset) async {
    if (index == _index && !_loading) {
      _turn++;
      _last = offset;
      _aim(offset);
      await _player.seek(Duration(milliseconds: (offset * 1000).round()));
    } else {
      // Not media_kit's jump(): that starts playing before it has moved.
      await _load(
        index,
        offset,
        () => _mpv.setProperty('playlist-pos', '$index'),
      );
    }
    _resumeReading();
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _turn++;
    await _player.stop();
  }

  @override
  Future<void> setSpeed(double speed) => _player.setRate(speed);

  bool _voiceBoost = false;
  bool _skipSilence = false;
  bool _monoAudio = false;
  EqPreset _eqPreset = EqPreset.flat;

  Future<void> _applyFilters() async {
    if (_disposed) return;
    final eqFilter = switch (_eqPreset) {
      EqPreset.flat => null,
      EqPreset.narration =>
        'lavfi=[highpass=f=110,equalizer=f=2800:width_type=o:width=1.4:g=4]',
      EqPreset.bassReduce =>
        'lavfi=[highpass=f=160,equalizer=f=120:width_type=o:width=1.2:g=-6]',
      EqPreset.bright =>
        'lavfi=[equalizer=f=4500:width_type=o:width=1.5:g=4]',
      EqPreset.warm =>
        'lavfi=[equalizer=f=220:width_type=o:width=1.2:g=3,equalizer=f=5000:width_type=o:width=1.5:g=-3]',
    };
    final chain = [
      if (_voiceBoost) 'lavfi=[dynaudnorm=f=150:g=15:p=0.9]',
      if (_skipSilence)
        'lavfi=[silenceremove=stop_periods=-1:stop_duration=0.45:stop_threshold=-42dB]',
      ?eqFilter,
      if (_monoAudio) 'lavfi=[pan=mono|c0=0.5*c0+0.5*c1]',
    ].join(',');
    await _mpv.setProperty('af', chain);
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume * 100);

  @override
  Future<void> setVoiceBoost(bool enabled) async {
    _voiceBoost = enabled;
    await _applyFilters();
  }

  @override
  Future<void> setSkipSilence(bool enabled) async {
    _skipSilence = enabled;
    await _applyFilters();
  }

  @override
  Future<void> setEqPreset(EqPreset preset) async {
    _eqPreset = preset;
    await _applyFilters();
  }

  @override
  Future<void> setMonoAudio(bool enabled) async {
    _monoAudio = enabled;
    await _applyFilters();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _turn++;
    _timer?.cancel();
    await _errors.cancel();
    await _events.close();
    await _player.dispose();
  }
}
