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

  final _loudness = AndroidLoudnessEnhancer();
  final _equalizer = AndroidEqualizer();
  late final _player = AudioPlayer(
    handleInterruptions: false,
    useProxyForRequestHeaders: false,
    audioPipeline: AudioPipeline(
      androidAudioEffects: [_loudness, _equalizer],
    ),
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
      await _applyVoiceBoost();
      await _applyEq();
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
      _player.setVolume(volume.clamp(0.0, 1.0));

  bool _voiceBoost = false;
  bool _skipSilence = false;
  EqPreset _eqPreset = EqPreset.flat;
  bool _monoAudio = false;

  @override
  Future<void> setVoiceBoost(bool enabled) async {
    _voiceBoost = enabled;
    await _applyVoiceBoost();
  }

  Future<void> _applyVoiceBoost() async {
    try {
      await _loudness.setEnabled(_voiceBoost);
      await _loudness.setTargetGain(_voiceBoost ? 4.5 : 0.0);
    } catch (_) {
      // Some older Android devices/emulators refuse LoudnessEnhancer.
    }
  }

  @override
  Future<void> setSkipSilence(bool enabled) async {
    _skipSilence = enabled;
    await _player.setSkipSilenceEnabled(_skipSilence);
  }

  @override
  Future<void> setEqPreset(EqPreset preset) async {
    _eqPreset = preset;
    await _applyEq();
  }

  Future<void> _applyEq() async {
    try {
      await _equalizer.setEnabled(_eqPreset != EqPreset.flat);
      final params = await _equalizer.parameters.timeout(
        const Duration(seconds: 2),
      );
      double gainFor(double hz) => switch (_eqPreset) {
        EqPreset.flat => 0.0,
        EqPreset.narration =>
          hz <= 150
              ? -4.0
              : hz <= 500
              ? -1.0
              : hz <= 2000
              ? 3.0
              : hz <= 6000
              ? 3.5
              : -1.0,
        EqPreset.bassReduce =>
          hz <= 150
              ? -6.0
              : hz <= 400
              ? -2.5
              : 0.0,
        EqPreset.bright =>
          hz <= 200
              ? -1.0
              : hz >= 2000
              ? 4.0
              : 1.0,
        EqPreset.warm =>
          hz <= 250
              ? 3.5
              : hz >= 4000
              ? -2.5
              : 0.5,
      };
      for (final band in params.bands) {
        final db = gainFor(band.centerFrequency)
            .clamp(params.minDecibels, params.maxDecibels);
        await band.setGain(db);
      }
    } catch (_) {
      // Equalizer may be unavailable on emulators or while idle.
    }
  }

  @override
  Future<void> setMonoAudio(bool enabled) async {
    _monoAudio = enabled;
    // just_audio's ExoPlayer pipeline does not expose a Dart AudioProcessor
    // for channel downmixing. Mono audio works natively on Windows (mpv) and
    // follows Android's Settings > Accessibility > Audio adjustment > Mono.
    if (_monoAudio) {
      // Flag retained so UI preference persists across devices.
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
