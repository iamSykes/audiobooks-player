import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:audiobooks/app.dart';
import 'package:audiobooks/core/account.dart';
import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/db/database.dart';
import 'package:audiobooks/core/session.dart';
import 'package:audiobooks/features/profile/profile_pictures.dart';
import 'package:audiobooks/features/profile/profile_screen.dart';
import 'package:audiobooks/features/settings/settings_screen.dart';
import 'package:audiobooks/core/update/update_source.dart';
import 'package:audiobooks/core/update/updater.dart';
import 'package:audiobooks/features/trending/audible_charts.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_abs.dart';
import 'support/fake_audible.dart';
import 'support/fake_engine.dart';
import 'support/sample_library.dart';

class MemoryTokens implements TokenStore {
  final values = <String, Tokens>{};
  @override
  Future<Tokens?> read(String id) async => values[id];
  @override
  Future<void> write(String id, Tokens t) async => values[id] = t;
  @override
  Future<void> delete(String id) async => values.remove(id);
}

/// Set SCREENSHOTS to a folder to save pictures of each screen there.
final _pictures = Platform.environment['SCREENSHOTS'];

void main() {
  late FakeAbs server;
  late Directory folder;
  late MemoryTokens tokens;
  UpdatePlatform? updates;
  AudibleCharts? charts;
  late FakeEngine engine;
  final boundary = GlobalKey();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null; // Allow real requests to the fake server.
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final Map<String, dynamic> family in manifest.cast()) {
      final loader = FontLoader(family['family'] as String);
      for (final Map<String, dynamic> f in (family['fonts'] as List).cast()) {
        loader.addFont(rootBundle.load(f['asset'] as String));
      }
      await loader.load();
    }
  });

  Future<void> settle(WidgetTester tester, {Finder? until}) async {
    for (var i = 0; i < 200; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (until == null ? i >= 10 : until.evaluate().isNotEmpty) break;
    }
    if (until != null) expect(until, findsWidgets);
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Waits for the planned books to arrive at the server in this order.
  Future<void> onServer(WidgetTester tester, List<String> planned) async {
    for (var i = 0; i < 20 && '${server.planned}' != '$planned'; i++) {
      await settle(tester);
    }
    expect(server.planned, planned);
    await settle(tester);
  }

  Future<void> picture(WidgetTester tester, String name) async {
    if (_pictures == null) return;
    await settle(tester);
    // Decoded images only appear on a later frame.
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        // An image that started loading outside may never report back here.
        await precacheImage(
          (e.widget as Image).image,
          e,
        ).timeout(const Duration(seconds: 1), onTimeout: () {});
      }
    });
    await tester.pump();
    await tester.runAsync(() async {
      final box =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$_pictures/$name.png')
          .writeAsBytes(png!.buffer.asUint8List());
    });
  }

  Future<void> open(
    WidgetTester tester,
    Size size, {
    AppState state = const AppState(),
    Tokens? saved,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(
            Services(
              directory: folder,
              tokens: tokens,
              createEngine: () => engine,
              // A background isolate cannot be used in widget tests.
              openDatabase: (_) => AppDatabase.memory(),
            ),
          ),
          initialStateProvider.overrideWithValue((state: state, tokens: saved)),
          updatePlatformProvider.overrideWithValue(updates),
          // Tests never contact the real Audible.
          audibleChartsProvider.overrideWith((_) => charts!),
          exportFolderProvider.overrideWithValue(() async => folder),
        ],
        child: RepaintBoundary(key: boundary, child: const AudiobooksApp()),
      ),
    );
    await tester.pump();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(AudiobooksApp)));

  /// Drift and the socket hold timers, so shut the session down properly.
  Future<void> close(WidgetTester tester) async {
    final session = container(tester).read(sessionProvider);
    await tester.pumpWidget(const SizedBox());
    var done = session == null;
    session?.dispose().whenComplete(() => done = true);
    for (var i = 0; i < 100 && !done; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done, isTrue, reason: 'the session should shut down');
    await tester.pump(const Duration(seconds: 5));
  }

  void appTest(
    String name,
    Future<void> Function(WidgetTester) body, {
    TargetPlatform platform = TargetPlatform.windows,
  }) => testWidgets(name, variant: TargetPlatformVariant.only(platform), (
    tester,
  ) async {
    await tester.runAsync(() async {
      server = await FakeAbs.start();
      fillSampleLibrary(server);
      folder = await Directory.systemTemp.createTemp('audiobooks_test');
    });
    tokens = MemoryTokens();
    engine = FakeEngine();
    await body(tester);
    await close(tester);
    await tester.runAsync(server.stop);
    // Windows refuses while a cover is still open, and reading it only goes
    // on with a pump.
    for (var gone = false, tries = 0; !gone; tries++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() async {
        try {
          await folder.delete(recursive: true);
          gone = true;
        } on FileSystemException {
          if (tries == 50) rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      });
    }
    // Requests cut off by this still have to finish failing.
    await tester.pump(const Duration(seconds: 1));
  });

  Future<void> signIn(WidgetTester tester, {bool stayHome = false}) async {
    await tester.enterText(
      find.byKey(const Key('address')),
      server.url.authority,
    );
    await tester.tap(find.text('Continue'));
    await settle(tester, until: find.byKey(const Key('username')));
    await tester.enterText(find.byKey(const Key('username')), FakeAbs.username);
    await tester.enterText(find.byKey(const Key('password')), FakeAbs.password);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester, until: find.text('Currently listening'));
    if (stayHome) return;
    // The sidebar item, or the tab on a phone.
    final side = find.bySemanticsLabel('Library');
    await tester.tap(
      side.evaluate().isEmpty ? find.text('Library').last : side.first,
    );
    await settle(tester, until: find.text('Dune'));
  }

  appTest('sign in, browse, search, open a book and sign out', (tester) async {
    await open(tester, const Size(1280, 800));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Enter your server address.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('address')),
      server.url.authority,
    );
    await tester.tap(find.text('Continue'));
    await settle(tester, until: find.byKey(const Key('username')));
    expect(find.textContaining('not encrypted'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('username')), 'test');
    await tester.enterText(find.byKey(const Key('password')), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester, until: find.text('Wrong username or password.'));
    await picture(tester, 'desktop-sign-in');

    await tester.enterText(find.byKey(const Key('password')), FakeAbs.password);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await settle(tester, until: find.text('Currently listening'));
    await tester.tap(find.bySemanticsLabel('Library').first);
    await settle(tester, until: find.text('Dune'));
    expect(tokens.values, hasLength(1));
    final saved = File('${folder.path}/app.json').readAsStringSync();
    expect(saved, isNot(contains('access-')));
    expect(saved, isNot(contains(FakeAbs.password)));
    await settle(tester, until: find.byType(Image));
    await picture(tester, 'desktop-library');

    await tester.enterText(find.byKey(const Key('search')), 'herb');
    await settle(tester);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('The Hobbit'), findsNothing);
    await tester.enterText(find.byKey(const Key('search')), 'qqq');
    await settle(tester, until: find.textContaining('Nothing found'));
    await tester.tap(find.text('Genre'));
    await settle(tester, until: find.text('Science Fiction'));
    await picture(tester, 'desktop-genres');
    await tester.enterText(find.byKey(const Key('genreSearch')), 'fan');
    await tester.pump();
    expect(find.text('Science Fiction'), findsNothing);
    await tester.tap(find.text('Fantasy'));
    await settle(tester);
    await tester.tap(find.text('Fantasy'));
    await settle(tester, until: find.text('All genres'));
    await tester.tap(find.text('All genres'));
    await settle(tester);
    await tester.tap(find.byTooltip('Clear search'));
    await settle(tester, until: find.text('Dune'));

    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.textContaining('chapters'));
    await picture(tester, 'desktop-book');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    await tester.tap(find.bySemanticsLabel('Settings').first);
    await settle(tester, until: find.text('Server & Sync'));
    await tester.tap(find.text('Server & Sync'));
    await settle(tester, until: find.text('Connected'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await picture(tester, 'desktop-settings');
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(tester);
    await tester.tap(find.text('Sign out'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await settle(tester, until: find.text('Connect to your library'));
    expect(tokens.values, isEmpty);
    expect(server.count('POST /logout'), 1);
  });

  appTest('offers an update from GitHub', (tester) async {
    File? installed;
    var list = '';
    final web = (await tester.runAsync(() => HttpServer.bind('127.0.0.1', 0)))!;
    addTearDown(() => web.close(force: true));
    web.listen((r) {
      r.response.write(r.uri.path == '/latest.json' ? list : 'new');
      unawaited(r.response.close());
    });
    updates = UpdatePlatform(
      name: 'windows',
      build: 4,
      install: (f) async => installed = f,
      source: UpdateSource('http://127.0.0.1:${web.port}'),
    );
    addTearDown(() => updates = null);
    void publish(int build) => list = jsonEncode({
      'windows': {
        'version': '0.2.0',
        'build': build,
        'file': 'a.zip',
        'sha256': '${sha256.convert(utf8.encode('new'))}',
        'size': 3,
      },
    });

    publish(4);
    await open(tester, const Size(1280, 1100));
    await signIn(tester);
    await tester.tap(find.bySemanticsLabel('Settings').first);
    await settle(tester, until: find.text('You have the latest version.'));
    publish(5);
    await tester.tap(find.text('Check for updates'));
    await settle(
      tester,
      until: find.textContaining('0.2.0 (build 5) is ready'),
    );
    expect(find.text('Updates come from GitHub.'), findsNothing);
    expect(find.textContaining('GitHub'), findsNothing);
    expect(find.textContaining('source'), findsNothing);
    await picture(tester, 'desktop-update');
    await tester.tap(find.text('Update and restart'));
    for (var i = 0; i < 10 && installed == null; i++) {
      await settle(tester);
    }
    expect(installed, isNotNull);
  });

  appTest('phone layout, dark, with large text', (tester) async {
    await open(
      tester,
      const Size(400, 860),
      state: const AppState(theme: 'dark'),
    );
    await signIn(tester);
    await picture(tester, 'phone-library-dark');
    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.byTooltip('More options'));
    await picture(tester, 'phone-book-dark');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await settle(tester, until: find.textContaining('chapters'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    // Any overflow is reported as a test failure.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    await picture(tester, 'phone-library-large-text');
  }, platform: TargetPlatform.android);

  appTest('plays a book, with mouse and keyboard', (tester) async {
    server.audio['dune'] = [(File('one.mp3'), 40000), (File('b.mp3'), 35600)];
    await open(tester, const Size(1280, 800));
    await signIn(tester);
    final player = container(tester).read(sessionProvider)!.player;
    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.text('Resume'));
    await tester.tap(find.text('Resume'));
    await settle(tester, until: find.text('Pause'));
    await settle(tester);
    expect(engine.playing, isTrue);
    expect(engine.place, (0, 21000.0));
    await picture(tester, 'desktop-book-playing');

    await tester.tap(find.bySemanticsLabel('Open player, Dune'));
    await settle(tester, until: find.byTooltip('Close player'));
    await picture(tester, 'desktop-player');
    // Wide windows open with the collapsible chapters/bookmarks side panel.
    final tabs = find.text('Bookmarks');
    bool seen() => tabs.hitTestable().evaluate().isNotEmpty;
    expect(seen(), isTrue);
    await tester.tap(find.byTooltip('Hide chapters panel'));
    await settle(tester);
    expect(seen(), isFalse);
    final mouse = TestPointer(1, ui.PointerDeviceKind.mouse)
      ..hover(const Offset(400, 400));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 500)));
    await settle(tester);
    expect(seen(), isTrue);
    await picture(tester, 'desktop-player-scrolled');
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -500)));
    await settle(tester);
    expect(seen(), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle(tester);
    expect(player.position.value, 21060);
    await tester.sendKeyEvent(LogicalKeyboardKey.bracketRight);
    await settle(tester);
    expect(player.speed, 1.05);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await settle(tester);
    expect(player.playing, isFalse);
    expect(server.progressOf('dune')!['currentTime'], 21060);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(tester);
    await tester.tap(find.byTooltip('Chapters and bookmarks'));
    await settle(tester);
    expect(find.text('Chapter 12').hitTestable(), findsWidgets);
    await picture(tester, 'desktop-player-chapters');
    await tester.tap(tabs.hitTestable());
    await settle(tester, until: find.textContaining('5:51:00'));
    expect(server.bookmarks.single['time'], 21060);
    await tester.tap(find.text('History').hitTestable());
    await settle(tester);
    await tester.tap(find.text('Queue').hitTestable());
    await settle(tester);
    await tester.tap(find.text('Chapters').hitTestable());
    await settle(tester, until: find.text('Chapter 13'));
    await tester.tap(tabs.hitTestable());
    await settle(tester, until: find.textContaining('5:51:00'));
    await tester.tap(find.text('Chapters').hitTestable());
    await settle(tester, until: find.text('Chapter 13'));
    await tester.tap(find.text('Chapter 13').last);
    await settle(tester, until: find.textContaining('Back to'));
    expect(player.chapter, 12);
    await tester.tap(find.textContaining('Back to'));
    await settle(tester);
    expect(player.position.value, 21060);

    await tester.tap(find.byTooltip('Speed').first);
    await settle(tester, until: find.text('Done'));
    await picture(tester, 'desktop-speed');
    await tester.tap(find.text('1.5x'));
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(player.speed, 1.5);

    // Someone listened further elsewhere, and later than here.
    server.offline = true;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle(tester);
    server
      ..progressOf('dune')!
          .addAll({'currentTime': 30000.0, 'lastUpdate': server.now + 600000})
      ..offline = false;
    unawaited(container(tester).read(sessionProvider)!.progress.push());
    await settle(tester, until: find.textContaining('You were at 5:51:30'));
    expect(player.position.value, 30000);
    await picture(tester, 'desktop-other-device');
    await tester.tap(find.text('Go back').first);
    await settle(tester);
    expect(player.position.value, 21090);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(find.byTooltip('Close player'), findsNothing);
    // Typing a space in the search field must not start playback.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('search')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await settle(tester);
    expect(player.playing, isFalse);
    await picture(tester, 'desktop-library-player');
  });

  appTest('home and profile', (tester) async {
    final now = DateTime.now();
    for (final (back, minutes) in [48, 95, 72, 0, 61, 55, 40].indexed) {
      final d = DateTime(now.year, now.month, now.day - 6 + back);
      server.days['$d'.substring(0, 10)] = minutes * 60;
    }
    server.days['2020-01-01'] = 1480000;
    server.audio['circe'] = [(File('${folder.path}/none.mp3'), 43200)];
    server.setPlanned(['hobbit', 'martian', 'sapiens']);
    await open(tester, const Size(1280, 900));
    await signIn(tester, stayHome: true);
    await settle(tester, until: find.text('Recently added'));
    await picture(tester, 'desktop-home');
    // A press opens the book, and only its button plays it.
    await tester.tap(find.text('Circe').first);
    await settle(tester, until: find.byTooltip('Back'));
    expect(engine.playing, isFalse);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Play Circe').first);
    await settle(tester, until: find.bySemanticsLabel('Pause Circe'));
    await settle(tester);
    expect(engine.playing, isTrue);
    expect(find.byTooltip('Back'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Pause Circe').first);
    await settle(tester);
    expect(engine.playing, isFalse);

    await tester.tap(find.bySemanticsLabel('Recommended').first);
    await settle(tester, until: find.textContaining('Because you like'));
    expect(find.text('Dracula'), findsNothing);
    await picture(tester, 'desktop-recommended');
    // The only other one is planned already.
    expect(find.text('Because you like Science Fiction'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Profile').first);
    await settle(tester, until: find.text('Day streak'));
    await settle(tester, until: find.text('417h'));
    expect(find.text('3'), findsOneWidget, reason: 'days in a row');
    expect(find.text('40m'), findsOneWidget);
    await picture(tester, 'desktop-profile');

    await tester.tap(find.text('Planned'));
    await settle(tester, until: find.text('The Hobbit'));
    await picture(tester, 'desktop-profile-planned');
    double y(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(y('The Hobbit'), lessThan(y('Sapiens')));
    await tester.tap(find.byTooltip('More for Sapiens'));
    await settle(tester, until: find.text('Move up'));
    await tester.tap(find.text('Move up'));
    await onServer(tester, ['hobbit', 'sapiens', 'martian']);
    // Drag the first one below the second.
    final handle = find.byIcon(Symbols.drag_handle_rounded).first;
    final drag = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await drag.up();
    await onServer(tester, ['sapiens', 'hobbit', 'martian']);
    expect(y('Sapiens'), lessThan(y('The Hobbit')));
    await tester.tap(find.byTooltip('More for The Hobbit'));
    await settle(tester, until: find.text('Remove from Planned'));
    await tester.tap(find.text('Remove from Planned'));
    await settle(tester, until: find.text('Undo'));
    await onServer(tester, ['sapiens', 'martian']);
    await tester.tap(find.text('Undo'));
    await onServer(tester, ['sapiens', 'hobbit', 'martian']);

    await tester.tap(find.text('Completed').last);
    await settle(tester, until: find.byTooltip('Rating and note'));
    await tester.tap(find.byTooltip('Rating and note'));
    await settle(tester, until: find.text('Saved on this device only'));
    await tester.tap(find.byTooltip('4 stars'));
    await tester.enterText(find.byType(TextField).last, 'Witty');
    await picture(tester, 'desktop-note');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester, until: find.textContaining('4 stars'));
    expect(find.text('Witty'), findsOneWidget);
    await picture(tester, 'desktop-profile-completed');
    await tester.tap(find.text('Export ratings and notes'));
    await settle(tester, until: find.textContaining('Saved as'));
    final csv = folder.listSync().whereType<File>().singleWhere(
      (f) => f.path.endsWith('.csv'),
    );
    expect(csv.readAsStringSync(), contains('"Emma","Jane Austen"'));
    expect(csv.readAsStringSync(), contains('"4","Witty"'));

    // Planning from a book's own page.
    await tester.tap(find.bySemanticsLabel('Library').first);
    await settle(tester);
    await tester.tap(find.text('Dracula'));
    await settle(tester, until: find.text('Plan'));
    await tester.tap(find.text('Plan'));
    await settle(tester, until: find.text('Planned'));
    await onServer(tester, ['sapiens', 'hobbit', 'martian', 'dracula']);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
  });

  appTest('gets the profile picture and banner from an address', (
    tester,
  ) async {
    late HttpServer web;
    late Uint8List red, blue;
    var photo = 'red';
    Future<Uint8List> draw(Color color) async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint()..color = color);
      final image = await recorder.endRecording().toImage(64, 64);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return png!.buffer.asUint8List();
    }

    await tester.runAsync(() async {
      red = await draw(const Color(0xFFB3382C));
      blue = await draw(const Color(0xFF2C5DB3));
      web = await HttpServer.bind('127.0.0.1', 0);
      web.listen((r) async {
        expect(r.headers.value('authorization'), isNull);
        switch (r.uri.path) {
          case '/me.png':
            r.response.add(photo == 'red' ? red : blue);
          case '/page':
            r.response.write('<html>A picture of me</html>');
          default:
            r.response.statusCode = 404;
        }
        await r.response.close();
      });
    });
    final site = 'http://127.0.0.1:${web.port}';
    await open(tester, const Size(1280, 900));
    await signIn(tester, stayHome: true);
    await tester.tap(find.bySemanticsLabel('Profile').first);
    await settle(tester, until: find.byTooltip('Edit profile'));
    final pictures = container(tester).read(sessionProvider)!.pictures;

    await tester.tap(find.byTooltip('Edit profile'));
    await settle(tester, until: find.text('Banner address'));
    final avatar = find.byKey(const Key('avatar-address'));
    final banner = find.byKey(const Key('banner-address'));
    await tester.enterText(avatar, '$site/page');
    await tester.enterText(banner, '$site/none.png');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester, until: find.textContaining('a web page, not a pic'));
    expect(find.textContaining('(404)'), findsOneWidget);
    expect(pictures.file(ProfilePicture.avatar), isNull);

    await tester.enterText(avatar, '$site/me.png');
    await tester.enterText(banner, '$site/me.png');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    for (var i = 0; i < 10 && banner.evaluate().isNotEmpty; i++) {
      await settle(tester);
    }
    expect(banner, findsNothing);
    final first = pictures.file(ProfilePicture.avatar)!;
    expect(first.readAsBytesSync(), red);
    await picture(tester, 'desktop-profile-pictures');

    // Another device removes the banner while this one is running.
    final list = server.playlists.singleWhere(
      (l) => l['name'] == ProfilePictures.listName,
    );
    final saved = jsonDecode(list['description'] as String) as Map;
    expect((saved['avatar'] as Map)['link'], '$site/me.png');
    expect(pictures.file(ProfilePicture.banner), isNotNull);
    final (banner: was) = (banner: Map.of(saved['banner'] as Map));
    saved['banner'] = {'link': '', 'changed': (was['changed'] as int) + 1};
    list['description'] = jsonEncode(saved);
    server.emit('playlist_updated', list);
    for (
      var i = 0;
      i < 10 && pictures.file(ProfilePicture.banner) != null;
      i++
    ) {
      await settle(tester);
    }
    expect(pictures.file(ProfilePicture.banner), isNull);
    // And puts it back.
    saved['banner'] = {...was, 'changed': (was['changed'] as int) + 2};
    list['description'] = jsonEncode(saved);
    server.emit('playlist_updated', list);
    for (
      var i = 0;
      i < 10 && pictures.file(ProfilePicture.banner) == null;
      i++
    ) {
      await settle(tester);
    }
    expect(pictures.file(ProfilePicture.banner), isNotNull);

    // Next time, the picture at the address is another one.
    photo = 'blue';
    await tester.runAsync(() async {
      final again = ProfilePictures(
        container(tester).read(sessionProvider)!.client,
        container(tester).read(sessionProvider)!.progress.store,
        first.parent,
      );
      await again.load();
      expect(again.file(ProfilePicture.avatar)!.path, first.path);
      await again.refresh();
      expect(again.file(ProfilePicture.avatar)!.readAsBytesSync(), blue);
      // Offline, the last copy stays.
      await web.close(force: true);
      final offline = ProfilePictures(
        container(tester).read(sessionProvider)!.client,
        container(tester).read(sessionProvider)!.progress.store,
        first.parent,
      );
      await offline.refresh();
      expect(offline.file(ProfilePicture.banner)!.readAsBytesSync(), blue);
      expect(await offline.set(ProfilePicture.banner, ''), isNull);
      expect(offline.file(ProfilePicture.banner), isNull);
      again.dispose();
      offline.dispose();
    });
  });

  appTest('goes from a book to its series and author', (tester) async {
    server
      ..addBook(
        'dune3',
        title: 'Children of Dune',
        author: 'Frank Herbert',
        series: [('Dune', '3')],
      )
      ..addBook(
        'dune2',
        title: 'Dune Messiah',
        author: 'Frank Herbert, Second Writer',
        series: [('Dune', '2')],
      )
      ..addBook(
        'lake',
        title: 'Soul Catcher',
        author: 'Frank Herbert',
        year: 1972,
      )
      ..addBook('no', title: 'Not His', author: 'Frank Herberts');
    await open(tester, const Size(1280, 1100));
    await signIn(tester);
    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.text('All 3 books'));
    double x(String title) => tester.getTopLeft(find.text(title)).dx;
    expect(x('Dune Messiah'), lessThan(x('Children of Dune')));
    expect(find.text('Book 1 · This book'), findsOneWidget);
    await picture(tester, 'desktop-book-series');

    await tester.tap(find.text('Dune Messiah'));
    await settle(tester, until: find.text('Book 2 · This book'));
    expect(find.text('Second Writer'), findsOneWidget);
    await tester.tap(find.text('Frank Herbert'));
    await settle(tester, until: find.text('Author · 4 books'));
    expect(find.text('Soul Catcher'), findsOneWidget);
    expect(find.text('Not His'), findsNothing);
    await picture(tester, 'desktop-author');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    // By the title, by the name of the series, and by the button.
    for (final (i, way) in [
      find.text('Dune Messiah').first,
      find.text('Dune #2'),
      find.text('All 3 books'),
    ].indexed) {
      await tester.tap(way);
      await settle(tester, until: find.text('Series · 3 books'));
      if (i < 2) {
        await tester.tap(find.byTooltip('Back'));
        await settle(tester);
      }
    }
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    // A book without a series shows none.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester, until: find.text('Emma'));
    await tester.tap(find.text('Emma'));
    await settle(tester, until: find.textContaining('chapters'));
    expect(find.textContaining('This book'), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
  });

  Future<FakeAudible> startAudible(WidgetTester tester) async {
    final audible = (await tester.runAsync(FakeAudible.start))!
      ..add('B000000001', 'Circe', 'Madeline Miller')
      ..add('B000000002', 'A Book From Elsewhere', 'Some Writer')
      ..add('B000000003', 'An Old Story', 'Another Writer')
      ..pages['/charts/most-listened'] = ['B000000002', 'B000000001']
      ..pages['/charts/best/history-audiobooks/18573518011'] = ['B000000003'];
    charts = audible.charts();
    addTearDown(() async {
      charts!.close();
      charts = null;
      await audible.stop();
    });
    return audible;
  }

  appTest('shows what is trending on Audible', (tester) async {
    final audible = await startAudible(tester);
    await open(tester, const Size(1280, 900));
    await signIn(tester, stayHome: true);
    expect(audible.asked, isEmpty, reason: 'nobody looked at it yet');
    await tester.tap(find.bySemanticsLabel('Trending').first);
    await settle(tester, until: find.text('A Book From Elsewhere'));
    expect(find.text('Popular right now. Updated today.'), findsOneWidget);
    expect(find.textContaining('Audible'), findsNothing);

    // One that is not here shows what it is, one that is here opens.
    await tester.tap(find.text('A Book From Elsewhere'));
    await settle(tester, until: find.text('Copy Audible link'));
    expect(find.text('4.8 of 5 stars (1200 ratings)'), findsOneWidget);
    expect(find.text('10 h 0 min'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await settle(tester);
    await tester.tap(
      find.bySemanticsLabel(
        'Number 2, Circe, by Madeline Miller, in your library',
      ),
    );
    await settle(tester, until: find.textContaining('chapters'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    // As a list, which it still is the next time.
    await tester.tap(find.byTooltip('Show as list'));
    await settle(tester, until: find.byTooltip('Show as covers'));
    expect(find.text('4.8 stars · 10 h 0 min'), findsNWidgets(2));
    await picture(tester, 'desktop-trending-list');
    await tester.tap(find.bySemanticsLabel('Home').first);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Trending').first);
    await settle(tester, until: find.byTooltip('Show as covers'));
    await tester.tap(find.text('A Book From Elsewhere'));
    await settle(tester, until: find.text('Copy Audible link'));
    await tester.tap(find.text('Close'));
    await settle(tester);
    await tester.tap(find.byTooltip('Show as covers'));
    await settle(tester, until: find.byTooltip('Show as list'));
    expect(find.textContaining('4.8 stars'), findsNothing);

    // This list does not work at first.
    await tester.tap(find.text('Bestselling'));
    await settle(tester, until: find.text('Try again'));
    await tester.tap(find.text('All genres'));
    await settle(tester, until: find.text('History'));
    await tester.tap(find.text('History'));
    await settle(tester, until: find.text('An Old Story'));
    await tester.tap(find.text('New releases'));
    await settle(tester, until: find.text('Try again'));
    expect(find.text('History'), findsNothing);
  });

  appTest('home and profile on a phone, with large text', (tester) async {
    await startAudible(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, const Size(390, 844));
    await signIn(tester, stayHome: true);
    await picture(tester, 'phone-home-large-text');
    await tester.tap(find.text('Discover'));
    await settle(tester, until: find.textContaining('Because you like'));
    await picture(tester, 'phone-recommended-large-text');
    await tester.tap(find.text('Trending'));
    await settle(tester, until: find.text('A Book From Elsewhere'));
    await picture(tester, 'phone-trending-large-text');
    await tester.tap(find.byTooltip('Show as list'));
    await settle(tester, until: find.byTooltip('Show as covers'));
    await picture(tester, 'phone-trending-list-large-text');
    await tester.ensureVisible(find.text('A Book From Elsewhere'));
    await settle(tester);
    await tester.tap(find.text('A Book From Elsewhere'));
    await settle(tester, until: find.text('Copy Audible link'));
    await picture(tester, 'phone-trending-details-large-text');
    await tester.ensureVisible(find.text('Close'));
    await tester.tap(find.text('Close'));
    await settle(tester);
    // The tab remembers which of its two pages was open.
    await tester.tap(find.text('Home').last);
    await settle(tester);
    await tester.tap(find.text('Discover'));
    await settle(tester, until: find.text('A Book From Elsewhere'));
    await tester.tap(find.text('Profile'));
    await settle(tester, until: find.text('Day streak'));
    await picture(tester, 'phone-profile-large-text');
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await settle(tester);
    await picture(tester, 'phone-profile');
    await tester.tap(find.text('Planned'));
    await settle(tester, until: find.text('Nothing planned yet.'));
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester, until: find.text('Server & Sync'));
    await tester.tap(find.text('Server & Sync'));
    await settle(tester, until: find.text('Signed in as'));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.text('Home').last);
    await settle(tester);
    await picture(tester, 'phone-home');
  }, platform: TargetPlatform.android);

  appTest('downloads a book and shows it everywhere', (tester) async {
    server.audio['dune'] = [
      (File('${folder.path}/one.mp3')..writeAsStringSync('x' * 5000), 75600),
    ];
    final keys = <String>[];
    const media = MethodChannel('audiobooks/media');
    Object? shown;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(media, (
      c,
    ) async {
      keys.add(c.method);
      if (c.method == 'update') shown = c.arguments;
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        media,
        null,
      ),
    );
    await open(tester, const Size(1280, 1100));
    await signIn(tester);
    await tester.tap(find.bySemanticsLabel('Downloads').first);
    await settle(tester, until: find.text('Browse library'));
    await tester.tap(find.text('Browse library'));
    await settle(tester);
    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.text('Download'));
    await tester.tap(find.text('Download'));
    await settle(tester, until: find.text('Downloaded'));
    await picture(tester, 'desktop-book-downloaded');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await picture(tester, 'desktop-library-downloaded');
    await tester.tap(find.bySemanticsLabel('Downloads').first);
    await settle(tester, until: find.textContaining('1 book ·'));

    // Here too, a press opens the book and the button plays it.
    await tester.tap(find.text('Dune').last);
    await settle(tester, until: find.byTooltip('More options'));
    expect(engine.playing, isFalse);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Play Dune').last);
    await settle(tester);
    expect(engine.playing, isTrue);
    expect(engine.tracks.single.uri.isScheme('file'), isTrue);
    if (Platform.isWindows) {
      expect(shown, containsPair('title', 'Dune'));
      expect(shown, containsPair('position', 1200.0));
      expect(shown, containsPair('duration', 1800.0));
      Future<void> press(String key, [Object? value]) =>
          tester.binding.defaultBinaryMessenger.handlePlatformMessage(
            media.name,
            media.codec.encodeMethodCall(MethodCall(key, value)),
            (_) {},
          );
      final player = container(tester).read(sessionProvider)!.player;
      await press('next');
      await settle(tester);
      expect(player.position.value, 21030);
      await press('seek', 60.0);
      await settle(tester);
      expect(player.position.value, 19860);
      await press('pause');
      await settle(tester);
      expect(player.playing, isFalse);
      expect(shown, containsPair('playing', false));
    }

    server.offline = true;
    await tester.runAsync(server.dropSockets);
    await settle(tester);
    await tester.pump(const Duration(seconds: 6));
    await settle(tester, until: find.text('Offline'));
    await picture(tester, 'desktop-downloads-offline');
    await tester.tap(find.bySemanticsLabel('Library').first);
    await settle(tester);
    await picture(tester, 'desktop-library-offline');

    await tester.tap(find.bySemanticsLabel('Settings').first);
    await settle(tester, until: find.text('Storage'));
    await tester.tap(find.text('Storage'));
    await settle(tester, until: find.text('Clear covers'));
    expect(find.text('0 KB'), findsNothing, reason: 'the covers seen so far');
    await picture(tester, 'desktop-settings-storage');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Downloads').first);
    await settle(tester);
    await tester.tap(find.byTooltip('Downloaded'));
    await settle(tester, until: find.text('Delete download'));
    await tester.tap(find.text('Delete download'));
    await settle(tester, until: find.text('Delete this download?'));
    await picture(tester, 'desktop-delete-download');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete download'));
    await settle(tester, until: find.text('Browse library'));
    server.offline = false;
  });

  appTest('the status bar is readable again in a new window', (tester) async {
    final sent = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setSystemUIOverlayStyle') {
        sent.add((call.arguments as Map)['statusBarIconBrightness']);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await open(tester, const Size(400, 860));
    await tester.pump();
    expect(sent.last, 'Brightness.dark');
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    sent.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(sent.lastOrNull, 'Brightness.dark');
  }, platform: TargetPlatform.android);

  appTest('player on a phone, with large text', (tester) async {
    server.audio['dune'] = [(File('one.mp3'), 75600)];
    await open(tester, const Size(400, 860));
    await signIn(tester);
    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.text('Resume'));
    await tester.tap(find.text('Resume'));
    await settle(tester, until: find.text('Pause'));
    await picture(tester, 'phone-book-playing');
    await tester.tap(find.bySemanticsLabel('Open player, Dune'));
    await settle(tester, until: find.byTooltip('Close player'));
    await picture(tester, 'phone-player');
    await tester.tap(find.byTooltip('Chapters and bookmarks'));
    await settle(tester, until: find.text('Chapter 12'));
    await picture(tester, 'phone-chapters');
    await tester.tapAt(const Offset(200, 40));
    await settle(tester);

    // A short pull springs back, a long one or a flick closes the player.
    final shut = find.byTooltip('Close player');
    double top() => tester.getTopLeft(shut).dy;
    final rest = top();
    Future<void> pull(Offset from, double by, {bool look = false}) async {
      final finger = await tester.startGesture(from);
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(Offset(0, by / 20));
        await tester.pump(const Duration(milliseconds: 40));
      }
      if (look) {
        expect(top(), greaterThan(rest + by * 0.6));
        await picture(tester, 'phone-player-pulled');
      }
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await settle(tester);
    }

    const cover = Offset(200, 250);
    await pull(cover, 100, look: true);
    expect(top(), rest);
    await pull(cover, 400);
    expect(shut, findsNothing);
    expect(engine.playing, isTrue);
    await tester.tap(find.bySemanticsLabel('Open player, Dune'));
    await settle(tester, until: shut);
    await tester.flingFrom(cover, const Offset(0, 150), 1500);
    await settle(tester);
    expect(shut, findsNothing);
    await tester.tap(find.bySemanticsLabel('Open player, Dune'));
    await settle(tester, until: shut);
    // The name of the book leads to its page.
    await tester.tap(find.bySemanticsLabel('Dune, about this book'));
    await settle(tester);
    expect(shut, findsNothing);
    expect(find.byTooltip('More options'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Open player, Dune').last);
    await settle(tester, until: shut);

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);
    await picture(tester, 'phone-player-large-text');
    // On a small screen it scrolls, and only a pull at the top closes it.
    tester.view.physicalSize = const Size(400, 600);
    await settle(tester);
    await tester.dragFrom(cover, const Offset(0, -300));
    await settle(tester);
    expect(shut, findsOneWidget);
    await tester.dragFrom(cover, const Offset(0, 300));
    await settle(tester);
    expect(shut, findsOneWidget);
    await pull(cover, 400);
    expect(shut, findsNothing);
  }, platform: TargetPlatform.android);

  appTest('asks to sign in again when the saved sign-in is lost', (
    tester,
  ) async {
    final account = Account(
      baseUrl: server.url,
      userId: 'user1',
      username: 'test',
      serverVersion: '3.0.1',
    );
    await open(
      tester,
      const Size(1280, 800),
      state: AppState(account: account),
    );
    await settle(tester, until: find.textContaining('sign in again'));
    await tester.tap(find.widgetWithText(TextButton, 'Sign in'));
    await settle(tester, until: find.byKey(const Key('address')));
    await signIn(tester);
    expect(find.textContaining('sign in again'), findsNothing);
  });

  appTest('galaxy fold unfolded uses rail and two-pane player without mini player', (
    tester,
  ) async {
    server.audio['dune'] = [(File('one.mp3'), 75600)];
    await open(tester, const Size(880, 920));
    await signIn(tester);
    // Desktop-only Mini window button stays hidden on mobile foldables.
    expect(find.bySemanticsLabel('Mini window'), findsNothing);
    await tester.tap(find.text('Dune'));
    await settle(tester, until: find.text('Resume'));
    await tester.tap(find.text('Resume'));
    await settle(tester, until: find.text('Pause'));
    // Full MiniPlayer bar is hidden on mobile; compact NowPlayingOrb opens player.
    expect(find.byTooltip('Skip back 15 seconds'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Open player, Dune'));
    await settle(tester, until: find.byTooltip('Close player'));
    // Unfolded inner display shows Player + Chapters side-by-side.
    expect(find.text('Chapter 12'), findsAtLeastNWidgets(1));
    expect(find.byTooltip('Hide chapters panel'), findsOneWidget);
  }, platform: TargetPlatform.android);

  appTest('home and book screen show live Pause and Playing state', (
    tester,
  ) async {
    server.audio['dune'] = [(File('one.mp3'), 75600)];
    server.progressOf('dune')!['lastUpdate'] = 2000;
    await open(tester, const Size(400, 860));
    await signIn(tester, stayHome: true);
    await settle(tester, until: find.text('CONTINUE LISTENING'));
    await tester.tap(find.text('Resume'));
    await settle(tester, until: find.text('NOW PLAYING'));
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
    // Tapping Pause on Home switches back to Resume.
    await tester.tap(find.text('Pause'));
    await settle(tester, until: find.text('Resume'));
    expect(find.text('PAUSED'), findsOneWidget);
    // Starting playback from Home and opening the book page keeps Pause live.
    await tester.tap(find.text('Resume'));
    await settle(tester, until: find.text('NOW PLAYING'));
    await tester.tap(find.text('Dune').first);
    await settle(tester, until: find.byTooltip('More options'));
    expect(find.text('Pause'), findsOneWidget);
    expect(find.textContaining('Playing ·'), findsOneWidget);
  }, platform: TargetPlatform.android);

  appTest('desktop shows live remote playback from another device', (
    tester,
  ) async {
    server.audio['dune'] = [(File('one.mp3'), 75600)];
    server.progressOf('dune')!['lastUpdate'] = 2000;
    await open(tester, const Size(1280, 800));
    await signIn(tester, stayHome: true);
    final player = container(tester).read(sessionProvider)!.player;
    // Simulate a live progress update arriving from the user's phone while desktop is idle.
    player.noteRemotePlayback('dune', remotePosition: 21300);
    await settle(tester, until: find.text('PLAYING ON ANOTHER DEVICE'));
    expect(find.text('Play here'), findsWidgets);
    // Opening Dune shows the live remote status and Continue here button.
    await tester.tap(find.text('Dune').first);
    await settle(tester, until: find.text('Continue here'));
    expect(find.textContaining('Playing on another device ·'), findsOneWidget);
    // Dismissing clears the remote banner cleanly.
    player.dismissRemoteActivity();
    await settle(tester);
    expect(find.text('PLAYING ON ANOTHER DEVICE'), findsNothing);
  }, platform: TargetPlatform.windows);
}
