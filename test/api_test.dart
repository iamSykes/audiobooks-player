import 'package:audiobooks/core/api/abs_client.dart';
import 'package:audiobooks/core/api/api_exception.dart';
import 'package:audiobooks/core/api/server_probe.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_abs.dart';

Matcher fails(ApiError e) =>
    throwsA(isA<ApiException>().having((x) => x.error, 'error', e));

void main() {
  test('address candidates', () {
    List<String> of(String s) => [for (final u in addressCandidates(s)) '$u'];
    expect(of('books.example.com'), [
      'https://books.example.com',
      'http://books.example.com',
    ]);
    expect(of(' 192.168.1.20:13378 '), [
      'https://192.168.1.20:13378',
      'http://192.168.1.20:13378',
    ]);
    expect(of('https://x.org/audiobookshelf/login'), [
      'https://x.org/audiobookshelf/login',
      'https://x.org/audiobookshelf',
      'https://x.org',
    ]);
    expect(of(''), isEmpty);
    expect(of('ftp://x.org'), isEmpty);
    expect(of('https://user:pw@x.org'), isEmpty);
  });

  test('version comparison', () {
    expect(compareVersions('2.26.0', '2.26.0'), 0);
    expect(compareVersions('v3.0.1', '2.26.0'), greaterThan(0));
    expect(compareVersions('2.9.9', '2.26.0'), lessThan(0));
    expect(compareVersions('2.26', '2.26.1'), lessThan(0));
  });

  group('with a server', () {
    late FakeAbs server;
    setUp(() async => server = await FakeAbs.start(basePath: '/abs'));
    tearDown(() => server.stop());

    test(
      'finds the server from a pasted page address, without a scheme',
      () async {
        final info = await probeServer(
          '127.0.0.1:${server.url.port}/abs/login',
        );
        expect(info.baseUrl, server.url);
        expect(info.isSupported, isTrue);
        expect(info.isEncrypted, isFalse);
      },
    );

    test('says when it is not Audiobookshelf or not there', () async {
      final origin = '${server.url.origin}/other';
      await expectLater(probeServer(origin), fails(ApiError.unexpected));
      final address = '${server.url}';
      await server.stop();
      await expectLater(probeServer(address), fails(ApiError.unreachable));
    });

    test('signs in, and rejects a wrong password or key', () async {
      final ok = await signInWithPassword(
        server.url,
        FakeAbs.username,
        FakeAbs.password,
      );
      expect(ok.user['id'], 'user1');
      expect(ok.tokens.refresh, server.refreshToken);
      await expectLater(
        signInWithPassword(server.url, FakeAbs.username, 'nope'),
        fails(ApiError.unauthorized),
      );
      await signInWithApiKey(server.url, ' ${FakeAbs.apiKey} ');
      await expectLater(
        signInWithApiKey(server.url, 'nope'),
        fails(ApiError.unauthorized),
      );
    });

    group('token renewal', () {
      late AbsClient client;
      late List<Tokens> saved;
      late int expired;
      setUp(() async {
        saved = [];
        expired = 0;
        final signIn = await signInWithPassword(
          server.url,
          FakeAbs.username,
          FakeAbs.password,
        );
        client = AbsClient(
          baseUrl: server.url,
          tokens: signIn.tokens,
          saveTokens: (t) async {
            // The new token must not be used before it is stored.
            await Future<void>.delayed(const Duration(milliseconds: 20));
            expect(client.accessToken, isNot(t.access));
            saved.add(t);
          },
          onSignInExpired: () => expired++,
        );
      });

      test('happens once for simultaneous requests', () async {
        server.expireAccess();
        await Future.wait([for (var i = 0; i < 5; i++) client.me()]);
        expect(server.count('POST /auth/refresh'), 1);
        expect(saved.single.refresh, server.refreshToken);
        expect(expired, 0);
      });

      test('ends the session only when the server says no', () async {
        server.expireAccess();
        server.offline = true;
        await expectLater(client.refresh(), fails(ApiError.unreachable));
        expect(expired, 0);
        server.offline = false;
        await client.me();
        server
          ..revoked = true
          ..expireAccess();
        await expectLater(client.me(), fails(ApiError.unauthorized));
        expect(expired, 1);
      });
    });
  });
}
