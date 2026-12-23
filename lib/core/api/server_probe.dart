import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'http.dart';

/// The current login system arrived in this version.
const minimumServerVersion = '2.26.0';

class ServerInfo {
  const ServerInfo({
    required this.baseUrl,
    required this.version,
    required this.passwordLogin,
  });

  final Uri baseUrl;
  final String version;
  final bool passwordLogin;

  bool get isSupported => compareVersions(version, minimumServerVersion) >= 0;
  bool get isEncrypted => baseUrl.scheme == 'https';
}

int compareVersions(String a, String b) {
  List<int> parse(String v) => [
    for (final p in v.replaceFirst('v', '').split('-').first.split('.'))
      int.tryParse(p) ?? 0,
  ];
  final x = parse(a), y = parse(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

/// Addresses to try for what someone typed, best guess first.
///
/// Without a scheme, HTTPS is tried before HTTP. A pasted page address such as
/// `/audiobookshelf/login` is shortened until something answers.
List<Uri> addressCandidates(String input) {
  final text = input.trim();
  if (text.isEmpty) return const [];
  final hasScheme = RegExp('^https?://', caseSensitive: false).hasMatch(text);
  if (!hasScheme && text.contains('://')) return const [];
  final result = <Uri>[];
  for (final full in hasScheme ? [text] : ['https://$text', 'http://$text']) {
    final uri = Uri.tryParse(full);
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) continue;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    for (var n = segments.length; n >= 0; n--) {
      result.add(
        Uri(
          scheme: uri.scheme,
          host: uri.host,
          port: uri.hasPort ? uri.port : null,
          path: n == 0 ? '' : '/${segments.take(n).join('/')}',
        ),
      );
    }
  }
  return result;
}

/// Finds the Audiobookshelf server behind [input], or throws [ApiException].
Future<ServerInfo> probeServer(String input, {Dio? dio}) async {
  final http = dio ?? createDio(connectTimeout: const Duration(seconds: 6));
  ApiException? worst;
  final deadOrigins = <String>{};
  for (final base in addressCandidates(input)) {
    if (deadOrigins.contains(base.origin)) continue;
    try {
      final r = await http.getUri<Object?>(resolve(base, '/status'));
      final data = r.data;
      if (data is Map && data['app'] == 'audiobookshelf') {
        final methods = data['authMethods'];
        return ServerInfo(
          baseUrl: _afterRedirects(base, r.realUri),
          version: '${data['serverVersion'] ?? '0'}',
          passwordLogin: methods is! List || methods.contains('local'),
        );
      }
      worst = const ApiException(ApiError.unexpected);
    } on DioException catch (e) {
      final error = toApiException(e);
      if (e.response == null && error.error != ApiError.unexpected) {
        deadOrigins.add(base.origin);
        // A certificate problem is more useful to report than "unreachable".
        if (worst == null || error.error == ApiError.certificate) worst = error;
      } else {
        worst = const ApiException(ApiError.unexpected);
      }
    }
  }
  throw worst ?? const ApiException(ApiError.unreachable);
}

/// If `/status` was redirected (often HTTP to HTTPS), use where it ended up:
/// a redirected sign-in request would otherwise fail.
Uri _afterRedirects(Uri asked, Uri real) {
  if (!real.path.endsWith('/status') || real.host.isEmpty) return asked;
  return Uri(
    scheme: real.scheme,
    host: real.host,
    port: real.hasPort ? real.port : null,
    path: real.path.substring(0, real.path.length - '/status'.length),
  );
}
