import 'dart:async';
import 'dart:ui' show AppExitResponse, ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'core/session.dart';
import 'design/theme.dart';
import 'design/widgets.dart';
import 'features/connect/connect_screen.dart';
import 'features/downloads/downloads_screen.dart';
import 'features/home/home_screen.dart';
import 'features/library/cover.dart';
import 'features/library/library_queries.dart';
import 'features/library/library_screen.dart';
import 'features/library/shelf_actions.dart';
import 'features/library/shelf_screen.dart';
import 'features/player/mini_player.dart';
import 'features/player/now_playing_screen.dart';
import 'features/player/player_keys.dart';
import 'features/profile/profile_screen.dart';
import 'features/recommended/recommended_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/trending/trending_screen.dart';

class AudiobooksApp extends ConsumerWidget {
  const AudiobooksApp({this.updateFailed = false, super.key});

  /// True after an update that had to be undone.
  final bool updateFailed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final accent = ref.watch(accentProvider);
    final background = ref.watch(backgroundThemeProvider);
    return MaterialApp(
      title: 'Audiobooks',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(
        Brightness.light,
        accent: accent,
        background: background,
      ),
      darkTheme: buildTheme(
        Brightness.dark,
        accent: accent,
        background: background,
      ),
      themeMode: ThemeMode.values.byName(ref.watch(themeProvider)),
      builder: (context, child) => _SystemBars(
        child: updateFailed ? _UpdateFailed(child: child!) : child!,
      ),
      home: session == null
          ? const ConnectScreen()
          : Shell(key: ObjectKey(session)),
    );
  }
}

/// Keeps the clock and icons of the phone readable on the app's background.
class _SystemBars extends StatefulWidget {
  const _SystemBars({required this.child});
  final Widget child;

  @override
  State<_SystemBars> createState() => _SystemBarsState();
}

class _SystemBarsState extends State<_SystemBars> {
  late final _lifecycle = AppLifecycleListener(
    // Audio keeps the app alive after it was swiped away. It then comes back
    // in a new window that knows nothing of the colors, while Flutter only
    // sends changes. Sending nothing first makes the next frame a change.
    onResume: () {
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle());
      WidgetsBinding.instance.scheduleFrame();
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icons = Theme.of(context).brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        systemNavigationBarColor: context.colors.canvas,
        systemNavigationBarIconBrightness: icons,
      ),
      child: widget.child,
    );
  }
}

/// Bottom tabs on narrow windows, a sidebar on wide ones.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  static const _library = 1, _recommended = 2, _trending = 3;
  static const _profile = 5, _settings = 6;
  static const _places = [
    (Symbols.home_rounded, 'Home'),
    (Symbols.library_books_rounded, 'Library'),
    (Symbols.auto_awesome_rounded, 'Recommended'),
    (Symbols.trending_up_rounded, 'Trending'),
    (Symbols.download_rounded, 'Downloads'),
    (Symbols.person_rounded, 'Profile'),
    // On narrow windows this opens from the profile.
    (Symbols.settings_rounded, 'Settings'),
  ];

  /// Phones have room for five tabs, so two places share one.
  static const _tabs = [0, _library, _recommended, 4, _profile];
  int _index = 0;

  /// Which of the two was open last.
  int _discover = _recommended;

  /// Audible is not contacted before someone wants to see it.
  bool _wantsTrending = false;
  bool? _collapsed;
  bool _compact = false;
  late final AppLifecycleListener _lifecycle;
  PlayerKeys? _keys;

  Future<void> _toggleCompact() async {
    final next = !_compact;
    setState(() => _compact = next);
    try {
      await const MethodChannel('audiobooks/window')
          .invokeMethod<void>('setCompact', {'enabled': next});
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    final session = ref.read(sessionProvider);
    if (session != null) _keys = PlayerKeys(session.player);
    _lifecycle = AppLifecycleListener(
      onExitRequested: () async {
        await ref.read(sessionProvider)?.beforeExit();
        return AppExitResponse.exit;
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _keys?.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (index == _trending && _index != index) TrendingScreen.refresh(ref);
    setState(() {
      _index = index;
      if (index == _recommended || index == _trending) _discover = index;
      if (index == _trending) _wantsTrending = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final page = IndexedStack(
      index: _index,
      children: [
        const HomeScreen(),
        const LibraryScreen(),
        RecommendedScreen(onBrowse: () => _go(_library)),
        if (_wantsTrending) const TrendingScreen() else const SizedBox.shrink(),
        DownloadsScreen(onBrowse: () => _go(_library)),
        ProfileScreen(
          onBrowse: () => _go(_library),
          onSettings: () => _go(_settings),
        ),
        const SettingsScreen(),
      ],
    );
    if (_compact) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Exit compact mode',
                  onPressed: _toggleCompact,
                  icon: const Icon(Symbols.open_in_full_rounded),
                ),
              ),
              const MiniPlayer(),
            ],
          ),
        ),
      );
    }
    final mobile = isMobilePlatform(context);
    if (width < 600) {
      return Scaffold(
        floatingActionButton: const NowPlayingOrb(),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (_index == _recommended || _index == _trending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.s5,
                    Space.s3,
                    Space.s5,
                    0,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: Space.s2,
                      runSpacing: Space.s2,
                      children: [
                        for (final i in const [_recommended, _trending])
                          IntrinsicWidth(
                            child: AppChip(
                              label: _places[i].$2,
                              selected: _index == i,
                              onPressed: () => _go(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(child: page),
              const MiniPlayer(),
            ],
          ),
        ),
        // Five labels side by side leave no room for larger text.
        bottomNavigationBar: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.canvas.withValues(alpha: 0.84),
                  border: Border(
                    top: BorderSide(color: context.colors.separator),
                  ),
                ),
                child: NavigationBar(
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: context.colors.accentSoft,
                  selectedIndex: _tabs.indexOf(switch (_index) {
                    _settings => _profile,
                    _trending => _recommended,
                    final i => i,
                  }),
                  onDestinationSelected: (i) =>
                      _go(_tabs[i] == _recommended ? _discover : _tabs[i]),
                  destinations: [
                    for (final i in _tabs)
                      NavigationDestination(
                        icon: Icon(_places[i].$1),
                        label: i == _recommended ? 'Discover' : _places[i].$2,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    final collapsed = _collapsed ?? width < 1024;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              width: collapsed ? 72 : 240,
              decoration: BoxDecoration(
                color: context.colors.sidebar,
                border: Border(
                  right: BorderSide(color: context.colors.separator),
                ),
              ),
              padding: const EdgeInsets.all(Space.s3),
              child: Column(
                children: [
                  _SideItem(
                    icon: Symbols.dock_to_right_rounded,
                    label: collapsed ? 'Show sidebar' : 'Hide sidebar',
                    showLabel: false,
                    selected: false,
                    onPressed: () => setState(() => _collapsed = !collapsed),
                  ),
                  for (final (i, (icon, label)) in _places.indexed) ...[
                    if (i == _settings) ...[
                      if (!collapsed)
                        const Expanded(child: _SidebarShelves())
                      else
                        const Spacer(),
                      if (mobile) _PlayingSideItem(showLabel: !collapsed),
                      if (!mobile)
                        _SideItem(
                          icon: Symbols.picture_in_picture_alt_rounded,
                          label: 'Mini window',
                          showLabel: !collapsed,
                          selected: false,
                          onPressed: () => _toggleCompact(),
                        ),
                    ],
                    _SideItem(
                      icon: icon,
                      label: label,
                      showLabel: !collapsed,
                      selected: _index == i,
                      onPressed: () => _go(i),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: page),
                  const MiniPlayer(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact Now Playing item inside the sidebar rail on mobile foldables/tablets
/// so users can reopen the full player with one tap and no floating overlay.
class _PlayingSideItem extends ConsumerWidget {
  const _PlayingSideItem({required this.showLabel});
  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    if (player == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final book = player.book;
        if (book == null) return const SizedBox.shrink();
        final ringColor = player.playing
            ? context.colors.accent
            : context.colors.textTertiary;
        final thumb = SizedBox.square(
          dimension: 28,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: ValueListenableBuilder(
                  valueListenable: player.position,
                  builder: (context, position, _) => CircularProgressIndicator(
                    value: book.duration > 0
                        ? (position / book.duration).clamp(0.0, 1.0)
                        : 0,
                    strokeWidth: 2,
                    color: ringColor,
                    backgroundColor: context.colors.separator,
                  ),
                ),
              ),
              ClipOval(
                child: SizedBox.square(
                  dimension: 22,
                  child: Cover(
                    itemId: book.item.id,
                    version: book.item.updatedAt,
                    hasCover: book.item.hasCover,
                    radius: 11,
                  ),
                ),
              ),
            ],
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: Space.s1),
          child: Tooltip(
            message: showLabel ? '' : book.item.title,
            excludeFromSemantics: true,
            child: Pressable(
              label: 'Open player, ${book.item.title}',
              onPressed: () => unawaited(openNowPlaying(context)),
              child: SizedBox(
                height: 40,
                width: double.infinity,
                child: ClipRect(
                  child: Row(
                    mainAxisAlignment: showLabel
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      if (showLabel) const SizedBox(width: Space.s2),
                      thumb,
                      if (showLabel)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: Space.s3),
                            child: Text(
                              book.item.title,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.callout.copyWith(
                                color: context.colors.accent,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.icon,
    required this.label,
    required this.showLabel,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool showLabel, selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.onAccentSoft : context.colors.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Tooltip(
        message: showLabel ? '' : label,
        excludeFromSemantics: true,
        child: Pressable(
          label: label,
          selected: selected,
          color: selected ? context.colors.accentSoft : null,
          onPressed: onPressed,
          child: SizedBox(
            height: 36,
            width: double.infinity,
            child: ClipRect(
              child: Row(
                children: [
                  const SizedBox(width: Space.s3),
                  Icon(icon, size: 20, color: color),
                  if (showLabel)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: Space.s3),
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.clip,
                          style: context.type.callout.copyWith(color: color),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Says once that an update was undone, above whatever is on screen.
class _UpdateFailed extends StatefulWidget {
  const _UpdateFailed({required this.child});
  final Widget child;

  @override
  State<_UpdateFailed> createState() => _UpdateFailedState();
}

class _UpdateFailedState extends State<_UpdateFailed> {
  bool _shown = true;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (_shown)
        Material(
          color: context.colors.raised,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s4,
              vertical: Space.s2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'The update did not work, so the previous version is '
                    'still in use. Close other Audiobooks windows and try '
                    'again.',
                    style: context.type.callout,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _shown = false),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        ),
      Expanded(child: widget.child),
    ],
  );
}

class _SidebarShelves extends ConsumerWidget {
  const _SidebarShelves();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shelves = ref.watch(shelvesListProvider).value ?? const [];
    return Padding(
      padding: const EdgeInsets.only(top: Space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.s3,
              0,
              Space.s1,
              Space.s1,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Shelves & Collections',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.caption.copyWith(
                      color: context.colors.textTertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'New shelf or collection',
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  onPressed: () =>
                      unawaited(showCreateShelfDialog(context, ref)),
                  icon: Icon(
                    Symbols.add_rounded,
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: shelves.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s3,
                      vertical: Space.s1,
                    ),
                    child: Text(
                      'No shelves yet',
                      style: context.type.caption.copyWith(
                        color: context.colors.textTertiary,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: shelves.length,
                    itemBuilder: (context, i) {
                      final shelf = shelves[i];
                      return _SideItem(
                        icon: shelf.kind == 'collection'
                            ? Symbols.collections_bookmark_rounded
                            : Symbols.queue_music_rounded,
                        label: shelf.name,
                        showLabel: true,
                        selected: false,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ShelfScreen(shelf: shelf),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
