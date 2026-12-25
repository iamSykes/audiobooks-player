import 'dart:async';

import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/playback/audio_engine.dart';

/// Does what it is told and plays nothing. Tests move it along by hand.
class FakeEngine implements AudioEngine {
  final _events = StreamController<EngineEvent>.broadcast(sync: true);
  List<StreamTrack> tracks = const [];
  (int, double) place = (0, 0);
  final seeks = <(int, double)>[];
  int opened = 0, stopped = 0;
  bool playing = false, disposed = false;
  double speed = 1, volume = 1;

  /// Holds back [open] and [seek] while set.
  Completer<void>? hold;

  void at(int index, double seconds, {bool buffering = false}) {
    place = (index, seconds);
    _events.add(EnginePosition(index, seconds, buffering: buffering));
  }

  void send(EngineEvent event) => _events.add(event);

  @override
  Stream<EngineEvent> get events => _events.stream;

  @override
  Future<void> open(
    List<StreamTrack> tracks, {
    required int index,
    required double offset,
    required double speed,
  }) async {
    opened++;
    this.tracks = tracks;
    this.speed = speed;
    place = (index, offset);
    await hold?.future;
  }

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(int index, double offset) async {
    seeks.add((index, offset));
    place = (index, offset);
    await hold?.future;
  }

  @override
  Future<void> stop() async {
    stopped++;
    playing = false;
  }

  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;

  bool voiceBoost = false, skipSilence = false, monoAudio = false;
  EqPreset eqPreset = EqPreset.flat;

  @override
  Future<void> setVolume(double volume) async => this.volume = volume;

  @override
  Future<void> setVoiceBoost(bool enabled) async => voiceBoost = enabled;

  @override
  Future<void> setSkipSilence(bool enabled) async => skipSilence = enabled;

  @override
  Future<void> setEqPreset(EqPreset preset) async => eqPreset = preset;

  @override
  Future<void> setMonoAudio(bool enabled) async => monoAudio = enabled;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _events.close();
  }
}
