import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../design/theme.dart';
import '../downloads/download_manager.dart';
import '../downloads/download_notice.dart';
import '../features/library/library_queries.dart';
import '../features/profile/notes_sync.dart';
import '../features/profile/profile_pictures.dart';
import '../features/trending/audible_charts.dart';
import '../sync/library_store.dart';
import '../sync/library_sync.dart';
import '../playback/android_media.dart';
import '../playback/audio_engine.dart';
import '../playback/book_player.dart';
import '../playback/car_library.dart';
import '../playback/media_controls.dart';
import '../sync/live_updates.dart';
import '../sync/progress_store.dart';
import '../sync/progress_sync.dart';
import '../sync/stats_sync.dart';
import 'account.dart';
import 'api/abs_client.dart';
import 'api/server_probe.dart';
import 'covers.dart';
import 'db/database.dart';

/// Everything that belongs to one signed-in account.
class Session {
  Session({
    required this.account,
    required this.client,
    required this.db,
    required this.covers,
    required this.signInExpired,
    required Directory downloadFolder,
    AudioEngine Function() createEngine = createAudioEngine,
    this._android,
  }) : queries = LibraryQueries(db),
       sync = LibrarySync(client, LibraryStore(db)) {
    progress = ProgressSync(
      client,
      ProgressStore(db),
      onSent: () {
        unawaited(_deleteFinished());
        unawaited(stats.refresh());
        unawaited(_maybeAutoDownloadNext());
      },
    );
    stats = StatsSync(client, db);
    pictures = ProfilePictures(
      client,
      progress.store,
      Directory(p.join(downloadFolder.parent.path, 'profile')),
    );
    notesSync = NotesSync(client, db);
    downloads = DownloadManager(
      db: db,
      client: client,
      ensureDetails: sync.ensureDetails,
      folder: downloadFolder,
      fetchCover: (item) => covers.get(item.id, item.updatedAt),
      releaseFiles: (id) => player.releaseFiles(id),
    );
    player = BookPlayer(
      db: db,
      client: client,
      sync: progress,
      ensureDetails: sync.ensureDetails,
      createEngine: createEngine,
      localBook: downloads.local,
      isOnline: () => !offline.value,
    );
    if (Platform.isWindows) {
      _media = MediaControls(
        player,
        (item) => covers.get(item.id, item.updatedAt),
      );
    }
    if (_android case final android?) {
      android.attach(
        player,
        (item) => covers.get(item.id, item.updatedAt),
        car: CarLibrary(
          queries,
          covers.get,
          charts: AudibleCharts(),
          progress: ProgressStore(db),
        ),
        signInExpired: () => signInExpired.value,
      );
      _notice = DownloadNotice(downloads);
      _shakeSub = const EventChannel('audiobooks/shake')
          .receiveBroadcastStream()
          .listen(
            (_) {
              if (player.shakeToExtend && player.sleep != null) {
                player.extendSleep(const Duration(minutes: 15));
                unawaited(HapticFeedback.mediumImpact());
              }
            },
            onError: (_) {},
          );
    }
    live = LiveUpdates(
      client,
      sync,
      // Anything saved while offline can go out now.
      onConnected: () {
        unawaited(progress.push());
        unawaited(pictures.sync());
        unawaited(notesSync.sync());
        downloads.retryNow();
      },
      onPlaylist: (name) {
        if (name == ProfilePictures.listName) unawaited(pictures.sync());
        if (name == NotesSync.listName) unawaited(notesSync.sync());
      },
      onProgressEvent: (itemId, payload) {
        final inner = payload['data'];
        final pos = inner is Map ? inner['currentTime'] : payload['currentTime'];
        player.noteRemotePlayback(
          itemId,
          remotePosition: pos is num ? pos.toDouble() : null,
        );
      },
    );
    live.connected.addListener(_connectionChanged);
  }

  final Account account;
  final AbsClient client;
  final AppDatabase db;
  final CoverStore covers;
  final LibraryQueries queries;
  final LibrarySync sync;
  late final LiveUpdates live;
  late final ProgressSync progress;
  late final StatsSync stats;
  late final ProfilePictures pictures;
  late final NotesSync notesSync;
  late final BookPlayer player;
  late final DownloadManager downloads;
  MediaControls? _media;
  final AndroidMedia? _android;
  DownloadNotice? _notice;
  StreamSubscription<dynamic>? _shakeSub;

  /// True once there has been no connection for a few seconds, so a short gap
  /// does not make the screen flicker.
  final offline = ValueNotifier(false);
  Timer? _offlineSoon;

  /// True when the server no longer accepts the saved sign-in. The cached
  /// library stays usable.
  final ValueNotifier<bool> signInExpired;

  void start() {
    unawaited(player.restore());
    unawaited(downloads.start());
    _connectionChanged();
    if (signInExpired.value) return;
    unawaited(progress.push());
    unawaited(sync.syncAll());
    unawaited(pictures.sync());
    unawaited(notesSync.sync());
    live.start();
  }

  void _connectionChanged() {
    _offlineSoon?.cancel();
    if (live.connected.value) {
      offline.value = false;
    } else {
      _offlineSoon = Timer(
        const Duration(seconds: 5),
        () => offline.value = true,
      );
    }
  }

  static const deleteFinishedKey = 'delete_finished';
  static const deleteFinishedDaysKey = 'delete_finished_days';
  static const maxStorageGbKey = 'max_storage_gb';
  static const autoDownloadNextKey = 'auto_download_next';
  static const wifiOnlyDownloadsKey = 'wifi_only_downloads';
  static const dailyGoalMinutesKey = 'daily_goal_minutes';
  static const yearlyGoalBooksKey = 'yearly_goal_books';

  Future<void> _deleteFinished() async {
    if (await progress.store.setting(deleteFinishedKey) == '1') {
      final days =
          int.tryParse(await progress.store.setting(deleteFinishedDaysKey) ?? '') ??
          0;
      await downloads.deleteFinished(
        except: player.book?.item.id,
        olderThanDays: days,
      );
    }
    final capGb =
        int.tryParse(await progress.store.setting(maxStorageGbKey) ?? '') ?? 0;
    if (capGb > 0) {
      await downloads.enforceSizeCap(
        capGb * 1024 * 1024 * 1024,
        except: player.book?.item.id,
      );
    }
  }

  Future<void> _maybeAutoDownloadNext() async {
    if (await progress.store.setting(autoDownloadNextKey) != '1') return;
    if (await progress.store.setting(wifiOnlyDownloadsKey) == '1' &&
        !Platform.isWindows) {
      // On mobile, skip automatic queueing when offline / unknown Wi-Fi state.
      if (offline.value) return;
    }
    final nextId = await queries.firstPlannedNotDownloaded();
    if (nextId != null) await downloads.add(nextId);
  }

  /// Saves the position and tries to send it, but does not wait long.
  Future<void> beforeExit() async {
    await player.pause();
    await progress.push().timeout(
      const Duration(seconds: 2),
      onTimeout: () => false,
    );
  }

  Future<void> dispose() async {
    _offlineSoon?.cancel();
    live.connected.removeListener(_connectionChanged);
    await _shakeSub?.cancel();
    pictures.dispose();
    notesSync.dispose();
    _media?.dispose();
    _notice?.dispose();
    _android?.detach(player);
    live.dispose();
    await downloads.dispose();
    await player.shutDown();
    final stopped = progress.dispose();
    final counted = stats.dispose();
    sync.dispose();
    await covers.close();
    client.close();
    await stopped;
    await counted;
    await pictures.idle;
    await notesSync.idle;
    await queries.close();
    await db.close();
  }
}

/// What the app needs from the outside world. Replaced in tests.
class Services {
  const Services({
    required this.directory,
    required this.tokens,
    this.openDatabase = AppDatabase.file,
    this.autoStart = true,
    this.createEngine = createAudioEngine,
    this.android,
  });

  final Directory directory;
  final TokenStore tokens;
  final AppDatabase Function(File) openDatabase;
  final bool autoStart;
  final AudioEngine Function() createEngine;

  /// Only on Android.
  final AndroidMedia? android;

  AppStateStore get state => AppStateStore(directory);
}

final servicesProvider = Provider<Services>(
  (_) => throw UnimplementedError('set in main'),
);

/// The state read from disk before the first frame.
final initialStateProvider = Provider<({AppState state, Tokens? tokens})>(
  (_) => (state: const AppState(), tokens: null),
);

final themeProvider = NotifierProvider<ThemeSetting, String>(ThemeSetting.new);

final savedAccountsProvider =
    NotifierProvider<SavedAccountsNotifier, List<Account>>(
      SavedAccountsNotifier.new,
    );

class SavedAccountsNotifier extends Notifier<List<Account>> {
  @override
  List<Account> build() => ref.read(initialStateProvider).state.savedAccounts;

  void setAll(List<Account> accounts) => state = accounts;
}

class ThemeSetting extends Notifier<String> {
  @override
  String build() => ref.read(initialStateProvider).state.theme;

  Future<void> set(String value) async {
    state = value;
    await ref
        .read(servicesProvider)
        .state
        .save(
          AppState(
            account: ref.read(sessionProvider)?.account,
            savedAccounts: ref.read(savedAccountsProvider),
            theme: value,
            accent: ref.read(accentProvider).name,
            dynamicAccent: ref.read(dynamicAccentProvider),
            backgroundTheme: ref.read(backgroundThemeProvider).name,
            ambientGlow: ref.read(ambientGlowProvider),
          ),
        );
  }
}

final accentProvider = NotifierProvider<AccentSetting, AccentPreset>(
  AccentSetting.new,
);

class AccentSetting extends Notifier<AccentPreset> {
  @override
  AccentPreset build() =>
      AccentPreset.byNameOrClassic(ref.read(initialStateProvider).state.accent);

  Future<void> set(AccentPreset value) async {
    state = value;
    await ref
        .read(servicesProvider)
        .state
        .save(
          AppState(
            account: ref.read(sessionProvider)?.account,
            savedAccounts: ref.read(savedAccountsProvider),
            theme: ref.read(themeProvider),
            accent: value.name,
            dynamicAccent: ref.read(dynamicAccentProvider),
            backgroundTheme: ref.read(backgroundThemeProvider).name,
            ambientGlow: ref.read(ambientGlowProvider),
          ),
        );
  }
}

final dynamicAccentProvider = NotifierProvider<DynamicAccentSetting, bool>(
  DynamicAccentSetting.new,
);

class DynamicAccentSetting extends Notifier<bool> {
  @override
  bool build() => ref.read(initialStateProvider).state.dynamicAccent;

  Future<void> set(bool value) async {
    state = value;
    await ref
        .read(servicesProvider)
        .state
        .save(
          AppState(
            account: ref.read(sessionProvider)?.account,
            savedAccounts: ref.read(savedAccountsProvider),
            theme: ref.read(themeProvider),
            accent: ref.read(accentProvider).name,
            dynamicAccent: value,
            backgroundTheme: ref.read(backgroundThemeProvider).name,
            ambientGlow: ref.read(ambientGlowProvider),
          ),
        );
  }
}

final backgroundThemeProvider =
    NotifierProvider<BackgroundThemeSetting, BackgroundTheme>(
      BackgroundThemeSetting.new,
    );

class BackgroundThemeSetting extends Notifier<BackgroundTheme> {
  @override
  BackgroundTheme build() => BackgroundTheme.byNameOrStandard(
    ref.read(initialStateProvider).state.backgroundTheme,
  );

  Future<void> set(BackgroundTheme value) async {
    state = value;
    await ref
        .read(servicesProvider)
        .state
        .save(
          AppState(
            account: ref.read(sessionProvider)?.account,
            savedAccounts: ref.read(savedAccountsProvider),
            theme: ref.read(themeProvider),
            accent: ref.read(accentProvider).name,
            dynamicAccent: ref.read(dynamicAccentProvider),
            backgroundTheme: value.name,
            ambientGlow: ref.read(ambientGlowProvider),
          ),
        );
  }
}

final ambientGlowProvider = NotifierProvider<AmbientGlowSetting, bool>(
  AmbientGlowSetting.new,
);

class AmbientGlowSetting extends Notifier<bool> {
  @override
  bool build() => ref.read(initialStateProvider).state.ambientGlow;

  Future<void> set(bool value) async {
    state = value;
    await ref
        .read(servicesProvider)
        .state
        .save(
          AppState(
            account: ref.read(sessionProvider)?.account,
            savedAccounts: ref.read(savedAccountsProvider),
            theme: ref.read(themeProvider),
            accent: ref.read(accentProvider).name,
            dynamicAccent: ref.read(dynamicAccentProvider),
            backgroundTheme: ref.read(backgroundThemeProvider).name,
            ambientGlow: value,
          ),
        );
  }
}

final sessionProvider = NotifierProvider<SessionController, Session?>(
  SessionController.new,
);

class SessionController extends Notifier<Session?> {
  @override
  Session? build() {
    final initial = ref.read(initialStateProvider);
    final account = initial.state.account;
    return account == null ? null : _open(account, initial.tokens);
  }

  Session _open(Account account, Tokens? tokens) {
    final services = ref.read(servicesProvider);
    final folder = Directory(p.join(services.directory.path, account.id))
      ..createSync(recursive: true);
    final expired = ValueNotifier(tokens == null);
    final session = Session(
      account: account,
      signInExpired: expired,
      downloadFolder: Directory(p.join(folder.path, 'downloads')),
      createEngine: services.createEngine,
      android: services.android,
      db: services.openDatabase(File(p.join(folder.path, 'library.sqlite'))),
      covers: CoverStore(
        account.baseUrl,
        Directory(p.join(folder.path, 'covers')),
      ),
      client: AbsClient(
        baseUrl: account.baseUrl,
        tokens: tokens ?? const Tokens(access: ''),
        saveTokens: (t) => services.tokens.write(account.id, t),
        onSignInExpired: () => expired.value = true,
      ),
    );
    if (services.autoStart) session.start();
    return session;
  }

  Future<void> signedIn(ServerInfo server, SignInResult result) async {
    final services = ref.read(servicesProvider);
    final account = Account(
      baseUrl: server.baseUrl,
      userId: result.user['id'] as String,
      username: result.user['username'] as String,
      serverVersion: server.version,
    );
    final saved = [
      account,
      for (final a in ref.read(savedAccountsProvider))
        if (a.id != account.id) a,
    ];
    ref.read(savedAccountsProvider.notifier).setAll(saved);
    await services.tokens.write(account.id, result.tokens);
    await services.state.save(
      AppState(
        account: account,
        savedAccounts: saved,
        theme: ref.read(themeProvider),
        accent: ref.read(accentProvider).name,
        dynamicAccent: ref.read(dynamicAccentProvider),
        backgroundTheme: ref.read(backgroundThemeProvider).name,
        ambientGlow: ref.read(ambientGlowProvider),
      ),
    );
    // Close first: the same account reopens the same database file.
    await _close();
    state = _open(account, result.tokens);
  }

  /// Switches to another saved server/account without signing out of it.
  Future<void> switchAccount(Account account) async {
    if (state?.account.id == account.id) return;
    final services = ref.read(servicesProvider);
    await state?.beforeExit();
    final tokens = await services.tokens.read(account.id);
    await services.state.save(
      AppState(
        account: account,
        savedAccounts: ref.read(savedAccountsProvider),
        theme: ref.read(themeProvider),
        accent: ref.read(accentProvider).name,
        dynamicAccent: ref.read(dynamicAccentProvider),
        backgroundTheme: ref.read(backgroundThemeProvider).name,
        ambientGlow: ref.read(ambientGlowProvider),
      ),
    );
    await _close();
    state = _open(account, tokens);
  }

  /// Opens the Connect screen to add another server while keeping saved logins.
  Future<void> addServer() async {
    await state?.beforeExit();
    await _close();
  }

  /// Ends the session here and on the server. The cached library stays on
  /// disk, so signing back in is quick.
  Future<void> signOut() async {
    final session = state;
    if (session == null) return;
    final services = ref.read(servicesProvider);
    // What was listened to belongs on the server before the sign-in ends.
    await session.beforeExit();
    await session.client.signOut().timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
    await services.tokens.delete(session.account.id);
    final remaining = [
      for (final a in ref.read(savedAccountsProvider))
        if (a.id != session.account.id) a,
    ];
    ref.read(savedAccountsProvider.notifier).setAll(remaining);
    await services.state.save(
      AppState(
        savedAccounts: remaining,
        theme: ref.read(themeProvider),
        accent: ref.read(accentProvider).name,
        dynamicAccent: ref.read(dynamicAccentProvider),
        backgroundTheme: ref.read(backgroundThemeProvider).name,
        ambientGlow: ref.read(ambientGlowProvider),
      ),
    );
    await _close();
  }

  Future<void> _close() async {
    final old = state;
    if (old == null) return;
    state = null;
    // Let screens let go of the old session before it is torn down.
    await Future<void>.delayed(Duration.zero);
    await old.dispose();
  }
}
