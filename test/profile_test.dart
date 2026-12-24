import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/features/library/library_queries.dart';
import 'package:audiobooks/features/profile/profile_pictures.dart';
import 'package:audiobooks/features/profile/profile_queries.dart';
import 'package:audiobooks/sync/library_store.dart';
import 'package:audiobooks/sync/library_sync.dart';
import 'package:audiobooks/sync/planned_store.dart';
import 'package:audiobooks/sync/progress_store.dart';
import 'package:audiobooks/sync/progress_sync.dart';
import 'package:audiobooks/sync/stats_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_abs.dart' hide Json;

/// The smallest picture there is.
const _dot =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
    'WjR9awAAAABJRU5ErkJggg==';

void main() {
  late FakeAbs server;
  late AppDatabase db;
  late AbsClient client;
  late LibrarySync library;
  late ProgressSync sync;
  late StatsSync stats;
  late LibraryQueries queries;

  setUp(() async {
    server = await FakeAbs.start();
    for (final id in ['a', 'b', 'c', 'd']) {
      server.addBook(id, title: 'Book $id', duration: 1000);
    }
    db = AppDatabase.memory();
    client = AbsClient(
      baseUrl: server.url,
      tokens: Tokens(access: server.access, refresh: server.refreshToken),
      saveTokens: (_) async {},
    );
    library = LibrarySync(client, LibraryStore(db));
    sync = ProgressSync(client, ProgressStore(db));
    stats = StatsSync(client, db);
    queries = LibraryQueries(db);
    await library.syncAll();
  });

  tearDown(() async {
    await sync.dispose();
    await stats.dispose();
    library.dispose();
    client.close();
    await queries.close();
    await db.close();
    await server.stop();
  });

  Future<List<String>> here() => sync.planned.ids('lib1');
  Future<void> plan(String id, {int? at}) =>
      sync.editPlanned((s, now) => s.add('lib1', id, now, at: at));
  Future<void> unplan(String id) =>
      sync.editPlanned((s, now) => s.remove('lib1', id, now));

  group('planned', () {
    test('makes the playlist, orders it, and lets it go when empty', () async {
      await plan('a');
      await plan('b');
      await plan('c');
      expect(await sync.push(), isTrue);
      expect(server.planned, ['a', 'b', 'c']);
      expect(server.playlists.single['name'], plannedName);

      await sync.editPlanned((s, now) => s.move('lib1', 'c', 'a', now));
      expect(await sync.push(), isTrue);
      expect(server.planned, ['c', 'a', 'b']);
      await sync.editPlanned((s, now) => s.move('lib1', 'c', null, now));
      expect(await sync.push(), isTrue);
      expect(server.planned, ['a', 'b', 'c']);

      for (final id in ['a', 'b', 'c']) {
        await unplan(id);
      }
      expect(await sync.push(), isTrue);
      expect(server.playlists, isEmpty);
      await plan('d');
      expect(await sync.push(), isTrue);
      expect(server.planned, ['d']);
    });

    test('changes made offline join those of another device', () async {
      await plan('a');
      await plan('b');
      await sync.push();
      server.offline = true;
      await plan('c', at: 0);
      await unplan('a');
      expect(await sync.push(), isFalse);
      // Elsewhere: b removed, d added.
      server.setPlanned(['a', 'd']);
      server.offline = false;
      // A sync must not undo what is still to be sent.
      await library.refreshShelves('lib1');
      expect(await here(), ['c', 'b']);
      expect(await sync.push(), isTrue);
      expect(await here(), ['c', 'd']);
      expect(server.planned, ['c', 'd']);
    });

    test('takes over changes from elsewhere', () async {
      server.setPlanned(['b', 'a']);
      await library.refreshShelves('lib1');
      expect(await here(), ['b', 'a']);
      server.playlists.clear();
      await library.refreshShelves('lib1');
      expect(await here(), isEmpty);
    });

    test('a change during sending is sent as well', () async {
      await plan('a');
      await sync.push();
      final edits = <Future<void>>[];
      server.onPlaylist = () {
        server.onPlaylist = null;
        edits.add(unplan('b'));
      };
      await plan('b');
      await sync.push();
      await Future.wait(edits);
      expect(await sync.push(), isTrue);
      expect(await here(), ['a']);
      expect(server.planned, ['a']);
    });

    test('a book the server lost does not block the others', () async {
      await plan('a');
      server.items.remove('b');
      await plan('b');
      await plan('c');
      expect(await sync.push(), isTrue);
      expect(server.planned, ['a', 'c']);
      expect(await here(), ['a', 'c']);
    });

    test('a lost answer does no harm', () async {
      server.loseNextAnswer = true;
      await plan('a');
      await sync.push();
      expect(await sync.push(), isTrue);
      expect(server.planned, ['a']);
      expect(server.playlists, hasLength(1));
    });
  });

  group('profile pictures', () {
    late HttpServer web;
    late Directory folder;
    late AppDatabase otherDb;
    late String site;
    final made = <ProfilePictures>[];

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('pictures_test');
      otherDb = AppDatabase.memory();
      web = await HttpServer.bind('127.0.0.1', 0);
      site = 'http://127.0.0.1:${web.port}';
      web.listen((r) {
        r.response.add(base64Decode(_dot));
        unawaited(r.response.close());
      });
    });
    tearDown(() async {
      for (final p in made) {
        await p.idle;
        p.dispose();
      }
      made.clear();
      await web.close(force: true);
      await otherDb.close();
      await folder.delete(recursive: true);
    });

    ProfilePictures device(AppDatabase db, {required bool desktop}) {
      final pictures = ProfilePictures(
        client,
        ProgressStore(db),
        Directory('${folder.path}/$desktop'),
        desktop: desktop,
      );
      made.add(pictures);
      return pictures;
    }

    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 100 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(done(), isTrue);
    }

    const avatar = ProfilePicture.avatar, banner = ProfilePicture.banner;

    test('links from before go from the desktop to the phone', () async {
      await ProgressStore(db).saveSetting('profile_avatar_link', '$site/pc');
      final old = ProgressStore(otherDb);
      await old.saveSetting('profile_avatar_link', '$site/phone');
      await old.saveSetting('profile_banner_link', '$site/wide');
      // Even if the phone is the first to send its own.
      final phone = device(otherDb, desktop: false);
      await phone.sync();
      final desktop = device(db, desktop: true);
      await desktop.sync();
      await phone.sync();
      for (final p in [desktop, phone]) {
        expect(p.link(avatar), '$site/pc');
        expect(p.link(banner), '$site/wide');
        await until(() => p.file(avatar) != null && p.file(banner) != null);
      }
      expect(server.playlists, hasLength(1));
      expect(server.playlists.single['items'], isEmpty);
    });

    test('the latest change wins, also one made offline', () async {
      final desktop = device(db, desktop: true);
      final phone = device(otherDb, desktop: false);
      await desktop.sync();
      expect(server.playlists, isEmpty); // Nothing to keep yet.
      expect(await desktop.set(avatar, '$site/1'), isNull);
      await desktop.idle;
      await phone.sync();
      expect(phone.link(avatar), '$site/1');

      server.offline = true;
      expect(await phone.set(avatar, '$site/2'), isNull);
      expect(await phone.set(banner, '$site/b'), isNull);
      await phone.idle;
      server.offline = false;
      await phone.sync();
      await desktop.sync();
      expect(desktop.link(avatar), '$site/2');
      expect(desktop.link(banner), '$site/b');

      expect(await desktop.set(avatar, ''), isNull);
      await desktop.idle;
      await phone.sync();
      expect(phone.link(avatar), '');
      expect(phone.file(avatar), isNull);
      expect(phone.link(banner), '$site/b');
      expect(server.playlists, hasLength(1));
    });

    test('a picture set while others still arrive is kept', () async {
      final desktop = device(db, desktop: true);
      final phone = device(otherDb, desktop: false);
      for (var i = 0; i < 25; i++) {
        expect(await desktop.set(avatar, '$site/pc$i'), isNull);
        await desktop.idle;
        await phone.sync(); // Goes on getting the picture.
        expect(await phone.set(avatar, '$site/phone$i'), isNull);
        expect(phone.link(avatar), '$site/phone$i');
        expect(phone.file(avatar)!.existsSync(), isTrue);
        await phone.idle;
        await desktop.sync();
      }
    });

    test('text that is not ours does no harm', () async {
      final desktop = device(db, desktop: true);
      await desktop.set(avatar, '$site/1');
      await desktop.idle;
      for (final text in [
        'My list',
        '[1]',
        '{"avatar":{"link":"file:///c:/x","changed":99999999999999}}',
      ]) {
        server.playlists.single['description'] = text;
        await desktop.sync();
        expect(desktop.link(avatar), '$site/1');
        expect(server.playlists.single['description'], contains('$site/1'));
      }
    });
  });

  test('merging', () {
    expect(
      mergePlanned(
        base: ['a', 'b', 'c'],
        here: ['c', 'x', 'a'],
        there: ['y', 'a', 'b', 'c'],
      ),
      ['c', 'x', 'a', 'y'],
    );
  });

  test('streaks', () {
    final today = DateTime(2026, 3, 2);
    int streak(List<String> days) =>
        streakOf({for (final d in days) d: 60.0}, today);
    expect(streak([]), 0);
    expect(streak(['2026-03-02']), 1);
    expect(streak(['2026-03-01', '2026-02-28', '2026-02-27']), 3);
    expect(streak(['2026-03-02', '2026-02-28']), 1);
    expect(streak(['2026-02-28']), 0);
  });

  test('stats count listening the server does not have yet, once', () async {
    final now = DateTime.now();
    String day(int back) =>
        dayKey(DateTime(now.year, now.month, now.day - back));
    server.days.addAll({day(1): 600, day(2): 1200, day(9): 50});
    stats.visible = true;
    await stats.refresh();
    var s = await queries.stats(client.clock.now).first;
    expect((s.total, s.streak, s.completed), (1850, 2, 0));
    expect(s.week.map((d) => d.$2), [0, 0, 0, 0, 1200, 600, 0]);

    server.offline = true;
    final listening = Listening(
      itemId: 'a',
      mediaId: 'media-a',
      title: 'A',
      author: null,
      duration: 1000,
      startPosition: 0,
      startedAt: client.clock.now() + 1,
    )..listened = 300;
    await sync.store.savePosition(
      'a',
      995,
      duration: 1000,
      now: client.clock.now() + 1,
      listening: listening,
    );
    s = await queries.stats(client.clock.now).first;
    expect((s.total, s.streak, s.completed), (2150, 3, 1));
    expect(s.week.last.$2, 300);
    expect(s.overdue, isFalse);
    final late = await queries
        .stats(
          () => client.clock.now() + const Duration(hours: 25).inMilliseconds,
        )
        .first;
    expect(late.overdue, isTrue);

    // Sent, and then counted by the server: still the same.
    server.offline = false;
    expect(await sync.push(), isTrue);
    s = await queries.stats(client.clock.now).first;
    expect(s.total, 2150);
    final again = StatsSync(client, db)..visible = true;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await again.refresh();
    await again.dispose();
    s = await queries.stats(client.clock.now).first;
    expect((s.total, s.streak), (2150, 3));
  });

  test('shelves, search, sorting, notes and export', () async {
    server.mediaProgress.addAll([
      server.progress('a', time: 900, lastUpdate: 5000),
      server.progress('b', time: 100, lastUpdate: 9000),
      server.progress('c', finished: true, lastUpdate: 7000),
      server.progress('d', finished: true, lastUpdate: 8000),
    ]);
    await library.syncAll();
    List<String> ids(List<ShelfBook> books) => [for (final b in books) b.id];
    final current = await queries.shelf(PersonalShelf.current).first;
    expect(ids(current), ['b', 'a']);
    expect(ids(arrange(current, '', ShelfSort.leastLeft)), ['a', 'b']);
    expect(ids(arrange(current, 'nar  BOO', ShelfSort.recent)), ['b', 'a']);
    expect(arrange(current, 'ook', ShelfSort.recent), isEmpty);

    final notes = NotesStore(db);
    await notes.save('c', rating: 4, note: ' Said "hi", twice ');
    await notes.save('d', rating: 2);
    var done = await queries.shelf(PersonalShelf.completed).first;
    expect(ids(done), ['d', 'c']);
    expect(ids(arrange(done, '', ShelfSort.rating)), ['c', 'd']);
    expect(notesCsv(done).split('\r\n'), hasLength(3));
    expect(notesCsv(done), contains('"4","Said ""hi"", twice"'));
    await notes.save('d');
    done = await queries.shelf(PersonalShelf.completed).first;
    expect(done.first.rating, isNull);
    // A crawl must not touch them.
    await library.syncAll(full: true);
    expect(
      (await queries.shelf(PersonalShelf.completed).first).last.note,
      'Said "hi", twice',
    );
  });

  test('recently added comes from all libraries, newest first', () async {
    server.libraries.add({
      'id': 'lib2',
      'name': 'More',
      'mediaType': 'book',
      'displayOrder': 2,
    });
    server
      ..addBook('new', title: 'New', library: 'lib2', addedAt: 9000)
      ..addBook('old', title: 'Old', library: 'lib2', addedAt: 10);
    await library.syncAll();
    final books = await queries.recentlyAdded(3).first;
    expect(books.map((b) => b.id), ['new', 'd', 'c']);
  });
}
