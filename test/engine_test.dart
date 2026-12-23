@TestOn('windows')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/playback/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

import 'support/fake_abs.dart';

/// The real engine, streaming from the test server without making a sound.
/// Needs a Windows build, which brings the audio library along.
void main() {
  final library = [
    for (final mode in const ['Release', 'Debug'])
      File('build/windows/x64/runner/$mode/libmpv-2.dll'),
  ].where((f) => f.existsSync()).firstOrNull;
  final missing = library == null ? 'needs flutter build windows' : null;

  late FakeAbs server;
  late Directory folder;
  late AbsClient client;
  late MpvEngine engine;
  final events = <EngineEvent>[];

  setUpAll(() {
    if (library != null) {
      MediaKit.ensureInitialized(libmpv: library.absolute.path);
    }
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('engine_test');
    server = await FakeAbs.start();
    server
      ..addBook('book', title: 'Book', duration: 60)
      ..audio['book'] = [
        for (var i = 0; i < 3; i++) (_wav('${folder.path}/$i.wav', 20), 20.0),
      ];
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access),
      saveTokens: (_) async {},
    );
    events.clear();
    if (library == null) return;
    engine = MpvEngine(audioOutput: 'null');
    engine.events.listen(events.add);
  });

  tearDown(() async {
    if (library != null) await engine.dispose();
    client.close();
    await server.stop();
    await folder.delete(recursive: true);
  });

  Future<List<StreamTrack>> stream() => client.stream('book', {}, player: 'x');
  EnginePosition? last() => events.whereType<EnginePosition>().lastOrNull;

  Future<void> until(bool Function() done) async {
    final limit = DateTime.now().add(const Duration(seconds: 15));
    while (!done()) {
      if (DateTime.now().isAfter(limit)) fail('Timed out. Last: ${last()}');
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('starts at the right spot and waits for Play', () async {
    await engine.open(await stream(), index: 1, offset: 12, speed: 1);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(last()!.index, 1);
    expect(last()!.seconds, closeTo(12, 0.2));
    await engine.play();
    await until(() => last()!.seconds > 13);
    // Nothing from before the right spot was ever reported.
    final all = events.whereType<EnginePosition>();
    expect(all.every((e) => e.index == 1 && e.seconds > 11.8), isTrue);
  }, skip: missing);

  test('moves within and between files, and keeps the pause', () async {
    await engine.open(await stream(), index: 0, offset: 0, speed: 1);
    await engine.play();
    await until(() => (last()?.seconds ?? 0) > 0.5);
    await engine.seek(0, 15);
    await until(() => last()!.seconds > 15.2);
    await engine.seek(2, 5);
    await until(() => last()!.index == 2 && last()!.seconds > 5.2);
    await engine.pause();
    await engine.seek(1, 3);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    expect(last()!.index, 1);
    expect(last()!.seconds, closeTo(3, 0.2));
  }, skip: missing);

  test('opens another book at the right spot too', () async {
    await engine.open(await stream(), index: 0, offset: 4, speed: 1);
    await engine.play();
    await until(() => (last()?.seconds ?? 0) > 4.3);
    events.clear();
    await engine.open(await stream(), index: 2, offset: 11, speed: 1);
    await engine.play();
    await until(() => (last()?.seconds ?? 0) > 11.5);
    final all = events.whereType<EnginePosition>();
    expect(all.every((e) => e.index == 2 && e.seconds > 10.8), isTrue);
  }, skip: missing);

  test('plays files on this device, and lets go of them', () async {
    // Spaces and accents, as in many user names.
    final place = await Directory('${folder.path}/José 100% 书').create();
    final file = _wav('${place.path}/001.wav', 20);
    await engine.open(
      [StreamTrack(Uri.file(file.absolute.path), 0, 20)],
      index: 0,
      offset: 7,
      speed: 1,
    );
    await engine.play();
    await until(() => (last()?.seconds ?? 0) > 7.5);
    await engine.stop();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await place.delete(recursive: true);
    expect(place.existsSync(), isFalse);

    // Still fine for the next book.
    events.clear();
    await engine.open(await stream(), index: 1, offset: 3, speed: 1);
    await engine.play();
    await until(() => last()?.index == 1 && last()!.seconds > 3.5);
  }, skip: missing);

  test('goes on to the next file and ends once', () async {
    await engine.open(await stream(), index: 1, offset: 18, speed: 2);
    await engine.play();
    await until(() => last()?.index == 2);
    expect(events.whereType<EngineFailed>(), isEmpty);
    await engine.seek(2, 18.5);
    await until(() => events.any((e) => e is EngineCompleted));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(events.whereType<EngineCompleted>(), hasLength(1));
    expect(events.whereType<EngineFailed>(), isEmpty);

    // And can be started over.
    await engine.seek(0, 0);
    await engine.play();
    await until(() => last()!.index == 0 && last()!.seconds > 0.5);
  }, skip: missing);

  test('plays faster on request', () async {
    await engine.open(await stream(), index: 0, offset: 0, speed: 1);
    await engine.setSpeed(3);
    await engine.play();
    await until(() => (last()?.seconds ?? 0) > 1);
    final from = last()!.seconds, clock = Stopwatch()..start();
    await Future<void>.delayed(const Duration(seconds: 2));
    final rate = (last()!.seconds - from) / (clock.elapsedMilliseconds / 1000);
    expect(rate, closeTo(3, 0.5));
  }, skip: missing);

  test('a file that cannot be read is an error, not the next file', () async {
    final tracks = await stream();
    await server.dropStreams();
    await expectLater(
      engine.open(tracks, index: 0, offset: 5, speed: 1),
      throwsA(isA<PlaybackException>()),
    );
  }, skip: missing);

  test('a file that ends too early is a failure, not the end', () async {
    // The server says 60 seconds, the file has 20.
    final t = (await stream()).first;
    await engine.open(
      [StreamTrack(t.uri, 0, 60), StreamTrack(t.uri, 60, 60)],
      index: 0,
      offset: 18,
      speed: 2,
    );
    await engine.play();
    await until(() => events.any((e) => e is EngineFailed));
    expect(last()!.index, 0);
    expect(last()!.seconds, closeTo(20, 1.5));
    expect(events.whereType<EngineCompleted>(), isEmpty);
  }, skip: missing);
}

/// Silence as a sound file.
File _wav(String path, int seconds) {
  const rate = 8000;
  final size = rate * seconds * 2;
  final bytes = Uint8List(44 + size);
  void text(int at, String s) => bytes.setAll(at, s.codeUnits);
  text(0, 'RIFF');
  text(8, 'WAVEfmt ');
  text(36, 'data');
  ByteData.view(bytes.buffer)
    ..setUint32(4, 36 + size, Endian.little)
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little)
    ..setUint32(40, size, Endian.little);
  return File(path)..writeAsBytesSync(bytes);
}
