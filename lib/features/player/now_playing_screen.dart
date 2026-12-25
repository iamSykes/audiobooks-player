import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../playback/book_player.dart';
import '../library/cover.dart';
import '../library/library_queries.dart';
import '../library/library_screen.dart' show openBook;
import 'car_mode_screen.dart';
import 'cover_palette.dart';
import 'mini_player.dart';
import 'player_controls.dart';
import 'player_route.dart';

final _bookBookmarksProvider = StreamProvider.autoDispose
    .family<List<BookmarkRow>, String>(
      (ref, itemId) =>
          ref.watch(queriesProvider)?.bookmarks(itemId) ?? const Stream.empty(),
    );

Future<void> openNowPlaying(BuildContext context) {
  final still = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(
    context,
  ).push(PlayerRoute(still: still, builder: (_) => const NowPlayingScreen()));
}

class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final session = ref.watch(sessionProvider);
    if (player == null || session == null) return const SizedBox.shrink();
    final light = Theme.of(context).brightness == Brightness.light;
    void close() => unawaited(Navigator.of(context).maybePop());
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: ListenableBuilder(
          listenable: player,
          builder: (context, _) {
            final book = player.book;
            if (book == null) return const Scaffold();
            final useDynamic = ref.watch(dynamicAccentProvider);
            final baseDark = buildTheme(
              Brightness.dark,
              accent: ref.watch(accentProvider),
            );
            return FutureBuilder<CoverHues>(
              future: useDynamic ? huesFor(session, book.item) : null,
              builder: (context, snap) {
                final hue = snap.data?.firstOrNull;
                final dynamicColor = hue == null
                    ? null
                    : oklch(0.72, math.max(0.11, hue.$2 * 1.4), hue.$1);
                final playerTheme = dynamicColor == null
                    ? baseDark
                    : baseDark.copyWith(
                        colorScheme: baseDark.colorScheme.copyWith(
                          primary: dynamicColor,
                          secondary: dynamicColor,
                        ),
                      );
                return Theme(
                  // Always light text: the backdrop is dark on any cover.
                  data: playerTheme,
                  child: Builder(
                    builder: (context) => Scaffold(
                      body: Backdrop(
                        session: session,
                        item: book.item,
                        light: light,
                        child: SafeArea(
                          child: IconTheme.merge(
                            data: const IconThemeData(color: Colors.white),
                            child: DefaultTextStyle.merge(
                              style: const TextStyle(color: Colors.white),
                              child: SwipeToClose(
                                child: _content(context, player, book, close),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    BookPlayer player,
    LoadedBook book,
    VoidCallback close,
  ) => LayoutBuilder(
    builder: (context, box) {
      final size = MediaQuery.sizeOf(context);
      final hinges = MediaQuery.displayFeaturesOf(context).where(
        (f) =>
            f.type == ui.DisplayFeatureType.hinge ||
            f.type == ui.DisplayFeatureType.fold,
      );
      ui.DisplayFeature? horizontalHinge;
      ui.DisplayFeature? verticalHinge;
      for (final h in hinges) {
        if (h.bounds.width > h.bounds.height &&
            h.bounds.top > 120 &&
            h.bounds.bottom < size.height - 120) {
          horizontalHinge = h;
        } else if (h.bounds.height >= h.bounds.width &&
            h.bounds.left > 160 &&
            h.bounds.right < size.width - 160) {
          verticalHinge = h;
        }
      }
      if (horizontalHinge != null) {
        return _TabletopPlayer(player, book, close, hinge: horizontalHinge);
      }
      if (verticalHinge != null || box.maxWidth >= 680) {
        return _WidePlayer(player, book, close, verticalHinge: verticalHinge);
      }
      final header = Padding(
        padding: const EdgeInsets.all(Space.s2),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Close player',
              onPressed: close,
              icon: const Icon(Symbols.keyboard_arrow_down_rounded, size: 30),
            ),
            Expanded(
              child: Center(
                child: _ChapterPill(
                  player,
                  book,
                  onTap: () => _showLists(context, player),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Chapters and bookmarks',
              onPressed: () => _showLists(context, player),
              icon: const Icon(Symbols.format_list_bulleted_rounded),
            ),
          ],
        ),
      );
      final cover = math.min(
        300.0,
        math.min(box.maxWidth - 64, box.maxHeight * 0.42),
      );
      return Column(
        children: [
          header,
          Expanded(
            child: Center(
              child: PullToClose(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Space.s6,
                    0,
                    Space.s6,
                    Space.s6,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        _BigCover(player, book, size: math.max(120, cover)),
                        const SizedBox(height: Space.s8),
                        _Controls(player, book),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  void _showLists(BuildContext context, BookPlayer player) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.colors.raised,
        builder: (context) => Theme(
          data: buildTheme(Brightness.dark),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: PlayerLists(
                player,
                onChosen: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Half-folded horizontal hinge (Flex / Tabletop mode): cover on top half,
/// transport controls on the flat bottom half.
class _TabletopPlayer extends StatelessWidget {
  const _TabletopPlayer(this.player, this.book, this.close, {required this.hinge});
  final BookPlayer player;
  final LoadedBook book;
  final VoidCallback close;
  final ui.DisplayFeature hinge;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final topHeight = (hinge.bounds.top - topPad).clamp(160.0, double.infinity);
    final gap = math.max(Space.s4, hinge.bounds.height);
    return Column(
      children: [
        SizedBox(
          height: topHeight,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(Space.s2),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close player',
                      onPressed: close,
                      icon: const Icon(
                        Symbols.keyboard_arrow_down_rounded,
                        size: 30,
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: _ChapterPill(
                          player,
                          book,
                          onTap: () => unawaited(
                            showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              backgroundColor: context.colors.raised,
                              builder: (context) => Theme(
                                data: buildTheme(Brightness.dark),
                                child: SizedBox(
                                  height:
                                      MediaQuery.sizeOf(context).height * 0.6,
                                  child: Padding(
                                    padding: const EdgeInsets.all(Space.s4),
                                    child: PlayerLists(
                                      player,
                                      onChosen: () =>
                                          Navigator.of(context).pop(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Chapters and bookmarks',
                      onPressed: () => unawaited(
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          useSafeArea: true,
                          backgroundColor: context.colors.raised,
                          builder: (context) => Theme(
                            data: buildTheme(Brightness.dark),
                            child: SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.6,
                              child: Padding(
                                padding: const EdgeInsets.all(Space.s4),
                                child: PlayerLists(
                                  player,
                                  onChosen: () => Navigator.of(context).pop(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      icon: const Icon(Symbols.format_list_bulleted_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, box) => _BigCover(
                      player,
                      book,
                      size: math.max(
                        120,
                        math.min(300.0, math.min(box.maxWidth - 48, box.maxHeight - 16)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: gap),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.s6,
                vertical: Space.s3,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _Controls(player, book),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fills the window with the cover and the controls. Chapters and bookmarks
/// sit beside it on foldables/desktops, or further down when toggled off.
class _WidePlayer extends ConsumerStatefulWidget {
  const _WidePlayer(
    this.player,
    this.book,
    this.close, {
    this.verticalHinge,
  });
  final BookPlayer player;
  final LoadedBook book;
  final VoidCallback close;
  final ui.DisplayFeature? verticalHinge;

  @override
  ConsumerState<_WidePlayer> createState() => _WidePlayerState();
}

class _WidePlayerState extends ConsumerState<_WidePlayer> {
  late final _scroll = ScrollController()..addListener(_scrolled);
  final _inLists = ValueNotifier(false);
  final _top = GlobalKey(), _tabs = GlobalKey();
  _PlayerTab _tab = _PlayerTab.chapters;
  bool? _drawerOpen;

  @override
  void dispose() {
    _scroll.dispose();
    _inLists.dispose();
    super.dispose();
  }

  /// Scrolls down to the chapter that is playing.
  Future<void> _showChapter() async {
    if (_tab != _PlayerTab.chapters) {
      setState(() => _tab = _PlayerTab.chapters);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    final chapter = widget.player.chapter;
    final tabs = _tabs.currentContext?.size?.height ?? 0;
    final to =
        (_top.currentContext?.size?.height ??
            _scroll.position.viewportDimension) +
        (chapter < 2 ? 0 : tabs + (chapter - 1) * PlayerLists.rowHeight);
    await _go(math.min(to, _scroll.position.maxScrollExtent));
  }

  Future<void> _go(double to) async {
    if (MediaQuery.disableAnimationsOf(context)) return _scroll.jumpTo(to);
    await _scroll.animateTo(
      to,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrolled() {
    final top = _top.currentContext?.size?.height ?? double.infinity;
    final tabs = _tabs.currentContext?.size?.height ?? 0;
    _inLists.value = _scroll.offset >= top + tabs;
  }

  /// The tabs stay within reach in a long list.
  Widget _tabsAbove(BookPlayer player, LoadedBook book) => ValueListenableBuilder(
    valueListenable: _inLists,
    builder: (context, inLists, _) => !inLists
        ? _ChapterPill(player, book, onTap: _showChapter)
        : _ListTabs(
            selected: _tab,
            onChanged: (v) {
              if (v == _tab) return;
              _scroll.jumpTo(_top.currentContext?.size?.height ?? 0);
              setState(() => _tab = v);
            },
          ),
  );

  /// Back up to the controls after choosing from a list.
  void _chosen() => unawaited(_go(0));

  @override
  Widget build(BuildContext context) {
    final player = widget.player, book = widget.book;
    final bookmarks =
        ref.watch(_bookBookmarksProvider(book.item.id)).value ?? const [];
    final width = MediaQuery.sizeOf(context).width;
    final hinge = widget.verticalHinge;
    final canDrawer = hinge != null || width >= 740;
    final showDrawer = canDrawer && (_drawerOpen ?? true);
    final drawerWidth = hinge != null
        ? math.max(
            240.0,
            width - hinge.bounds.right - MediaQuery.paddingOf(context).right - Space.s5,
          )
        : width >= 1100
        ? 340.0
        : (width * 0.42).clamp(270.0, 330.0);
    final hingeGap = hinge == null ? 0.0 : math.max(Space.s4, hinge.bounds.width);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(Space.s2),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Close player',
                onPressed: widget.close,
                icon: const Icon(Symbols.keyboard_arrow_down_rounded, size: 30),
              ),
              Expanded(
                child: Center(
                  child: showDrawer
                      ? _ChapterPill(
                          player,
                          book,
                          onTap: () => setState(() => _drawerOpen = false),
                        )
                      : _tabsAbove(player, book),
                ),
              ),
              IconButton(
                tooltip: showDrawer
                    ? 'Hide chapters panel'
                    : 'Chapters and bookmarks',
                onPressed: canDrawer
                    ? () => setState(() => _drawerOpen = !showDrawer)
                    : _showChapter,
                icon: Icon(
                  Symbols.format_list_bulleted_rounded,
                  color: showDrawer
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final sideBySide = box.maxWidth >= 680;
                    final side = sideBySide
                        ? EdgeInsets.symmetric(
                            horizontal:
                                Space.s10 +
                                math.max(0, (box.maxWidth - 1200) / 2),
                          )
                        : const EdgeInsets.symmetric(horizontal: Space.s6);
                    final cover = sideBySide
                        ? math.min(
                            440.0,
                            math.min(box.maxWidth * 0.4, box.maxHeight - 100),
                          )
                        : math.min(
                            300.0,
                            math.min(box.maxWidth - 48, box.maxHeight * 0.40),
                          );
                    return Material(
                      type: MaterialType.transparency,
                      child: PullToClose(
                        child: CustomScrollView(
                          controller: _scroll,
                          slivers: [
                            SliverToBoxAdapter(
                              child: ConstrainedBox(
                                key: _top,
                                constraints: BoxConstraints(
                                  minHeight: box.maxHeight,
                                ),
                                child: Padding(
                                  padding: side.copyWith(
                                    bottom: sideBySide ? Space.s10 : Space.s6,
                                  ),
                                  child: sideBySide
                                      ? Row(
                                          children: [
                                            _BigCover(
                                              player,
                                              book,
                                              size: math.max(160, cover),
                                            ),
                                            const SizedBox(width: Space.s12),
                                            Expanded(
                                              child: _Controls(player, book),
                                            ),
                                          ],
                                        )
                                      : Center(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 460,
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                _BigCover(
                                                  player,
                                                  book,
                                                  size: math.max(140, cover),
                                                ),
                                                const SizedBox(height: Space.s6),
                                                _Controls(player, book),
                                              ],
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            if (!showDrawer) ...[
                              SliverPadding(
                                padding: side,
                                sliver: SliverToBoxAdapter(
                                  child: Padding(
                                    key: _tabs,
                                    padding: const EdgeInsets.only(
                                      bottom: Space.s2,
                                    ),
                                    child: _ListTabs(
                                      selected: _tab,
                                      onChanged: (v) =>
                                          setState(() => _tab = v),
                                    ),
                                  ),
                                ),
                              ),
                              SliverPadding(
                                padding: side.copyWith(bottom: Space.s8),
                                sliver: switch (_tab) {
                                  _PlayerTab.bookmarks =>
                                    _bookmarkList(player, bookmarks),
                                  _PlayerTab.history => SliverToBoxAdapter(
                                    child: SizedBox(
                                      height: 360,
                                      child: _HistoryList(
                                        player,
                                        onChosen: _chosen,
                                      ),
                                    ),
                                  ),
                                  _PlayerTab.queue => SliverToBoxAdapter(
                                    child: SizedBox(
                                      height: 360,
                                      child: _QueueList(
                                        player,
                                        onChosen: _chosen,
                                      ),
                                    ),
                                  ),
                                  _PlayerTab.chapters => ValueListenableBuilder(
                                    valueListenable: player.position,
                                    builder: (context, _, _) => _ChapterList(
                                      player: player,
                                      book: book,
                                      current: player.chapter,
                                      bookmarks: bookmarks,
                                      rowHeight: PlayerLists.rowHeight,
                                      onChosen: _chosen,
                                    ),
                                  ),
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (showDrawer) ...[
                if (hingeGap > 0) SizedBox(width: hingeGap),
                Container(
                  width: drawerWidth,
                  margin: const EdgeInsets.fromLTRB(
                    0,
                    Space.s2,
                    Space.s5,
                    Space.s5,
                  ),
                  padding: const EdgeInsets.all(Space.s4),
                  decoration: BoxDecoration(
                    color: const Color(0x520E1117),
                    borderRadius: BorderRadius.circular(Corner.card),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: PlayerLists(player),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _bookmarkList(BookPlayer player, List<BookmarkRow> saved) {
    if (saved.isEmpty) {
      return const SliverToBoxAdapter(
        child: SizedBox(
          height: 200,
          child: EmptyState('No bookmarks in this book yet.'),
        ),
      );
    }
    return SliverMainAxisGroup(
      slivers: [
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () =>
                    unawaited(_exportBookmarksMarkdown(context, player, saved)),
                icon: const Icon(Symbols.download_rounded, size: 18),
                label: const Text('Export Markdown'),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: saved.length,
            itemBuilder: (context, i) => _bookmarkRow(
              context,
              player,
              saved[i],
              onChosen: _chosen,
            ),
          ),
        ],
      );
  }
}

class _BigCover extends StatelessWidget {
  const _BigCover(this.player, this.book, {required this.size});
  final BookPlayer player;
  final LoadedBook book;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glow = Theme.of(context).colorScheme.primary;
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: player.playing ? 1 : 0.87,
      duration: still ? Duration.zero : const Duration(milliseconds: 550),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: still ? Duration.zero : const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Corner.coverHero),
          boxShadow: player.playing
              ? [
                  BoxShadow(
                    color: glow.withValues(alpha: 0.34),
                    blurRadius: 44,
                    spreadRadius: 2,
                    offset: const Offset(0, 18),
                  ),
                  const BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 28,
                    offset: Offset(0, 16),
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x44000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Cover(
              itemId: book.item.id,
              version: book.item.updatedAt,
              hasCover: book.item.hasCover,
              radius: Corner.coverHero,
              heroTag: 'cover-${book.item.id}',
            ),
          if (player.sleep != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Center(
                child: ValueListenableBuilder<double>(
                  valueListenable: player.position,
                  builder: (_, _, _) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s3,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC0D1016),
                      borderRadius: BorderRadius.circular(Corner.pill),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Symbols.bedtime_rounded,
                          size: 14,
                          fill: 1,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          formatClock(
                            (player.sleepLeft ?? Duration.zero).inSeconds
                                .toDouble(),
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
    );
  }
}

class _ChapterPill extends StatelessWidget {
  const _ChapterPill(this.player, this.book, {required this.onTap});
  final BookPlayer player;
  final LoadedBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: player.position,
    builder: (context, _, _) {
      final idx = player.chapter + 1;
      final total = book.chapters.length;
      return InkWell(
        borderRadius: BorderRadius.circular(Corner.pill),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.s3, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0x28FFFFFF),
            borderRadius: BorderRadius.circular(Corner.pill),
            border: Border.all(color: Colors.white24),
          ),
          child: Text(
            'CH $idx OF $total',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      );
    },
  );
}

class _Controls extends StatelessWidget {
  const _Controls(this.player, this.book);
  final BookPlayer player;
  final LoadedBook book;

  @override
  Widget build(BuildContext context) {
    final undo = player.undoPosition;
    final audioBadges = [
      if (player.voiceBoost) 'Voice',
      if (player.skipSilence) 'Trim',
      if (player.monoAudio) 'Mono',
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left-aligned Apple Books–style metadata block
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Tooltip(
                message: 'About this book',
                excludeFromSemantics: true,
                child: Pressable(
                  label: '${book.item.title}, about this book',
                  onPressed: () {
                    final navigator = Navigator.of(context)..pop();
                    openBook(navigator.context, book.item.id);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (book.item.seriesDisplay != null &&
                          book.item.seriesDisplay!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            book.item.seriesDisplay!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.caption.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      Text(
                        book.item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.title1,
                      ),
                      if (book.item.authorDisplay != null)
                        Text(
                          book.item.authorDisplay!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.callout.copyWith(
                            color: const Color(0xB3FFFFFF),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (audioBadges.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: Space.s2, top: 4),
                child: Wrap(
                  spacing: 4,
                  children: [
                    for (final label in audioBadges)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x28FFFFFF),
                          borderRadius: BorderRadius.circular(Corner.pill),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.s1),
        ValueListenableBuilder(
          valueListenable: player.position,
          builder: (context, _, _) => Text(
            book.chapters[player.chapter].title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.caption.copyWith(
              color: const Color(0x99FFFFFF),
            ),
          ),
        ),
        const SizedBox(height: Space.s4),
        ChapterScrubber(player),
        const SizedBox(height: Space.s3),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous chapter',
              onPressed: player.previousChapter,
              icon: const Icon(Symbols.skip_previous_rounded, fill: 1),
            ),
            SkipButton(player, -player.skipBackSeconds, size: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s3),
              child: PlayButton(
                player,
                size: context.isDesktop ? 64 : 72,
                onDark: true,
              ),
            ),
            SkipButton(player, player.skipForwardSeconds, size: 30),
            IconButton(
              tooltip: 'Next chapter',
              onPressed: player.nextChapter,
              icon: const Icon(Symbols.skip_next_rounded, fill: 1),
            ),
          ],
        ),
        const SizedBox(height: Space.s4),
        // Balanced frosted utility toolbar
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s2,
            vertical: Space.s1,
          ),
          decoration: BoxDecoration(
            color: const Color(0x22FFFFFF),
            borderRadius: BorderRadius.circular(Corner.pill),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SpeedButton(player),
              SleepButton(player),
              BookmarkButton(player),
              IconButton(
                tooltip: 'Car Mode',
                onPressed: () => unawaited(openCarMode(context)),
                icon: const Icon(Symbols.directions_car_rounded, size: 22),
              ),
            ],
          ),
        ),
        // Always takes its space, so nothing jumps when it appears.
        SizedBox(
          height: 44,
          child: player.error != null
              ? Center(
                  child: Text(
                    player.error!,
                    textAlign: TextAlign.center,
                    style: context.type.callout,
                  ),
                )
              : undo == null
              ? null
              : Center(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: player.undo,
                    icon: const Icon(Symbols.undo_rounded, size: 20),
                    label: Text('Back to ${formatClock(undo)}'),
                  ),
                ),
        ),
        if (player.otherPosition != null)
          Container(
            decoration: BoxDecoration(
              color: context.colors.raised,
              borderRadius: BorderRadius.circular(Corner.card),
            ),
            child: OfferBar(player),
          ),
      ],
    );
  }
}

/// Chapters and bookmarks, opened at the current chapter.
class PlayerLists extends ConsumerStatefulWidget {
  const PlayerLists(this.player, {this.onChosen, super.key});
  final BookPlayer player;
  final VoidCallback? onChosen;

  static const rowHeight = 48.0;

  @override
  ConsumerState<PlayerLists> createState() => _PlayerListsState();
}

enum _PlayerTab {
  chapters('Chapters'),
  bookmarks('Bookmarks'),
  history('History'),
  queue('Queue');

  const _PlayerTab(this.label);
  final String label;
}

class _PlayerListsState extends ConsumerState<PlayerLists> {
  late final _scroll = ScrollController(
    initialScrollOffset:
        math.max(0, widget.player.chapter - 1) * PlayerLists.rowHeight,
  );
  _PlayerTab _tab = _PlayerTab.chapters;
  String? _bookId;
  String _bookmarkQuery = '';
  final _bookmarkSearch = TextEditingController();

  @override
  void dispose() {
    _scroll.dispose();
    _bookmarkSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player, book = player.book;
    if (book == null) return const SizedBox.shrink();
    if (_bookId != book.item.id) {
      _bookId = book.item.id;
      _bookmarkQuery = '';
      _bookmarkSearch.clear();
    }
    final bookmarks =
        ref.watch(_bookBookmarksProvider(book.item.id)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ListTabs(
          selected: _tab,
          onChanged: (v) => setState(() => _tab = v),
        ),
        const SizedBox(height: Space.s2),
        Expanded(
          child: Material(
            type: MaterialType.transparency,
            child: switch (_tab) {
              _PlayerTab.chapters => _chapterList(player, book, bookmarks),
              _PlayerTab.bookmarks => _bookmarkList(player, bookmarks),
              _PlayerTab.history => _HistoryList(
                player,
                onChosen: widget.onChosen,
              ),
              _PlayerTab.queue => _QueueList(
                player,
                onChosen: widget.onChosen,
              ),
            },
          ),
        ),
      ],
    );
  }

  Widget _chapterList(
    BookPlayer player,
    LoadedBook book,
    List<BookmarkRow> bookmarks,
  ) => ValueListenableBuilder(
    valueListenable: player.position,
    builder: (context, _, _) => _ChapterList(
      player: player,
      book: book,
      current: player.chapter,
      bookmarks: bookmarks,
      controller: _scroll,
      rowHeight: PlayerLists.rowHeight,
      onChosen: widget.onChosen,
    ),
  );

  Widget _bookmarkList(BookPlayer player, List<BookmarkRow> saved) {
    if (saved.isEmpty) {
      return const EmptyState('No bookmarks in this book yet.');
    }
    final q = _bookmarkQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? saved
        : saved
              .where(
                (b) =>
                    b.title.toLowerCase().contains(q) ||
                    formatClock(b.timeS.toDouble()).toLowerCase().contains(q),
              )
              .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s2),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bookmarkSearch,
                  onChanged: (v) => setState(() => _bookmarkQuery = v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search bookmarks',
                    prefixIcon: const Icon(Symbols.search_rounded, size: 18),
                    suffixIcon: q.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Symbols.close_rounded, size: 18),
                            onPressed: () {
                              _bookmarkSearch.clear();
                              setState(() => _bookmarkQuery = '');
                            },
                          ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Export bookmarks (Markdown)',
                icon: const Icon(Symbols.download_rounded, size: 20),
                onPressed: () => unawaited(
                  _exportBookmarksMarkdown(context, player, saved),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const EmptyState('No bookmarks match that search.')
              : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, i) => _bookmarkRow(
                    context,
                    player,
                    filtered[i],
                    onChosen: widget.onChosen,
                  ),
                ),
        ),
      ],
    );
  }
}

class _ListTabs extends StatelessWidget {
  const _ListTabs({required this.selected, required this.onChanged});
  final _PlayerTab selected;
  final ValueChanged<_PlayerTab> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.s2,
    runSpacing: Space.s2,
    children: [
      for (final tab in _PlayerTab.values)
        IntrinsicWidth(
          child: AppChip(
            label: tab.label,
            selected: selected == tab,
            onPressed: () => onChanged(tab),
          ),
        ),
    ],
  );
}

Future<void> _exportBookmarksMarkdown(
  BuildContext context,
  BookPlayer player,
  List<BookmarkRow> saved,
) async {
  final book = player.book;
  final title = book?.item.title ?? 'Audiobook';
  final author = book?.item.authorDisplay;
  final md = StringBuffer()
    ..writeln('# $title${author == null ? '' : ' — $author'}')
    ..writeln()
    ..writeln('## Bookmarks & Notes')
    ..writeln();
  for (final b in saved) {
    md.writeln('- **${formatClock(b.timeS.toDouble())}** — ${b.title}');
  }
  await Clipboard.setData(ClipboardData(text: md.toString()));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text('Copied ${saved.length} bookmarks as Markdown.'),
      ),
    );
}

Future<void> _showQuoteCard(
  BuildContext context,
  BookPlayer player,
  BookmarkRow b,
) async {
  final book = player.book;
  if (book == null) return;
  final chIdx = book.chapterAt(b.timeS.toDouble());
  final chapterTitle = book.chapters[chIdx].title;
  final stamp = formatClock(b.timeS.toDouble());
  final quoteText = '"${b.title}"\n— ${book.item.title}'
      '${book.item.authorDisplay == null ? '' : ', ${book.item.authorDisplay}'}'
      ' ($chapterTitle, $stamp)';
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF14181F),
      content: Container(
        width: 340,
        padding: const EdgeInsets.all(Space.s5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF232B38), Color(0xFF111419)],
          ),
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              book.item.title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: Space.s3),
            Text(
              b.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
            const SizedBox(height: Space.s4),
            Text(
              [
                ?book.item.authorDisplay,
                chapterTitle,
                stamp,
              ].join(' · '),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => unawaited(
            Clipboard.setData(ClipboardData(text: quoteText)),
          ),
          child: const Text('Copy quote'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

Widget _bookmarkRow(
  BuildContext context,
  BookPlayer player,
  BookmarkRow b, {
  VoidCallback? onChosen,
}) => _Row(
  title: b.title,
  time: formatClock(b.timeS.toDouble()),
  onPressed: () {
    unawaited(player.seek(b.timeS.toDouble(), undoable: true));
    onChosen?.call();
  },
  trailing: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Quote card',
        icon: const Icon(Symbols.format_quote_rounded, size: 18),
        onPressed: () => unawaited(_showQuoteCard(context, player, b)),
      ),
      IconButton(
        tooltip: 'Copy bookmark',
        icon: const Icon(Symbols.content_copy_rounded, size: 18),
        onPressed: () => unawaited(
          Clipboard.setData(
            ClipboardData(
              text: '${formatClock(b.timeS.toDouble())} — ${b.title}',
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: 'Delete bookmark',
        icon: const Icon(Symbols.delete_rounded, size: 20),
        onPressed: () => player.sync.deleteBookmark(b.itemId, b.timeS),
      ),
    ],
  ),
);

/// Chronological Listening Log so accidental jumps or falling asleep can be
/// undone in one tap.
class _HistoryList extends StatelessWidget {
  const _HistoryList(this.player, {this.onChosen});
  final BookPlayer player;
  final VoidCallback? onChosen;

  String _timeAgo(int atMs) {
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(atMs),
    );
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) {
      final log = player.listeningLog;
      if (log.isEmpty) {
        return const EmptyState('No listening events recorded yet.');
      }
      return Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => unawaited(player.clearListeningLog()),
              child: const Text('Clear log'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: log.length,
              itemBuilder: (context, i) {
                final e = log[i];
                return _Row(
                  title: '${e.label} · ${_timeAgo(e.atMs)}',
                  time: formatClock(e.positionS),
                  onPressed: () {
                    unawaited(player.seek(e.positionS, undoable: true));
                    onChosen?.call();
                  },
                );
              },
            ),
          ),
        ],
      );
    },
  );
}

/// Persistent "Play Next" queue for books independent of series order.
class _QueueList extends ConsumerWidget {
  const _QueueList(this.player, {this.onChosen});
  final BookPlayer player;
  final VoidCallback? onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final ids = player.playNextQueue;
        if (ids.isEmpty) {
          return const EmptyState(
            'Your Play Next queue is empty. Right-click or long-press any book to queue it.',
          );
        }
        return FutureBuilder<List<ItemRow>>(
          future: (session.db.select(
            session.db.item,
          )..where((i) => i.id.isIn(ids))).get(),
          builder: (context, snap) {
            final byId = {
              for (final item in snap.data ?? const <ItemRow>[]) item.id: item,
            };
            return Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => unawaited(player.clearQueue()),
                    child: const Text('Clear queue'),
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    itemCount: ids.length,
                    onReorderItem: (a, b) =>
                        unawaited(player.reorderQueue(a, b, adjusted: true)),
                    itemBuilder: (context, i) {
                      final id = ids[i];
                      final item = byId[id];
                      return ListTile(
                        key: ValueKey('q-$id'),
                        title: Text(
                          item?.title ?? id,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: item?.authorDisplay == null
                            ? null
                            : Text(
                                item!.authorDisplay!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        onTap: () {
                          unawaited(player.removeFromQueue(id));
                          unawaited(player.open(id));
                          onChosen?.call();
                        },
                        trailing: IconButton(
                          tooltip: 'Remove from queue',
                          icon: const Icon(Symbols.close_rounded, size: 18),
                          onPressed: () => unawaited(player.removeFromQueue(id)),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// A list of its own with a [controller], and otherwise part of another one.
class _ChapterList extends StatefulWidget {
  const _ChapterList({
    required this.player,
    required this.book,
    required this.current,
    required this.rowHeight,
    this.bookmarks = const [],
    this.controller,
    this.onChosen,
  });

  final BookPlayer player;
  final LoadedBook book;
  final int current;
  final List<BookmarkRow> bookmarks;
  final ScrollController? controller;
  final double rowHeight;
  final VoidCallback? onChosen;

  @override
  State<_ChapterList> createState() => _ChapterListState();
}

class _ChapterListState extends State<_ChapterList> {
  Widget? _list;

  @override
  void didUpdateWidget(_ChapterList old) {
    super.didUpdateWidget(old);
    // The position changes several times a second; the list does not.
    if (old.current != widget.current ||
        old.book != widget.book ||
        old.bookmarks.length != widget.bookmarks.length) {
      _list = null;
    }
  }

  @override
  Widget build(BuildContext context) => _list ??= widget.controller == null
      ? SliverFixedExtentList.builder(
          itemCount: widget.book.chapters.length,
          itemExtent: widget.rowHeight,
          itemBuilder: _chapter,
        )
      : ListView.builder(
          controller: widget.controller,
          itemCount: widget.book.chapters.length,
          itemExtent: widget.rowHeight,
          itemBuilder: _chapter,
        );

  Widget _chapter(BuildContext context, int i) {
    final c = widget.book.chapters[i];
    final active = i == widget.current;
    final markCount = widget.bookmarks
        .where((b) => b.timeS >= c.startS && b.timeS < c.endS)
        .length;
    final len = math.max(0.1, c.endS - c.startS);
    return Stack(
      children: [
        _Row(
          title: c.title,
          time: active
              ? formatDurationLeft(
                  math.max(0.0, c.endS - widget.player.position.value),
                  widget.player.speed,
                )
              : formatClock(len),
          selected: active,
          trailing: markCount == 0
              ? null
              : Padding(
                  padding: const EdgeInsets.only(right: Space.s2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Symbols.bookmark_rounded,
                        size: 14,
                        fill: 1,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$markCount',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
          onPressed: () {
            unawaited(widget.player.goToChapter(i));
            widget.onChosen?.call();
          },
        ),
        if (active)
          Positioned(
            left: Space.s3,
            right: Space.s3,
            bottom: 2,
            child: ValueListenableBuilder<double>(
              valueListenable: widget.player.position,
              builder: (context, pos, _) => ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: ((pos - c.startS) / len).clamp(0.0, 1.0),
                  minHeight: 2.5,
                  backgroundColor: Colors.white12,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.time,
    required this.onPressed,
    this.selected = false,
    this.trailing,
  });

  final String title, time;
  final VoidCallback onPressed;
  final bool selected;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Pressable(
          onPressed: onPressed,
          selected: selected,
          color: selected ? const Color(0x2EFFFFFF) : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: Space.s3),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                if (selected)
                  const Padding(
                    padding: EdgeInsets.only(right: Space.s2),
                    child: _NowPlayingBars(),
                  ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.callout,
                  ),
                ),
                const SizedBox(width: Space.s3),
                Text(
                  time,
                  style: context.type.caption.copyWith(
                    color: const Color(0xCCFFFFFF),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

/// Large soft patches in the cover's colors.
class Backdrop extends StatefulWidget {
  const Backdrop({
    required this.session,
    required this.item,
    required this.light,
    required this.child,
    super.key,
  });

  final Session session;
  final ItemRow item;
  final bool light;
  final Widget child;

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> {
  CoverHues _hues = slateHues;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(Backdrop old) {
    super.didUpdateWidget(old);
    if (old.item.id != widget.item.id) unawaited(_load());
  }

  Future<void> _load() async {
    final id = widget.item.id;
    final hues = await huesFor(widget.session, widget.item);
    if (mounted && widget.item.id == id) setState(() => _hues = hues);
  }

  @override
  Widget build(BuildContext context) {
    final low = widget.light ? 0.34 : 0.20;
    Color color(int i, double lift) {
      final (hue, chroma) = _hues[i % _hues.length];
      return oklch(low + lift, chroma, hue);
    }

    final colors = [color(0, 0.04), color(1, 0.10), color(2, 0)];
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, ?current, widget.child],
      ),
      child: DecoratedBox(
        key: ValueKey(Object.hashAll(colors)),
        decoration: BoxDecoration(color: colors[0]),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.9, -0.8),
              radius: 1.3,
              colors: [colors[1], colors[1].withValues(alpha: 0)],
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.9, 1),
                radius: 1.3,
                colors: [colors[2], colors[2].withValues(alpha: 0)],
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// Subtle animated equalizer bars shown on the active chapter row.
class _NowPlayingBars extends StatefulWidget {
  const _NowPlayingBars();

  @override
  State<_NowPlayingBars> createState() => _NowPlayingBarsState();
}

class _NowPlayingBarsState extends State<_NowPlayingBars>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, _) {
      final t = _controller.value;
      final h1 = 6 + 10 * t;
      final h2 = 14 - 8 * t;
      final h3 = 8 + 8 * (1 - (t - 0.5).abs() * 2);
      return SizedBox(
        width: 16,
        height: 16,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final h in [h1, h2, h3])
              Container(
                width: 3,
                height: h,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      );
    },
  );
}
