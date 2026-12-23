import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/account.dart';
import 'core/session.dart';
import 'core/update/windows_install.dart';
import 'playback/android_media.dart';

Future<void> main(List<String> args) async {
  if (args case [finishUpdateFlag, final folder]) {
    // Started from the unpacked update: put it in place, show nothing.
    await WindowsInstall(Directory(folder)).finish();
    exit(0);
  }
  unawaited(WindowsInstall.current()?.cleanUp());
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(
    () => Stream.fromFuture(
      rootBundle
          .loadString('assets/fonts/Inter-OFL.txt')
          .then((text) => LicenseEntryWithLineBreaks(['Inter'], text)),
    ),
  );
  final services = Services(
    directory: await getApplicationSupportDirectory(),
    tokens: const SecureTokenStore(),
    android: Platform.isAndroid ? await AndroidMedia.start() : null,
  );
  final state = await services.state.load();
  final account = state.account;
  final tokens = account == null
      ? null
      : await services.tokens.read(account.id);
  final container = ProviderContainer(
    overrides: [
      servicesProvider.overrideWithValue(services),
      initialStateProvider.overrideWithValue((state: state, tokens: tokens)),
    ],
  );
  // A car can start the app without a screen, so do not wait for one.
  container.read(sessionProvider);
  services.android?.started();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: AudiobooksApp(updateFailed: args.contains(updateFailedFlag)),
    ),
  );
}
