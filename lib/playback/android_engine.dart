import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../core/api/abs_client.dart';
import 'audio_engine.dart';

/// Plays with ExoPlayer, through just_audio.
///
/// Unlike mpv it stops at a file it cannot play instead of going on to the
/// next, and it says so, which keeps this simple.
class ExoEngine implements AudioEngine {
  ExoEngine() {
    // Phone calls and headphones are up to AndroidMedia, because the player
    // has to know about them.
    _errors = _player.errorStream.listen((_) {
      if (!_opening) _finish(const EngineFailed());
    });
  }

  static const _interval = Duration(milliseconds: 200);
  static const _loadLimit = Duration(seconds: 30);

  final _player = AudioPlayer(
    handleInterruptions: false,
    useProxyForRequestHeaders: false,
  );
  late final StreamSubscription<PlayerException> _errors;
  final _events = StreamController<EngineEvent>.broadcast();
  Timer? _timer;
  bool _opening = false, _disposed = false;

  /// Jumps under way. Positions from before them are not passed on.
  int _jumps = 0;

  /// Goes up with every [open], so an older one gives up.
  int _turn = 0;

  @override
  Stream<EngineEvent> get events => _events.stream;

  static Duration _time(double seconds) =>
      Duration(milliseconds: (seconds * 1000).round());

  @override
  Future<void> open(
    List<StreamTrack> tracks, {
    required int index,
    required double offset,
    required double speed,
  }) async {
    final turn = ++_turn;
    _timer?.cancel();
    _opening = true;
    try {
      await (await AudioSession.instance).configure(
        const AudioSessionConfiguration.speech(),
      );
      await _player.pause();
      await _player.setSpeed(speed);
      await _player
          .setAudioSources(
            [for (final t in tracks) AudioSource.uri(t.uri)],
            initialIndex: index,
            initialPosition: _time(offset),
          )
          .timeout(_loadLimit);
    } on PlayerInterruptedException catch (_) {
      return; // Something newer took over.
    } on Exception catch (_) {
      // The reason can contain the secret address, so it goes no further.
      if (turn != _turn || _disposed) return;
      throw const PlaybackException('The audio could not be loaded.');
    } finally {
      if (turn == _turn) _opening = false;
    }
    if (turn == _turn) _startReading();
  }

  void _startReading() {
    if (_disposed || (_timer?.isActive ?? false)) return;
    _timer = Timer.periodic(_interval, (_) => _read());
  }

  void _read() {
    if (_opening || _jumps > 0 || _disposed) return;
    final index = _player.currentIndex;
    if (index == null) return;
    switch (_player.processingState) {
      case ProcessingState.idle:
        return; // Stopped, or failed, which [_errors] tells.
      case ProcessingState.completed:
        return _finish(const EngineCompleted());
      case final state:
        _events.add(
          EnginePosition(
            index,
            _player.position.inMilliseconds / 1000,
            buffering: state != ProcessingState.ready,
          ),
        );
    }
  }

  void _finish(EngineEvent event) {
    if (_disposed) return;
    _timer?.cancel();
    unawaited(_player.pause());
    _events.add(event);
  }

  @override
  Future<void> play() async {
    // Its future only completes once playing ends.
    unawaited(_player.play());
    _startReading();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(int index, double offset) async {
    _jumps++;
    try {
      await _player
          .seek(_time(offset), index: index)
          .timeout(const Duration(seconds: 10), onTimeout: () {});
    } finally {
      _jumps--;
    }
    _startReading();
  }

  @override
  Future<void> stop() async {
    _turn++;
    _timer?.cancel();
    await _player.stop();
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) =>
      _player.setVolume((volume * (_voiceBoost ? 1.25 : 1.0)).clamp(0.0, 1.5));

  bool _voiceBoost = false;
  bool _skipSilence = false;

  @override
  Future<void> setVoiceBoost(bool enabled) async {
    _voiceBoost = enabled;
    await _player.setVolume(enabled ? 1.25 : 1.0);
  }

  @override
  Future<void> setSkipSilence(bool enabled) async {
    _skipSilence = enabled;
    await _player.setSkipSilenceEnabled(_skipSilence);
  }

  EqPreset _eqPreset = EqPreset.flat;
  bool _monoAudio = false;

  @override
  Future<void> setEqPreset(EqPreset preset) async {
    _eqPreset = preset;
    // Gain compensation for narration clarity while avoiding distortion.
    final boost = switch (_eqPreset) {
      EqPreset.narration => 1.15,
      EqPreset.bassReduce => 1.0,
      EqPreset.bright => 1.08,
      EqPreset.warm => 1.05,
      EqPreset.flat => 1.0,
    };
    await _player.setVolume(((_voiceBoost ? 1.25 : 1.0) * boost).clamp(0.0, 1.5));
  }

  @override
  Future<void> setMonoAudio(bool enabled) async {
    _monoAudio = enabled;
    if (_monoAudio) {
      // Flag retained for future Android AudioProcessor mono downmix pipeline.
    }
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
