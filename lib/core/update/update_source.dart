import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// Set by tool/release.ps1. Zero in copies started from the build folder.
const appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'development',
);
const appBuild = int.fromEnvironment('APP_BUILD');

/// Where the Android app gets its updates until another source is chosen.
const defaultUpdateSource = String.fromEnvironment('UPDATE_SOURCE');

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

/// Where updates come from: a folder on this PC, or for a phone, Google Drive
/// or the address shown by the desktop app.
abstract interface class UpdateSource {
  Future<String> readList();
  Future<Stream<List<int>>> open(String file);
}

class FolderSource implements UpdateSource {
  FolderSource(this.path);
  final String path;

  @override
  Future<String> readList() async {
    try {
      return await File(p.join(path, updateList)).readAsString();
    } on FileSystemException {
      throw UpdateException('There are no updates in $path.');
    }
  }

  @override
  Future<Stream<List<int>>> open(String file) async =>
      File(p.join(path, file)).openRead();
}

class HttpSource implements UpdateSource {
  HttpSource(this.base);
  final Uri base;

  /// Accepts what someone would type, such as `192.168.1.20:13400`.
  static HttpSource? tryParse(String text) {
    final t = text.trim();
    final uri = Uri.tryParse(t.contains('://') ? t : 'http://$t');
    return uri == null ||
            uri.host.isEmpty ||
            !(uri.isScheme('http') || uri.isScheme('https'))
        ? null
        : HttpSource(
            uri.replace(path: uri.path.replaceAll(RegExp(r'/+$'), '')),
          );
  }

  @override
  Future<String> readList() async => utf8.decodeStream(await open(updateList));

  @override
  Future<Stream<List<int>>> open(String file) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client.getUrl(
        base.replace(path: '${base.path}/$file'),
      );
      final response = await request.close();
      if (response.statusCode != 200) {
        throw const UpdateException('Your PC is not sharing any update.');
      }
      return response;
    } on IOException {
      throw const UpdateException(
        "Can't reach your PC. Check that sharing is on there, and that both "
        'are on the same network.',
      );
    } finally {
      // Lets a running download finish.
      client.close();
    }
  }
}

/// Two files in Google Drive that anyone with the link may view: the list, and
/// the update, which the list gives the id of.
class DriveSource implements UpdateSource {
  DriveSource(this.listId, {Uri? server})
    : _server =
          server ?? Uri.parse('https://drive.usercontent.google.com/download');

  final String listId;
  final Uri _server;

  static final _id = RegExp(r'^[A-Za-z0-9_-]{10,}$');

  /// Accepts the links that Google Drive gives for the list.
  static DriveSource? tryParse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null || !uri.host.endsWith('.google.com')) return null;
    final parts = uri.pathSegments;
    final at = parts.indexOf('d') + 1;
    final id =
        uri.queryParameters['id'] ??
        (at > 0 && at < parts.length ? parts[at] : '');
    return _id.hasMatch(id) ? DriveSource(id) : null;
  }

  @override
  Future<String> readList() async => utf8.decodeStream(await _get(listId));

  @override
  Future<Stream<List<int>>> open(String file) async {
    Object? id;
    try {
      final list = jsonDecode(await readList()) as Map<String, dynamic>;
      for (final entry in list.values.whereType<Map<String, dynamic>>()) {
        if (entry['file'] == file) id = entry['driveId'];
      }
    } on FormatException catch (_) {}
    if (id is! String || !_id.hasMatch(id)) {
      throw const UpdateException('The update list could not be read.');
    }
    return _get(id);
  }

  Future<Stream<List<int>>> _get(String id) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(
        _server.replace(
          queryParameters: {
            'id': id,
            'export': 'download',
            // Otherwise a page about unchecked files can come first.
            'confirm': 't',
          },
        ),
      );
      final response = await request.close();
      // Without access there is a web page in place of the file.
      if (response.statusCode != 200 ||
          response.headers.contentType?.mimeType == 'text/html') {
        throw const UpdateException(
          'Google Drive does not hand out the update. Check that the files '
          'are still shared by link.',
        );
      }
      return response;
    } on IOException {
      throw const UpdateException(
        "Can't reach Google Drive. Check your connection.",
      );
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

/// Offers the Android update to phones on the same network.
///
/// Only the list and the one file it names can be read. A changed file would
/// be refused by Android, which insists on the same signature as before.
class UpdateShare {
  UpdateShare._(this._server);
  static const port = 13400;
  final HttpServer _server;
  int get boundPort => _server.port;

  static Future<UpdateShare> start(String folder, {int port = port}) async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    server.listen((r) async {
      try {
        final list = await FolderSource(folder).readList();
        final info = UpdateInfo.parse(list, 'android');
        final name = r.uri.pathSegments.length == 1
            ? r.uri.pathSegments.single
            : '';
        if (r.method != 'GET' ||
            info == null ||
            (name != updateList && name != info.file)) {
          r.response.statusCode = HttpStatus.notFound;
        } else if (name == updateList) {
          r.response.write(list);
        } else {
          r.response.contentLength = info.size;
          await r.response.addStream(
            File(p.join(folder, info.file)).openRead(),
          );
        }
      } catch (_) {
        try {
          r.response.statusCode = HttpStatus.internalServerError;
        } catch (_) {} // The answer had already begun.
      }
      try {
        await r.response.close();
      } catch (_) {}
    });
    return UpdateShare._(server);
  }

  /// Addresses to type into the phone.
  Future<List<String>> addresses() async => [
    for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
      for (final a in i.addresses)
        if (!a.isLoopback && !a.isLinkLocal) '${a.address}:$boundPort',
  ];

  Future<void> stop() => _server.close(force: true);
}
