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
  UpdateSource(String address, {this.githubToken}) : base = Uri.parse(address);
  final Uri base;

  /// Optional GitHub token for private repositories. Never logged or stored in
  /// plaintext.
  final String? githubToken;

  /// Parses `https://github.com/<owner>/<repo>/releases/latest/download` into
  /// `<owner>/<repo>`, or null if [base] is another host or format.
  String? get _gitHubRepo {
    if (base.host != 'github.com') return null;
    final segs = base.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segs.length >= 5 &&
        segs[2] == 'releases' &&
        segs[3] == 'latest' &&
        segs[4] == 'download') {
      return '${segs[0]}/${segs[1]}';
    }
    return null;
  }

  Future<String> readList() async => utf8.decodeStream(await open(updateList));

  Future<Stream<List<int>>> open(String file) async {
    final token = githubToken?.trim();
    final repo = _gitHubRepo;
    if (token != null && token.isNotEmpty && repo != null) {
      return _openFromGitHubApi(repo, file, token);
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(
        base.replace(path: '${base.path}/$file'),
      );
      final response = await request.close();
      if (response.statusCode != 200) {
        if (response.statusCode == 404 && base.host == 'github.com') {
          throw const UpdateException(
            "GitHub returned HTTP 404. If this repository is private, tap "
            "'Private repo token' below and add a read-only token (Contents: Read).",
          );
        }
        throw UpdateException(
          'There is no update at ${base.host} (HTTP ${response.statusCode}).',
        );
      }
      return response;
    } on IOException {
      throw UpdateException("Can't reach ${base.host}. Check your connection.");
    } finally {
      // Lets a running download finish.
      client.close();
    }
  }

  Future<Stream<List<int>>> _openFromGitHubApi(
    String repo,
    String file,
    String token,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final metaReq = await client.getUrl(
        Uri.https('api.github.com', '/repos/$repo/releases/latest'),
      );
      metaReq.headers.set('Authorization', 'Bearer $token');
      metaReq.headers.set('Accept', 'application/vnd.github+json');
      metaReq.headers.set('X-GitHub-Api-Version', '2022-11-28');
      metaReq.headers.set('User-Agent', 'Audiobooks-Player');
      final metaRes = await metaReq.close();
      if (metaRes.statusCode == 401 || metaRes.statusCode == 403) {
        throw const UpdateException(
          'GitHub token was rejected. Check Settings > App update.',
        );
      }
      if (metaRes.statusCode != 200) {
        throw UpdateException(
          'No latest release found on GitHub (HTTP ${metaRes.statusCode}).',
        );
      }
      final body = await utf8.decodeStream(metaRes);
      final json = jsonDecode(body) as Map<String, dynamic>;
      final assets = (json['assets'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();
      final asset = assets.where((a) => a['name'] == file).firstOrNull;
      final assetUrl = asset?['url'] as String?;
      if (assetUrl == null) {
        throw UpdateException('Missing $file in the latest GitHub release.');
      }

      final fileReq = await client.getUrl(Uri.parse(assetUrl));
      fileReq.followRedirects = false;
      fileReq.headers.set('Authorization', 'Bearer $token');
      fileReq.headers.set('Accept', 'application/octet-stream');
      fileReq.headers.set('User-Agent', 'Audiobooks-Player');
      var fileRes = await fileReq.close();
      if (fileRes.isRedirect) {
        final loc = fileRes.headers.value(HttpHeaders.locationHeader);
        if (loc == null || loc.isEmpty) {
          throw UpdateException('Missing redirect location for $file.');
        }
        await fileRes.drain<void>();
        final cdnReq = await client.getUrl(Uri.parse(loc));
        cdnReq.headers.set('User-Agent', 'Audiobooks-Player');
        fileRes = await cdnReq.close();
      }
      if (fileRes.statusCode != 200) {
        throw UpdateException(
          'Could not download $file from GitHub (HTTP ${fileRes.statusCode}).',
        );
      }
      return fileRes;
    } on UpdateException {
      rethrow;
    } on IOException {
      throw const UpdateException(
        "Can't reach GitHub. Check your connection.",
      );
    } catch (_) {
      throw const UpdateException('The GitHub release could not be read.');
    } finally {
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
