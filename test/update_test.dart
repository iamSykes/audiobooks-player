import 'dart:convert';
import 'dart:io';

import 'package:audiobooks/core/update/update_source.dart';
import 'package:audiobooks/core/update/windows_install.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Matcher get fails => throwsA(isA<UpdateException>());

void main() {
  late Directory temp, dist;
  final content = utf8.encode('the new version');

  Future<void> publish({
    String platform = 'android',
    String file = 'app-2.apk',
    int build = 2,
    List<int>? actual,
  }) async {
    await File(p.join(dist.path, file)).writeAsBytes(actual ?? content);
    await File(p.join(dist.path, updateList)).writeAsString(
      jsonEncode({
        platform: {
          'version': '1.0.0',
          'build': build,
          'file': file,
          'sha256': '${sha256.convert(content)}',
          'size': content.length,
        },
      }),
    );
  }

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('update_test');
    dist = await Directory(p.join(temp.path, 'dist')).create();
  });
  tearDown(() => temp.delete(recursive: true));

  Future<UpdateInfo> info(UpdateSource s) async =>
      UpdateInfo.parse(await s.readList(), 'android')!;

  test('rejects lists that are broken or point elsewhere', () {
    String list(String file) => jsonEncode({
      'windows': {
        'version': '1',
        'build': 1,
        'file': file,
        'sha256': 'a' * 64,
        'size': 1,
      },
    });
    expect(UpdateInfo.parse(list('a.zip'), 'windows')!.file, 'a.zip');
    expect(UpdateInfo.parse(list('a.zip'), 'android'), isNull);
    for (final bad in ['../a.zip', r'..\a.zip', r'C:\a.zip', '/a', '']) {
      expect(() => UpdateInfo.parse(list(bad), 'windows'), fails);
    }
    expect(() => UpdateInfo.parse('<html>', 'windows'), fails);
  });

  test('a changed or cut-off file is refused and removed', () async {
    final source = FolderSource(dist.path);
    final target = File(p.join(temp.path, 'got', 'app'));
    for (final bad in [
      'the bad version',
      'the new',
      'the new version + more',
    ]) {
      await publish(actual: utf8.encode(bad));
      await expectLater(
        fetchUpdate(source, await info(source), target, (_) {}),
        fails,
      );
      expect(target.existsSync(), isFalse);
    }
    await publish();
    await fetchUpdate(source, await info(source), target, (_) {});
    expect(target.readAsBytesSync(), content);
  });

  test('a phone can fetch the update, and nothing else', () async {
    await publish();
    await File(p.join(dist.path, 'private.txt')).writeAsString('secret');
    final share = await UpdateShare.start(dist.path, port: 0);
    final source = HttpSource.tryParse('127.0.0.1:${share.boundPort}/')!;
    final target = File(p.join(temp.path, 'got.apk'));
    final found = await info(source);
    expect(found.build, 2);
    await fetchUpdate(source, found, target, (_) {});
    expect(target.readAsBytesSync(), content);
    await expectLater(source.open('private.txt'), fails);
    await expectLater(source.open('..%5Cprivate.txt'), fails);
    await share.stop();
    await expectLater(source.readList(), fails);
  });

  test('a phone finds the update in Google Drive', () async {
    const list = 'list-id_12345', apk = 'apk-id_123456';
    const link = 'https://drive.google.com';
    for (final text in [
      '$link/file/d/$list/view?usp=sharing',
      '$link/open?id=$list',
      ' $link/uc?id=$list&export=download ',
    ]) {
      expect(DriveSource.tryParse(text)?.listId, list);
    }
    for (final text in [
      '192.168.1.20:13400',
      '$link/drive',
      'http://a.b/d/$list',
    ]) {
      expect(DriveSource.tryParse(text), isNull);
    }

    var shared = true;
    final web = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => web.close(force: true));
    web.listen((r) async {
      final id = r.uri.queryParameters['id'];
      if (!shared) {
        r.response.headers.contentType = ContentType.html;
        r.response.write('<html>Sign in</html>');
      } else if (id == list) {
        r.response.write(
          jsonEncode({
            'android': {
              'version': '1.0.0',
              'build': 2,
              'file': 'app-2.apk',
              'sha256': '${sha256.convert(content)}',
              'size': content.length,
              'driveId': apk,
            },
          }),
        );
      } else if (id == apk) {
        r.response.add(content);
      } else {
        r.response.statusCode = 404;
      }
      await r.response.close();
    });
    final source = DriveSource(
      list,
      server: Uri.parse('http://127.0.0.1:${web.port}/download'),
    );
    final target = File(p.join(temp.path, 'got.apk'));
    await fetchUpdate(source, await info(source), target, (_) {});
    expect(target.readAsBytesSync(), content);
    await expectLater(source.open('other.apk'), fails);
    shared = false;
    await expectLater(source.readList(), fails);
  });

  group('replacing the Windows app', () {
    late WindowsInstall install;
    late Directory app;
    late List<(String, List<String>)> started;
    Future<void> launch(String exe, List<String> args) async =>
        started.add((exe, args));
    String read(String name) => File(p.join(app.path, name)).readAsStringSync();
    List<String> siblings() =>
        [for (final e in temp.listSync()) p.basename(e.path)]..sort();

    setUp(() async {
      started = [];
      app = await Directory(p.join(temp.path, 'App')).create();
      install = WindowsInstall(app);
      await File(p.join(app.path, 'audiobooks.exe')).writeAsString('old');
      await File(p.join(app.path, 'gone.dll')).writeAsString('old');
      await File(p.join(app.path, WindowsInstall.marker))
          .writeAsString(dist.path);
    });

    Future<File> pack({String exe = 'audiobooks.exe'}) async {
      final from = await Directory(p.join(temp.path, 'from', 'data'))
          .create(recursive: true);
      await File(p.join(from.path, 'app.so')).writeAsString('new data');
      await File(p.join(from.parent.path, exe)).writeAsString('new');
      final zip = File(p.join(temp.path, 'a.zip'));
      final r = await Process.run(r'C:\Windows\System32\tar.exe', [
        '-a', '-cf', zip.path, '-C', from.parent.path, '.', //
      ]);
      expect(r.exitCode, 0);
      await from.parent.delete(recursive: true);
      return zip;
    }

    test('swaps the versions, keeps the source and cleans up', () async {
      await install.begin(await pack(), launch: launch);
      expect(read('audiobooks.exe'), 'old');
      expect(started.single.$1, p.join('${app.path}.new', 'audiobooks.exe'));
      expect(started.single.$2, [finishUpdateFlag, app.path]);

      expect(await install.finish(launch: launch), isTrue);
      expect(read('audiobooks.exe'), 'new');
      expect(read(p.join('data', 'app.so')), 'new data');
      expect(File(p.join(app.path, 'gone.dll')).existsSync(), isFalse);
      expect(await install.defaultSource(), dist.path);
      expect(started.last.$1, p.join(app.path, 'audiobooks.exe'));
      expect(started.last.$2, isEmpty);

      await install.cleanUp(wait: Duration.zero);
      expect(siblings(), ['App', 'a.zip', 'dist']);
    });

    test('keeps the old version when it cannot be moved', () async {
      await install.begin(await pack(), launch: launch);
      final open = await File(p.join(app.path, 'gone.dll')).open();
      final done = await install.finish(
        launch: launch,
        attempts: 2,
        pause: Duration.zero,
      );
      await open.close();
      expect(done, isFalse);
      expect(read('audiobooks.exe'), 'old');
      expect(started.last.$2, [updateFailedFlag]);
    });

    test('puts the old version back when the new one will not start', () async {
      await install.begin(await pack(), launch: launch);
      var first = true;
      final done = await install.finish(
        launch: (exe, args) async {
          if (first) {
            first = false;
            throw const ProcessException('audiobooks.exe', []);
          }
          await launch(exe, args);
        },
      );
      expect(done, isFalse);
      expect(read('audiobooks.exe'), 'old');
      expect(read('gone.dll'), 'old');
      expect(started.last.$2, [updateFailedFlag]);
    });

    test('refuses a package without the app, and folders that are not an '
        'installed copy', () async {
      await expectLater(
        install.begin(await pack(exe: 'other.exe'), launch: launch),
        fails,
      );
      expect(started, isEmpty);

      await install.begin(await pack(), launch: launch);
      await File(p.join(app.path, WindowsInstall.marker)).delete();
      expect(await install.finish(launch: launch), isFalse);
      expect(read('audiobooks.exe'), 'old');
    });
  }, skip: !Platform.isWindows);
}
