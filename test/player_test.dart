import 'dart:async';
import 'dart:io';

import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/playback/audio_engine.dart';
import 'package:audiobooks/playback/book_player.dart';
import 'package:audiobooks/sync/library_store.dart';
import 'package:audiobooks/sync/library_sync.dart';
import 'package:audiobooks/sync/progress_store.dart';
import 'package:audiobooks/sync/progress_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_abs.dart' hide Json;
import 'support/fake_engine.dart';

void main() {
  late FakeAbs server;
  late AppDatabase db;
  late AbsClient client;
  late LibrarySync library;
  late ProgressSync sync;
  late BookPlayer player;
  late FakeEngine engine;

  setUp(() async {
    server = await FakeAbs.start();
    db = AppDatabase.memory();
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access, refresh: server.refreshToken),
      saveTokens: (_) async {},
    );
    server
      ..addBook('long', title: 'Long', duration: 3000)
      ..addBook('other', title: 'Other', duration: 5000)
      ..audio['long'] = [(File('1'), 1200), (File('2'), 800), (File('3'), 1000)]
      ..audio['other'] = [(File('1'), 5000)];
    library = LibrarySync(client, LibraryStore(db));
    await library.syncAll();
    sync = ProgressSync(client, ProgressStore(db));
    engine = FakeEngine();
    player = BookPlayer(
      db: db,
      client: client,
      sync: sync,
      ensureDetails: library.ensureDetails,
      createEngine: () => engine,
    );
  });

  tearDown(() async {
    await player.shutDown();
    await sync.dispose();
    library.dispose();
    client.close();
    await db.close();
    await server.stop();
  });

  Future<void> pushed() async => expect(await sync.push(), isTrue);

  test('files are one timeline, and listening is reported', () async {
    await player.open('long');
    expect((engine.place, engine.playing), ((0, 0.0), true));
    engine.at(1, 100);
    expect(player.position.value, 1300);
    expect(player.chapter, 1);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    await player.seek(2500);
    expect(engine.place, (2, 500.0));
    await player.pause();
    await pushed();

    final s = server.sessions.values.single;
    expect((s['libraryItemId'], s['currentTime']), ('long', 2500));
    expect(s['timeListening'], inInclusiveRange(1.0, 3.0));
    expect(server.progressOf('long')!['currentTime'], 2500);
    expect(await sync.store.unsentProgress(), isEmpty);

    // Pausing briefly continues the same session.
    await player.play();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await player.pause();
    await pushed();
    expect(server.sessions, hasLength(1));
  });

  test('moving while paused saves the place but no listening', () async {
    await player.open('long');
    await player.pause();
    await pushed();
    final sessions = server.sessions.length;
    final before = (server.sessions.values.firstOrNull ?? {})['updatedAt'];
    await player.seek(700);
    await pushed();
    expect(server.progressOf('long')!['currentTime'], 700);
    expect(server.sessions, hasLength(sessions));
    expect((server.sessions.values.firstOrNull ?? {})['updatedAt'], before);
  });

  test('quick skips add up to one jump', () async {
    await player.open('long');
    engine
      ..seeks.clear()
      ..hold = Completer();
    final skips = [for (var i = 0; i < 5; i++) player.skip(30)];
    expect(player.position.value, 150);
    engine.hold!.complete();
    engine.hold = null;
    await Future.wait(skips);
    expect(engine.seeks, [(0, 30.0), (0, 150.0)]);
  });

  test('play, pause and play while loading ends up playing once', () async {
    engine.hold = Completer();
    final first = player.open('long');
    await _until(() => engine.opened == 1);
    await player.pause();
    final second = player.play();
    await _until(() => engine.opened == 2);
    engine.hold!.complete();
    engine.hold = null;
    await Future.wait([first, second]);
    expect(
      (engine.playing, player.playing, player.waiting),
      (true, true, false),
    );

    await player.pause();
    expect(engine.playing, isFalse);
  });

  test('a stream that breaks off goes on at the same place', () async {
    await player.open('long');
    engine
      ..at(0, 600)
      ..send(const EngineFailed());
    await _until(() => engine.opened == 2 && !player.waiting);
    expect((engine.place, engine.playing), ((0, 600.0), true));
    expect(player.error, isNull);
  });

  test('a file shorter than promised does not get stuck', () async {
    await player.open('long');
    engine
      ..at(0, 1100)
      ..send(const EngineFailed());
    await _until(() => engine.opened == 2 && !player.waiting);
    engine
      ..at(0, 1101)
      ..send(const EngineFailed());
    await _until(() => engine.opened == 3 && !player.waiting);
    expect((engine.place, engine.playing), ((1, 0.0), true));
  });

  test('a book gone from the server says so', () async {
    server.items.remove('long');
    await player.open('long');
    expect(player.playing, isFalse);
    expect(player.error, isNotNull);
  });

  test('the end marks the book finished, and Play starts again', () async {
    await player.open('long', at: 2900);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    engine
      ..at(2, 999.8)
      ..send(const EngineCompleted());
    await _until(() => !player.playing);
    await _until(
      () async => (await db.select(db.progress).getSingle()).isFinished,
    );
    await pushed();
    expect(server.progressOf('long')!['isFinished'], isTrue);
    await player.play();
    expect((player.position.value, engine.place), (0, (0, 0.0)));
  });

  test('changing books keeps both places', () async {
    await player.open('long');
    engine.at(0, 321);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await player.open('other', at: 4000);
    engine.at(0, 4001);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await player.pause();
    await pushed();
    expect(server.progressOf('long')!['currentTime'], 321);
    expect(server.progressOf('other')!['currentTime'], 4001);
    expect(server.sessions, hasLength(2));
  });

  test('sleeps at the end of the chapter, not later', () async {
    await player.open('long', at: 900);
    player.setSleep(SleepTimer.chapter(player.chapter));
    engine.at(0, 999);
    expect(player.playing, isTrue);
    engine.at(0, 1000.1);
    expect(player.playing, isFalse);
    expect(player.sleep, isNull);
  });

  test('fades out, and a timer that ran out in a pause is gone', () async {
    await player.open('long');
    player.setSleep(
      SleepTimer.after(DateTime.now().add(const Duration(seconds: 2))),
    );
    await _until(() => engine.volume < 0.2);
    await player.pause();
    expect(engine.volume, 1);
    await Future<void>.delayed(const Duration(seconds: 2));
    await player.play();
    expect(player.sleep, isNull);
    expect(player.playing, isTrue);
  });

  test('speed is kept per book without overwriting global default', () async {
    await player.open('long');
    await player.setSpeed(1.5);
    expect(engine.speed, 1.5);
    await player.open('other');
    expect(player.speed, 1.0);
    await player.setSpeed(1.25, saveAsDefault: true);
    expect(player.defaultSpeed, 1.25);
    await player.open('long');
    expect((player.speed, engine.speed), (1.5, 1.5));
    await player.setSpeed(9);
    expect(player.speed, 3);
    await player.resetBookSpeed();
    expect(player.speed, 1.25);
  });

  test('starts where another device stopped meanwhile', () async {
    server.mediaProgress.add(
      server.progress('long', time: 1500, lastUpdate: server.now),
    );
    await player.open('long');
    expect(engine.place, (1, 300.0));
  });

  test('follows another device while paused', () async {
    await player.open('long');
    await player.pause();
    await pushed();
    await library.applyEvent('user_item_progress_updated', {
      'data': server.progress('long', time: 800, lastUpdate: server.now + 5),
    });
    await _until(() => player.position.value == 800);
    expect(player.playing, isFalse);
  });
}

Future<void> _until(dynamic Function() done) async {
  final limit = DateTime.now().add(const Duration(seconds: 15));
  while (!(await done() as bool)) {
    if (DateTime.now().isAfter(limit)) fail('Timed out waiting');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
