import 'dart:io';

import 'package:path/path.dart' as p;

import 'update_source.dart';

const _exe = 'audiobooks.exe';
const finishUpdateFlag = '--finish-update';
const updateFailedFlag = '--update-failed';

typedef Launch = Future<void> Function(String exe, List<String> args);

Future<void> _launch(String exe, List<String> args) => Process.start(
  exe,
  args,
  // Not the app's own folder: Windows will not rename a folder in use.
  workingDirectory: Directory.systemTemp.path,
  mode: ProcessStartMode.detached,
);

/// The installed copy of the app on Windows, and how it replaces itself.
///
/// A running program cannot be overwritten. So the new version is unpacked
/// beside the old one and started from there. It waits for the old one to
/// close, moves it aside, copies itself into place and starts that copy.
/// If any step fails, the old version is put back.
class WindowsInstall {
  WindowsInstall(this.folder);

  /// Written by tool/install.ps1: the folder that updates come from. Its
  /// presence is what tells an installed copy from one in the build folder,
  /// which must never be replaced.
  static const marker = 'update-source.txt';

  final Directory folder;

  static WindowsInstall? current() {
    if (!Platform.isWindows) return null;
    final folder = File(Platform.resolvedExecutable).parent;
    return File(p.join(folder.path, marker)).existsSync()
        ? WindowsInstall(folder)
        : null;
  }

  Directory get _staging => Directory('${folder.path}.new');
  Directory get _old => Directory('${folder.path}.old');

  Future<String> defaultSource() async => (await File(
    p.join(folder.path, marker),
  ).readAsString()).replaceAll('\uFEFF', '').trim();

  /// Unpacks [zip] and starts it. The caller must then close the app.
  Future<void> begin(File zip, {Launch launch = _launch}) async {
    if (await _staging.exists()) await _staging.delete(recursive: true);
    await _staging.create();
    final tar = p.join(
      Platform.environment['SystemRoot'] ?? r'C:\Windows',
      'System32',
      'tar.exe',
    );
    final r = await Process.run(tar, ['-xf', zip.path, '-C', _staging.path]);
    if (r.exitCode != 0 || !await File(p.join(_staging.path, _exe)).exists()) {
      await _staging.delete(recursive: true);
      throw const UpdateException('The update could not be unpacked.');
    }
    await launch(p.join(_staging.path, _exe), [finishUpdateFlag, folder.path]);
  }

  /// Runs in the new version, from the staging folder.
  Future<bool> finish({
    Launch launch = _launch,
    int attempts = 60,
    Duration pause = const Duration(milliseconds: 500),
  }) async {
    final exe = p.join(folder.path, _exe);
    var moved = false;
    try {
      if (!await File(p.join(folder.path, marker)).exists()) {
        throw const UpdateException('Not an installed copy.');
      }
      if (await _old.exists()) await _old.delete(recursive: true);
      for (var i = 1; !moved; i++) {
        try {
          await folder.rename(_old.path);
          moved = true;
        } on FileSystemException {
          if (i >= attempts) rethrow; // Something keeps the old version open.
          await Future<void>.delayed(pause);
        }
      }
      await _copy(_staging, folder);
      await File(p.join(_old.path, marker)).copy(p.join(folder.path, marker));
      await launch(exe, const []);
      return true;
    } catch (_) {
      if (moved) {
        if (await folder.exists()) await folder.delete(recursive: true);
        await _old.rename(folder.path);
      }
      if (await File(exe).exists()) await launch(exe, [updateFailedFlag]);
      return false;
    }
  }

  static Future<void> _copy(Directory from, Directory to) async {
    await to.create();
    await for (final e in from.list(followLinks: false)) {
      final target = p.join(to.path, p.basename(e.path));
      if (e is File) await e.copy(target);
      if (e is Directory) await _copy(e, Directory(target));
    }
  }

  /// Removes what an update left behind, once the new version is running.
  Future<void> cleanUp({Duration wait = const Duration(seconds: 3)}) async {
    await Future<void>.delayed(wait); // The staging copy is still closing.
    for (final d in [_staging, _old]) {
      try {
        if (await d.exists()) await d.delete(recursive: true);
      } on FileSystemException {
        // Tried again at the next start.
      }
    }
  }
}
