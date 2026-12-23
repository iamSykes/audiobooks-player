import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Set by tool/release.ps1. Zero in copies started from the build folder.
const appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'development',
);
const appBuild = int.fromEnvironment('APP_BUILD');

/// The GitHub release that both apps are updated from.
const updateAddress = String.fromEnvironment('UPDATE_SOURCE');

const updateList = 'latest.json';

class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;
  @override
  String toString() => message;
}

@immutable
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.build,
    required this.file,
    required this.sha256,
    required this.size,
  });

  final String version;
  final int build;
  final String file;
  final String sha256;
  final int size;

  /// Reads the entry for [platform] ("windows" or "android"). Null if the
  /// list has none.
  static UpdateInfo? parse(String text, String platform) {
    try {
      final entry = (jsonDecode(text) as Map<String, dynamic>)[platform];
      if (entry == null) return null;
      final j = entry as Map<String, dynamic>;
      final info = UpdateInfo(
        version: j['version'] as String,
        build: j['build'] as int,
        file: j['file'] as String,
        sha256: (j['sha256'] as String).toLowerCase(),
        size: j['size'] as int,
      );
      // A plain file name only, so it cannot point outside the update folder.
      if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9._+-]*$').hasMatch(info.file) ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(info.sha256)) {
        throw const FormatException();
      }
      return info;
    } catch (_) {
      throw const UpdateException('The update list could not be read.');
    }
  }
}

/// The address where both apps find the update list and the files it names.
class UpdateSource {
  UpdateSource(String address) : base = Uri.parse(address);
  final Uri base;

  Future<String> readList() async => utf8.decodeStream(await open(updateList));

  Future<Stream<List<int>>> open(String file) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(
        base.replace(path: '${base.path}/$file'),
      );
      final response = await request.close();
      if (response.statusCode != 200) {
        throw UpdateException('There is no update at ${base.host}.');
      }
      return response;
    } on IOException {
      throw UpdateException("Can't reach ${base.host}. Check your connection.");
    } finally {
      // Lets a running download finish.
      client.close();
    }
  }
}

/// Copies the update to [target] and checks it arrived intact.
Future<void> fetchUpdate(
  UpdateSource source,
  UpdateInfo info,
  File target,
  void Function(double) onProgress,
) async {
  await target.parent.create(recursive: true);
  final out = target.openWrite();
  var done = 0;
  try {
    await out.addStream(
      (await source.open(info.file)).map((chunk) {
        done += chunk.length;
        if (done > info.size) {
          throw const UpdateException(
            'The update is damaged or not completely there yet. Try again in a '
            'few minutes.',
          );
        }
        onProgress(done / info.size);
        return chunk;
      }),
    );
    await out.close();
    final hash = await sha256.bind(target.openRead()).first;
    if (done != info.size || '$hash' != info.sha256) {
      throw const UpdateException(
        'The update is damaged or not completely there yet. Try again in a '
        'few minutes.',
      );
    }
  } catch (e) {
    try {
      await out.close();
    } catch (_) {}
    if (await target.exists()) await target.delete();
    if (e is UpdateException) rethrow;
    throw const UpdateException('The update could not be copied.');
  }
}
