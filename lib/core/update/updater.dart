import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../session.dart';
import 'update_source.dart';
import 'windows_install.dart';

enum UpdateStep { idle, checking, upToDate, available, copying, installing }

@immutable
class UpdateState {
  const UpdateState({
    this.step = UpdateStep.idle,
    this.source = '',
    this.info,
    this.progress = 0,
    this.error,
  });

  final UpdateStep step;

  /// A folder on Windows, an address or a Google Drive link on Android.
  final String source;
  final UpdateInfo? info;
  final double progress;
  final String? error;

  bool get busy =>
      step == UpdateStep.checking ||
      step == UpdateStep.copying ||
      step == UpdateStep.installing;
}

/// How this copy of the app is updated. Replaced in tests.
class UpdatePlatform {
  const UpdatePlatform({
    required this.name,
    required this.build,
    required this.install,
    this.defaultSource,
  });

  /// The entry to look for in the update list.
  final String name;
  final int build;
  final Future<void> Function(File) install;
  final Future<String> Function()? defaultSource;

  bool get isAndroid => name == 'android';

  UpdateSource? open(String source) => source.isEmpty
      ? null
      // Windows takes updates only from its own disk. Unlike Android, it would
      // not notice a file changed by someone else on the network.
      : isAndroid
      ? DriveSource.tryParse(source) ?? HttpSource.tryParse(source)
      : FolderSource(source);
}

const _android = MethodChannel('audiobooks/update');

/// Null for copies that cannot update themselves, such as development builds.
final updatePlatformProvider = Provider<UpdatePlatform?>((ref) {
  if (appBuild == 0) return null;
  if (Platform.isAndroid) {
    return UpdatePlatform(
      name: 'android',
      build: appBuild,
      defaultSource: () async => defaultUpdateSource,
      // Android then asks for confirmation and restarts the app itself.
      install: (file) =>
          _android.invokeMethod<void>('install', {'path': file.path}),
    );
  }
  final install = WindowsInstall.current();
  if (install == null) return null;
  return UpdatePlatform(
    name: 'windows',
    build: appBuild,
    defaultSource: install.defaultSource,
    install: (file) async {
      await install.begin(file);
      // Close the database properly before the new version takes over.
      await ref.read(sessionProvider)?.dispose();
      exit(0);
    },
  );
});

final updaterProvider = NotifierProvider<Updater, UpdateState>(Updater.new);

class Updater extends Notifier<UpdateState> {
  File get _saved => File(
    p.join(ref.read(servicesProvider).directory.path, 'update-source.txt'),
  );

  @override
  UpdateState build() {
    unawaited(Future(_load));
    return const UpdateState();
  }

  Future<void> _load() async {
    final platform = ref.read(updatePlatformProvider);
    if (platform == null) return;
    var source = '';
    try {
      source = (await _saved.readAsString()).trim();
    } on FileSystemException catch (_) {} // Never changed.
    if (source.isEmpty) source = await platform.defaultSource?.call() ?? '';
    if (!ref.mounted) return;
    state = UpdateState(source: source);
    if (source.isNotEmpty) await check(quiet: true);
  }

  Future<void> setSource(String source) async {
    final clean = source.trim().replaceAll('"', '');
    await _saved.writeAsString(clean, flush: true);
    state = UpdateState(source: clean);
    if (clean.isNotEmpty) await check();
  }

  /// With [quiet], problems are not shown: the PC may simply be off.
  Future<void> check({bool quiet = false}) async {
    final platform = ref.read(updatePlatformProvider);
    if (platform == null || state.busy) return;
    final source = state.source;
    state = UpdateState(source: source, step: UpdateStep.checking);
    UpdateState next;
    try {
      final from = platform.open(source);
      if (from == null) {
        throw const UpdateException('Enter where updates come from.');
      }
      final info = UpdateInfo.parse(await from.readList(), platform.name);
      next = info != null && info.build > platform.build
          ? UpdateState(source: source, step: UpdateStep.available, info: info)
          : UpdateState(source: source, step: UpdateStep.upToDate);
    } on UpdateException catch (e) {
      next = UpdateState(source: source, error: quiet ? null : e.message);
    }
    if (ref.mounted) state = next;
  }

  Future<void> install() async {
    final platform = ref.read(updatePlatformProvider);
    final info = state.info;
    if (platform == null || info == null || state.busy) return;
    final source = state.source;
    UpdateState at(UpdateStep step, {double progress = 0, String? error}) =>
        UpdateState(
          source: source,
          info: info,
          step: step,
          progress: progress,
          error: error,
        );
    state = at(UpdateStep.copying);
    final folder = Directory(
      p.join(Directory.systemTemp.path, 'audiobooks-update'),
    );
    try {
      if (await folder.exists()) await folder.delete(recursive: true);
      final file = File(p.join(folder.path, info.file));
      var shown = 0.0;
      await fetchUpdate(platform.open(source)!, info, file, (done) {
        if (done - shown < 0.01 || !ref.mounted) return;
        shown = done;
        state = at(UpdateStep.copying, progress: done);
      });
      if (!ref.mounted) return;
      state = at(UpdateStep.installing);
      await platform.install(file);
      // Android gets here once its own confirmation is on screen.
      if (ref.mounted) state = at(UpdateStep.available);
    } on UpdateException catch (e) {
      if (ref.mounted) state = at(UpdateStep.available, error: e.message);
    } on PlatformException catch (e) {
      if (ref.mounted) {
        state = at(
          UpdateStep.available,
          error: e.message ?? 'Android could not install the update.',
        );
      }
    } on IOException {
      if (ref.mounted) {
        state = at(
          UpdateStep.available,
          error: 'The update could not be installed.',
        );
      }
    }
  }
}

/// Whether this PC is offering the Android update, and at which addresses.
final updateShareProvider =
    NotifierProvider<UpdateSharing, ({bool on, List<String> addresses})>(
      UpdateSharing.new,
    );

class UpdateSharing extends Notifier<({bool on, List<String> addresses})> {
  UpdateShare? _share;

  @override
  ({bool on, List<String> addresses}) build() {
    ref.onDispose(() => _share?.stop());
    return (on: false, addresses: const []);
  }

  /// Returns a message if sharing could not start.
  Future<String?> toggle() async {
    if (_share != null) {
      await _share!.stop();
      _share = null;
      state = (on: false, addresses: const []);
      return null;
    }
    try {
      final share = await UpdateShare.start(ref.read(updaterProvider).source);
      _share = share;
      state = (on: true, addresses: await share.addresses());
      return null;
    } on SocketException {
      return 'Sharing could not start. Another program may be using port '
          '${UpdateShare.port}.';
    }
  }
}
