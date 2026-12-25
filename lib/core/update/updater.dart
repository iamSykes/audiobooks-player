import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;

import '../session.dart';
import 'update_source.dart';
import 'windows_install.dart';

const githubUpdateTokenKey = 'github_update_token';

/// Reads/writes an optional GitHub token used when checking updates from a
/// private repository.
final githubUpdateTokenProvider = FutureProvider<String?>((ref) async {
  const storage = FlutterSecureStorage();
  try {
    final token = await storage.read(key: githubUpdateTokenKey);
    return (token == null || token.trim().isEmpty) ? null : token.trim();
  } catch (_) {
    return null;
  }
});

Future<void> saveGitHubUpdateToken(WidgetRef ref, String token) async {
  const storage = FlutterSecureStorage();
  final cleaned = token.trim();
  if (cleaned.isEmpty) {
    await storage.delete(key: githubUpdateTokenKey);
  } else {
    await storage.write(key: githubUpdateTokenKey, value: cleaned);
  }
  ref.invalidate(githubUpdateTokenProvider);
  ref.invalidate(updatePlatformProvider);
}

enum UpdateStep { idle, checking, upToDate, available, copying, installing }

@immutable
class UpdateState {
  const UpdateState({
    this.step = UpdateStep.idle,
    this.info,
    this.progress = 0,
    this.error,
  });

  final UpdateStep step;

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
    required this.source,
    required this.install,
  });

  /// The entry to look for in the update list.
  final String name;
  final int build;
  final UpdateSource source;
  final Future<void> Function(File) install;

  bool get isAndroid => name == 'android';
}

const _android = MethodChannel('audiobooks/update');

/// Null for copies that cannot update themselves, such as development builds.
final updatePlatformProvider = Provider<UpdatePlatform?>((ref) {
  if (appBuild == 0 || updateAddress.isEmpty) return null;
  final token = ref.watch(githubUpdateTokenProvider).value;
  if (Platform.isAndroid) {
    return UpdatePlatform(
      name: 'android',
      build: appBuild,
      source: UpdateSource(updateAddress, githubToken: token),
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
    source: UpdateSource(updateAddress, githubToken: token),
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
  @override
  UpdateState build() {
    unawaited(Future(() => check(quiet: true)));
    return const UpdateState();
  }

  Future<UpdateSource> _sourceFor(UpdatePlatform platform) async {
    // Tests inject a mock UpdatePlatform with a custom address; leave it intact.
    if (platform.source.base.host != 'github.com' ||
        platform.source.githubToken != null) {
      return platform.source;
    }
    try {
      final token = await ref.read(githubUpdateTokenProvider.future);
      if (token != null && token.isNotEmpty) {
        return UpdateSource(
          platform.source.base.toString(),
          githubToken: token,
        );
      }
    } catch (_) {}
    return platform.source;
  }

  /// With [quiet], problems are not shown: there may be no connection.
  Future<void> check({bool quiet = false}) async {
    final platform = ref.read(updatePlatformProvider);
    if (platform == null || state.busy) return;
    state = const UpdateState(step: UpdateStep.checking);
    UpdateState next;
    try {
      final source = await _sourceFor(platform);
      if (!ref.mounted) return;
      final info = UpdateInfo.parse(
        await source.readList(),
        platform.name,
      );
      next = info != null && info.build > platform.build
          ? UpdateState(step: UpdateStep.available, info: info)
          : const UpdateState(step: UpdateStep.upToDate);
    } on UpdateException catch (e) {
      next = UpdateState(error: quiet ? null : e.message);
    }
    if (ref.mounted) state = next;
  }

  Future<void> install() async {
    final platform = ref.read(updatePlatformProvider);
    final info = state.info;
    if (platform == null || info == null || state.busy) return;
    UpdateState at(UpdateStep step, {double progress = 0, String? error}) =>
        UpdateState(info: info, step: step, progress: progress, error: error);
    state = at(UpdateStep.copying);
    final folder = Directory(
      p.join(Directory.systemTemp.path, 'audiobooks-update'),
    );
    try {
      if (await folder.exists()) await folder.delete(recursive: true);
      final file = File(p.join(folder.path, info.file));
      final source = await _sourceFor(platform);
      if (!ref.mounted) return;
      var shown = 0.0;
      await fetchUpdate(source, info, file, (done) {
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
