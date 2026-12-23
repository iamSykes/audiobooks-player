import 'dart:io';
import 'dart:typed_data';

import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/covers.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/downloads/download_manager.dart';
import 'package:audiobooks/playback/book_player.dart';
import 'package:audiobooks/sync/library_store.dart';
import 'package:audiobooks/sync/library_sync.dart';
import 'package:audiobooks/sync/progress_store.dart';
import 'package:audiobooks/sync/progress_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'support/fake_abs.dart' hide Json;
import 'support/fake_engine.dart';

void main() {
  late FakeAbs server;
  late Directory folder;
  late AppDatabase db;
  late AbsClient client;
  late LibrarySync library;
  late DownloadManager downloads;
  late BookPlayer player;
  late ProgressSync sync;
  late FakeEngine engine;
  late CoverStore covers;

  DownloadManager manager() => DownloadManager(
    db: db,
    client: client,
    ensureDetails: library.ensureDetails,
    folder: Directory('${folder.path}/downloads'),
    fetchCover: (item) => covers.get(item.id, item.updatedAt),
    releaseFiles: (id) => player.releaseFiles(id),
  );

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('download test');
    server = await FakeAbs.start();
    File bytes(String name, int size) => File('${folder.path}/$name')
      ..writeAsBytesSync(
        Uint8List.fromList([for (var i = 0; i < size; i++) i * 7 % 251]),
      );
    server
      ..addBook('book', title: 'Book', duration: 300)
      ..addBook('other', title: 'Other', duration: 100)
      ..audio['book'] = [
        (bytes('one.MP3', 3000000), 200),
        (bytes('two.m4b', 1500000), 100),
      ]
      ..audio['other'] = [(bytes('three.mp3', 1000), 100)];
    db = AppDatabase.memory();
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access, refresh: server.refreshToken),
      saveTokens: (_) async {},
    );
    library = LibrarySync(client, LibraryStore(db));
    await library.syncAll();
    sync = ProgressSync(client, ProgressStore(db));
    engine = FakeEngine();
    covers = CoverStore(server.url, Directory('${folder.path}/covers'));
    player = BookPlayer(
      db: db,
      client: client,
      sync: sync,
      ensureDetails: library.ensureDetails,
      createEngine: () => engine,
      localBook: (id) => downloads.local(id),
    );
    downloads = manager();
    await downloads.start();
  });

  tearDown(() async {
    await downloads.dispose();
    await player.shutDown();
    await covers.close();
    await sync.dispose();
    library.dispose();
    client.close();
    await db.close();
    await server.stop();
    await folder.delete(recursive: true);
  });

  Future<DownloadRow?> row([String id = 'book']) => (db.select(
    db.download,
  )..where((d) => d.itemId.equals(id))).getSingleOrNull();
  Future<void> reaches(String status, [String id = 'book']) =>
      _until(() async => (await row(id))?.status == status);
  int requests(String item) =>
      server.requests.where((r) => r.contains('$item/file')).length;

  /// Every byte must be the same as on the server.
  Future<void> expectWhole() async {
    final local = (await downloads.local('book'))!;
    for (final (i, (file, _)) in server.audio['book']!.indexed) {
      expect(
        await File.fromUri(local.tracks[i].uri).readAsBytes(),
        await file.readAsBytes(),
      );
    }
  }

  test('saves a book and plays it without the server', () async {
    expect(await downloads.add('book'), isNull);
    await reaches('complete');
    await expectWhole();
    expect((await row())!.totalBytes, 4500000);
    expect(downloads.active.value, isNull);

    server.offline = true;
    await player.open('book', at: 250);
    expect(player.error, isNull);
    expect((engine.place, engine.playing), ((1, 50.0), true));
    expect(engine.tracks.every((t) => t.uri.isScheme('file')), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await player.pause();
    server.offline = false;
    expect(await sync.push(), isTrue);
    expect(server.sessions.values.single['playMethod'], 3);
  });

  test('pausing in the moment it starts wins', () async {
    final adding = downloads.add('book');
    await _until(() async => await row() != null);
    await downloads.pause('book');
    await adding;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect((await row())!.status, 'paused');
    expect(downloads.active.value, isNull);
    await downloads.resume('book');
    await reaches('complete');
    await expectWhole();
  });

  test('covers: kept with the download, and never a step back', () async {
    await downloads.add('book');
    await reaches('complete');
    final item = await (db.select(
      db.item,
    )..where((i) => i.id.equals('book'))).getSingle();
    await _until(
      () =>
          File('${folder.path}/covers/book/${item.updatedAt}.img').existsSync(),
    );
    final newer = await covers.get('book', item.updatedAt + 1);
    final old = await covers.get('book', item.updatedAt);
    expect(p.basename(old!.path), p.basename(newer!.path));
    await covers.clear(keep: {'book'});
    expect(newer.existsSync(), isTrue);
    expect(await covers.size(), greaterThan(0));
    await covers.clear(keep: {});
    expect(await covers.size(), 0);
  });

  test('goes on where the connection broke off', () async {
    server.cutAfter = 1000000;
    await downloads.add('book');
    await _until(() => downloads.active.value?.waiting ?? false);
    downloads.retryNow();
    await reaches('complete');
    await expectWhole();
    expect(server.ranges, contains(greaterThan(0)));
  });

  test('pauses, survives a restart, and goes on', () async {
    server.cutAfter = 1000000;
    await downloads.add('book');
    await _until(() => downloads.active.value?.waiting ?? false);
    await downloads.pause('book');
    await _until(() => downloads.active.value == null);
    final before = requests('book');
    await downloads.dispose();
    downloads = manager();
    await downloads.start();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect((await row())!.status, 'paused');
    expect(requests('book'), before);
    await downloads.resume('book');
    await reaches('complete');
    await expectWhole();
    expect(server.ranges, contains(greaterThan(0)));
  });

  test('closing the app in the middle goes on at the next start', () async {
    server.cutAfter = 1000000;
    await downloads.add('book');
    await _until(() => downloads.active.value?.waiting ?? false);
    await downloads.dispose();
    downloads = manager();
    await downloads.start();
    await reaches('complete');
    await expectWhole();
  });

  test('starts a file over if it changed on the server', () async {
    server.cutAfter = 1000000;
    await downloads.add('book');
    await _until(() => downloads.active.value?.waiting ?? false);
    server.audio['book']!.first.$1.writeAsBytesSync(Uint8List(2000000));
    downloads.retryNow();
    await _until(() async {
      downloads.retryNow();
      return (await row())!.status == 'complete';
    });
    await expectWhole();
  });

  test('renews the sign-in when needed', () async {
    server.expireAccess();
    await downloads.add('book');
    await reaches('complete');
    expect(server.count('POST /auth/refresh'), 1);
    await expectWhole();
  });

  test('one that cannot work does not hold up the next', () async {
    server.mayDownload = false;
    await downloads.add('book');
    await reaches('failed');
    expect((await row())!.lastError, contains("doesn't have access"));
    server.mayDownload = true;
    await downloads.add('other');
    await reaches('complete', 'other');
    await downloads.add('book');
    await reaches('complete');
  });

  test('deleting removes the files, even while downloading', () async {
    server.cutAfter = 1000000;
    await downloads.add('book');
    await _until(() => downloads.active.value?.waiting ?? false);
    await downloads.remove('book');
    expect(await row(), isNull);
    expect(await db.select(db.downloadFile).get(), isEmpty);
    expect(Directory('${folder.path}/downloads/book').existsSync(), isFalse);
    await downloads.add('other');
    await reaches('complete', 'other');
  });

  test('deleting the book being played goes on as a stream', () async {
    await downloads.add('book');
    await reaches('complete');
    await player.open('book', at: 100);
    await downloads.remove('book');
    expect((engine.stopped, engine.playing), (1, true));
    expect(engine.tracks.first.uri.isScheme('http'), isTrue);
    expect(engine.place, (0, 100.0));
  });

  test('missing files are noticed and fetched again', () async {
    await downloads.add('book');
    await reaches('complete');
    final local = (await downloads.local('book'))!;
    await File.fromUri(local.tracks[1].uri).delete();
    await player.open('book');
    expect(engine.tracks.first.uri.isScheme('http'), isTrue);
    expect((await row())!.status, 'failed');
    final before = requests('book');
    await downloads.add('book');
    await reaches('complete');
    expect(requests('book'), before + 1);
    await expectWhole();
  });

  test('a download outlives the book on the server', () async {
    await downloads.add('book');
    await reaches('complete');
    server.libraries.removeWhere((l) => l['id'] == 'lib1');
    await library.syncAll();
    expect(await db.select(db.item).get(), isEmpty);
    await player.open('book');
    expect(player.book?.item.title, 'Book');
    expect(player.book?.chapters, hasLength(3));
    expect(engine.playing, isTrue);
  });

  test('deletes finished books only when it is safe', () async {
    await downloads.add('book');
    await downloads.add('other');
    await reaches('complete');
    await reaches('complete', 'other');
    await downloads.setKeep('other', keep: true);
    await downloads.deleteFinished();
    expect(await row(), isNotNull, reason: 'not finished');

    await Future<void>.delayed(const Duration(milliseconds: 20));
    server.offline = true;
    await sync.setFinished('book', finished: true);
    await sync.setFinished('other', finished: true);
    await sync.push();
    await downloads.deleteFinished();
    expect(await row(), isNotNull, reason: 'the server does not know yet');

    server.offline = false;
    expect(await sync.push(), isTrue);
    await downloads.deleteFinished(except: 'book');
    expect(await row(), isNotNull, reason: 'still in the player');
    await downloads.deleteFinished();
    expect(await row(), isNull);
    expect(await row('other'), isNotNull, reason: 'to be kept');

    // Downloaded again after finishing it: to listen again.
    await downloads.add('book');
    await reaches('complete');
    await downloads.deleteFinished();
    expect(await row(), isNotNull);
  });

  test('leftover folders are cleared at the start', () async {
    final left = Directory(p.join(folder.path, 'downloads', 'gone'));
    await left.create(recursive: true);
    await File(p.join(left.path, '001.mp3')).writeAsString('x');
    await downloads.dispose();
    downloads = manager();
    await downloads.start();
    expect(left.existsSync(), isFalse);
  });
}

Future<void> _until(dynamic Function() done) async {
  final limit = DateTime.now().add(const Duration(seconds: 15));
  while (!(await done() as bool)) {
    if (DateTime.now().isAfter(limit)) fail('Timed out waiting');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
