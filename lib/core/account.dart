import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;

import 'api/abs_client.dart';

@immutable
class Account {
  const Account({
    required this.baseUrl,
    required this.userId,
    required this.username,
    required this.serverVersion,
  });

  final Uri baseUrl;
  final String userId;
  final String username;
  final String serverVersion;

  /// Safe to use in file names.
  String get id => '${baseUrl.host}_${baseUrl.port}${baseUrl.path}_$userId'
      .replaceAll(RegExp('[^A-Za-z0-9-]'), '_');

  Json toJson() => {
    'baseUrl': '$baseUrl',
    'userId': userId,
    'username': username,
    'serverVersion': serverVersion,
  };

  static Account fromJson(Json j) => Account(
    baseUrl: Uri.parse(j['baseUrl'] as String),
    userId: j['userId'] as String,
    username: j['username'] as String,
    serverVersion: j['serverVersion'] as String,
  );
}

/// The signed-in account, saved server accounts, and app preferences. Holds no secrets.
class AppState {
  const AppState({
    this.account,
    this.savedAccounts = const [],
    this.theme = 'system',
    this.accent = 'classic',
    this.dynamicAccent = false,
    this.backgroundTheme = 'standard',
    this.ambientGlow = false,
  });
  final Account? account;
  final List<Account> savedAccounts;
  final String theme;
  final String accent;
  final bool dynamicAccent;
  final String backgroundTheme;
  final bool ambientGlow;
}

class AppStateStore {
  AppStateStore(this.directory);
  final Directory directory;
  File get _file => File(p.join(directory.path, 'app.json'));

  Future<AppState> load() async {
    try {
      final j = jsonDecode(await _file.readAsString()) as Json;
      final active = j['account'] == null
          ? null
          : Account.fromJson(j['account'] as Json);
      final saved = [
        for (final entry in (j['savedAccounts'] as List? ?? const []))
          if (entry is Json) Account.fromJson(entry),
      ];
      if (active != null && !saved.any((a) => a.id == active.id)) {
        saved.insert(0, active);
      }
      return AppState(
        account: active,
        savedAccounts: saved,
        theme: j['theme'] as String? ?? 'system',
        accent: j['accent'] as String? ?? 'classic',
        dynamicAccent: j['dynamicAccent'] == true,
        backgroundTheme: j['backgroundTheme'] as String? ?? 'standard',
        ambientGlow: j['ambientGlow'] == true,
      );
    } on FileSystemException catch (_) {
      return const AppState();
    } catch (_) {
      // A damaged file means signing in again, not an app that cannot start.
      return const AppState();
    }
  }

  Future<void> save(AppState s) async {
    await directory.create(recursive: true);
    final saved = [
      for (final a in s.savedAccounts) a,
      if (s.account != null && !s.savedAccounts.any((a) => a.id == s.account!.id))
        s.account!,
    ];
    // Write beside it, then swap, so a crash cannot leave half a file.
    final temp = File('${_file.path}.tmp');
    await temp.writeAsString(
      jsonEncode({
        'account': s.account?.toJson(),
        'savedAccounts': [for (final a in saved) a.toJson()],
        'theme': s.theme,
        'accent': s.accent,
        'dynamicAccent': s.dynamicAccent,
        'backgroundTheme': s.backgroundTheme,
        'ambientGlow': s.ambientGlow,
      }),
      flush: true,
    );
    await temp.rename(_file.path);
  }
}

abstract interface class TokenStore {
  Future<Tokens?> read(String accountId);
  Future<void> write(String accountId, Tokens tokens);
  Future<void> delete(String accountId);
}

/// Keeps tokens in the operating system's protected storage.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore([this._storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage _storage;
  String _key(String id) => 'tokens_$id';

  @override
  Future<Tokens?> read(String accountId) async {
    try {
      final text = await _storage.read(key: _key(accountId));
      return text == null ? null : Tokens.fromJson(jsonDecode(text) as Json);
    } catch (_) {
      // Unreadable, for example after restoring a backup: sign in again.
      return null;
    }
  }

  @override
  Future<void> write(String accountId, Tokens tokens) =>
      _storage.write(key: _key(accountId), value: jsonEncode(tokens.toJson()));

  @override
  Future<void> delete(String accountId) =>
      _storage.delete(key: _key(accountId));
}
