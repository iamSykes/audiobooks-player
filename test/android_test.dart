import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audiobooks/core/android.dart';
import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/downloads/download_manager.dart';
import 'package:audiobooks/downloads/download_notice.dart';
import 'package:audiobooks/playback/android_media.dart';
import 'package:audiobooks/features/library/library_queries.dart';
import 'package:audiobooks/playback/book_player.dart';
import 'package:audiobooks/playback/car_library.dart';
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
  late AndroidMedia media;
  late LibraryQueries queries;
  late CarLibrary car;
  var online = true, expired = false;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The binding blocks connections, and the test server needs them.
    HttpOverrides.global = null;
  });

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
      ..audio['long'] = [
        (File('1'), 1200),
        (File('2'), 800),
        (File('3'), 1000),
      ];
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
      isOnline: () => online,
    );
    online = true;
    expired = false;
    queries = LibraryQueries(db);
    car = CarLibrary(
      queries,
      (id, version) async => File('account/covers/$id/$version.img'),
    );
    media = AndroidMedia()
      ..attach(
        player,
        (_) async => File('cover.jpg'),
        car: car,
        signInExpired: () => expired,
      );
  });

  tearDown(() async {
    media.detach(player);
    await queries.close();
    await player.shutDown();
    await sync.dispose();
    library.dispose();
    client.close();
    await db.close();
    await server.stop();
  });

  PlaybackState state() => media.playbackState.value;

  test('the lock screen shows and moves within the chapter', () async {
    expect(state().processingState, AudioProcessingState.idle);
    await player.open('long');
    engine.at(1, 100);
    final chapter = player.book!.chapters[player.chapter];
    expect(chapter.startS, greaterThan(0));
    expect(media.mediaItem.value!.title, 'Long');
    expect(media.mediaItem.value!.artist, startsWith(chapter.title));
    expect(
      media.mediaItem.value!.duration!.inSeconds,
      (chapter.endS - chapter.startS).round(),
    );
    expect(state().playing, isTrue);
    expect(state().updatePosition.inSeconds, (1300 - chapter.startS).round());

    await media.seek(const Duration(seconds: 7));
    expect(player.position.value, chapter.startS + 7);
    expect(state().updatePosition.inSeconds, 7);
  });

  test('buttons skip, and never lose the chapter', () async {
    await player.open('long');
    await player.seek(500);
    await media.skipToNext();
    expect(player.position.value, 530);
    await media.skipToPrevious();
    expect(player.position.value, 515);
    await media.customAction('ahead');
    await media.customAction('back');
    expect(player.position.value, 530);
    await media.pause();
    expect((player.playing, state().playing), (false, false));
    await media.play();
    expect((player.playing, state().playing), (true, true));
  });

  test('goes on after a call, but not after another player', () async {
    await player.open('long');
    media.interrupted(passing: true);
    expect(player.playing, isFalse);
    media.interruptionEnded();
    expect(player.playing, isTrue);
    await _until(() => engine.playing);

    media.interrupted(passing: false);
    media.interruptionEnded();
    expect(player.playing, isFalse);
  });

  test('pausing by hand during a call stays paused', () async {
    await player.open('long');
    media.interrupted(passing: true);
    await media.pause();
    media.interruptionEnded();
    expect(player.playing, isFalse);
  });

  test('swiping the app away keeps only a playing book', () async {
    await player.open('long');
    await media.onTaskRemoved();
    expect(player.playing, isTrue);
    await player.pause();
    await media.onTaskRemoved();
    expect(state().processingState, AudioProcessingState.idle);
  });

  test('another account starts empty', () async {
    await player.open('long');
    await player.pause();
    media.detach(player);
    expect(media.mediaItem.value, isNull);
    expect(state().processingState, AudioProcessingState.idle);
    await media.play();
    expect(player.playing, isFalse);
  });

  Future<void> moreBooks() async {
    server
      ..addBook('dune', title: 'Dune', author: 'Frank Herbert', duration: 900)
      ..addBook('dune2', title: 'Dune Messiah', author: 'Frank Herbert')
      ..addBook('emma', title: 'Emma', author: 'Jane Austen')
      ..audio['dune'] = [(File('1'), 900)];
    await library.syncAll();
  }

  test('the car lists started and downloaded books', () async {
    await moreBooks();
    final tabs = await media.getChildren(AudioService.browsableRootId);
    expect(tabs.map((t) => (t.title, t.playable)), [
      ('Currently listening', false),
      ('Downloaded', false),
      ('Planned to listen', false),
      ('Recently added', false),
    ]);
    expect(await media.getChildren(CarLibrary.listening), isEmpty);
    final told = <Object>[];
    final sub = media
        .subscribeToChildren(CarLibrary.listening)
        .listen(told.add);
    addTearDown(sub.cancel);
    await Future<void>.delayed(const Duration(milliseconds: 300));

    await player.open('long');
    await player.seek(1500);
    await _until(() => told.isNotEmpty);
    final book = (await media.getChildren(CarLibrary.listening)).single;
    expect((book.id, book.title, book.playable), ('long', 'Long', true));
    expect('${book.artUri}', startsWith('content://dev.audiobooks.audiobooks'));
    expect('${book.artUri}', matches(r'/account/covers/long/\d+\.img$'));
    expect(
      book.extras!['androidx.media.MediaItem.Extras.COMPLETION_PERCENTAGE'],
      0.5,
    );
    expect(await media.getChildren(CarLibrary.downloaded), isEmpty);
  });

  test('the car plays what is chosen or asked for', () async {
    await moreBooks();
    await media.playFromMediaId('long');
    expect((player.book!.item.id, player.playing), ('long', true));
    for (final spoken in ['Dune', 'the audiobook Dune by Frank Herbert']) {
      await player.dismiss();
      await media.playFromSearch(spoken);
      expect((player.book?.item.id, player.playing), ('dune', true));
    }
    expect((await media.search('herbert')).map((b) => b.id).toSet(), {
      'dune',
      'dune2',
    });

    await media.pause();
    await media.playFromSearch('something unknown');
    expect(player.playing, isFalse);
    expect(state().errorMessage, contains('something unknown'));
    await media.playFromSearch('');
    expect((player.book!.item.id, player.playing), ('dune', true));
    expect(state().errorMessage, isNull);
    // A book that is not found does not stop the one that is playing.
    await media.playFromSearch('also unknown');
    expect((player.book!.item.id, player.playing), ('dune', true));
    expect(state().errorMessage, contains('also unknown'));
  });

  test('play goes on with the last book, even without one loaded', () async {
    await player.open('long');
    await player.seek(700);
    await player.dismiss();
    await media.play();
    expect((player.book?.item.id, player.playing), ('long', true));
    expect(player.position.value, 700);
  });

  test('the speed button goes round and shows the speed', () async {
    await player.open('long');
    String icon() => state().controls.last.androidIcon;
    expect(icon(), 'drawable/ic_speed_100');
    await media.customAction('speed');
    expect((player.speed, icon()), (1.25, 'drawable/ic_speed_125'));
    await player.setSpeed(1.35);
    expect(icon(), 'drawable/ic_speed');
    await media.customAction('speed');
    expect(player.speed, 1.5);
    await player.setSpeed(3);
    await media.customAction('speed');
    expect(player.speed, 1);
  });

  test('the car says why nothing plays', () async {
    final fresh = AndroidMedia();
    final asked = fresh.getChildren(AudioService.browsableRootId);
    fresh.started();
    expect(await asked, isEmpty);
    expect(fresh.playbackState.value.errorMessage, contains('sign in'));

    await moreBooks();
    online = false;
    // It has no audio at all. The driver hears about it at the first try.
    await player.open('emma');
    await _until(() => state().errorMessage != null);
    expect(state().errorMessage, contains('Connect to the internet'));
    expect(player.playing, isTrue, reason: 'still trying');
    expired = true;
    await player.setSpeed(1.25);
    expect(state().errorMessage, contains('sign in again'));
  });

  test('a download is announced, updated and ended', () async {
    final calls = <(String, Object?)>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(androidBackground, (call) async {
      calls.add((call.method, (call.arguments as Map?)?['percent']));
      return null;
    });
    final downloads = DownloadManager(
      db: db,
      client: client,
      ensureDetails: library.ensureDetails,
      folder: Directory('unused'),
    );
    final notice = DownloadNotice(downloads);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(androidBackground, null);
      await downloads.dispose();
    });

    downloads.active.value = const ActiveDownload('long', 10, 100);
    await _until(() => calls.length == 2);
    // Too soon after the last one to be worth telling.
    downloads.active.value = const ActiveDownload('long', 11, 100);
    downloads.active.value = const ActiveDownload(
      'long',
      11,
      100,
      waiting: true,
    );
    await _until(() => calls.length == 3);
    // The short gap between two books does not end it.
    downloads.active.value = null;
    downloads.active.value = const ActiveDownload('long', 50, 100);
    await _until(() => calls.length == 4);
    notice.dispose();
    await _until(() => calls.length == 5);
    expect(calls, [
      ('askForNotifications', null),
      ('downloading', 10),
      ('downloading', -1),
      ('downloading', 50),
      ('downloaded', null),
    ]);
  });
}

Future<void> _until(bool Function() done) async {
  final limit = DateTime.now().add(const Duration(seconds: 10));
  while (!done()) {
    if (DateTime.now().isAfter(limit)) fail('took too long');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
