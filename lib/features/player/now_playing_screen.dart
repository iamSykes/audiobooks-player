import 'dart:async';
import 'dart:math' as math;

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
import 'cover_palette.dart';
import 'mini_player.dart';
import 'player_controls.dart';

Future<void> openNowPlaying(BuildContext context) {
  final still = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      fullscreenDialog: true,
      transitionDuration: Duration(milliseconds: still ? 120 : 450),
      reverseTransitionDuration: Duration(milliseconds: still ? 120 : 300),
      pageBuilder: (_, _, _) => const NowPlayingScreen(),
      transitionsBuilder: (_, animation, _, child) => still
          ? FadeTransition(opacity: animation, child: child)
          : SlideTransition(
              position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                  .animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                      reverseCurve: Curves.easeInCubic,
                    ),
                  ),
              child: child,
            ),
    ),
  );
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
            return Theme(
              // Always light text: the backdrop is dark on any cover.
              data: buildTheme(Brightness.dark),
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
                          child: _content(context, player, book, close),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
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
      final wide = box.maxWidth >= 840;
      final header = Padding(
        padding: const EdgeInsets.all(Space.s2),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Close player',
              onPressed: close,
              icon: const Icon(Symbols.keyboard_arrow_down_rounded, size: 30),
            ),
            const Spacer(),
            if (!wide)
              IconButton(
                tooltip: 'Chapters and bookmarks',
                onPressed: () => _showLists(context, player),
                icon: const Icon(Symbols.format_list_bulleted_rounded),
              ),
          ],
        ),
      );
      if (wide) {
        final cover = math.min(
          440.0,
          math.min(box.maxWidth * 0.4, box.maxHeight - 160),
        );
        return Column(
          children: [
            header,
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.s10,
                      0,
                      Space.s10,
                      Space.s8,
                    ),
                    child: Row(
                      children: [
                        _BigCover(player, book, size: math.max(160, cover)),
                        const SizedBox(width: Space.s12),
                        Expanded(
                          child: Column(
                            children: [
                              _Controls(player, book),
                              const SizedBox(height: Space.s4),
                              Expanded(child: PlayerLists(player)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }
      final cover = math.min(
        300.0,
        math.min(box.maxWidth - 64, box.maxHeight * 0.42),
      );
      return Column(
        children: [
          header,
          Expanded(
            child: Center(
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

class _BigCover extends StatelessWidget {
  const _BigCover(this.player, this.book, {required this.size});
  final BookPlayer player;
  final LoadedBook book;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: player.playing ? 1 : 0.86,
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 550),
    curve: Curves.easeOutBack,
    child: SizedBox.square(
      dimension: size,
      child: Cover(
        itemId: book.item.id,
        version: book.item.updatedAt,
        hasCover: book.item.hasCover,
        radius: Corner.coverHero,
      ),
    ),
  );
}

class _Controls extends StatelessWidget {
  const _Controls(this.player, this.book);
  final BookPlayer player;
  final LoadedBook book;

  @override
  Widget build(BuildContext context) {
    final undo = player.undoPosition;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          book.item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: context.type.title1,
        ),
        const SizedBox(height: Space.s1),
        ValueListenableBuilder(
          valueListenable: player.position,
          builder: (context, _, _) => Text(
            book.chapters[player.chapter].title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.callout.copyWith(
              color: const Color(0xCCFFFFFF),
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
            SkipButton(player, -15, size: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s3),
              child: PlayButton(
                player,
                size: context.isDesktop ? 64 : 72,
                onDark: true,
              ),
            ),
            SkipButton(player, 30, size: 30),
            IconButton(
              tooltip: 'Next chapter',
              onPressed: player.nextChapter,
              icon: const Icon(Symbols.skip_next_rounded, fill: 1),
            ),
          ],
        ),
        const SizedBox(height: Space.s2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SpeedButton(player),
            const SizedBox(width: Space.s4),
            SleepButton(player),
            const SizedBox(width: Space.s4),
            BookmarkButton(player),
          ],
        ),
        // Always takes its space, so nothing jumps when it appears.
        SizedBox(
          height: 48,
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
              : TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: player.undo,
                  icon: const Icon(Symbols.undo_rounded, size: 20),
                  label: Text('Back to ${formatClock(undo)}'),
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

  @override
  ConsumerState<PlayerLists> createState() => _PlayerListsState();
}

class _PlayerListsState extends ConsumerState<PlayerLists> {
  static const _row = 48.0;
  late final _scroll = ScrollController(
    initialScrollOffset: math.max(0, widget.player.chapter - 1) * _row,
  );
  bool _bookmarks = false;
  String? _bookId;
  Stream<List<BookmarkRow>>? _saved;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player, book = player.book;
    if (book == null) return const SizedBox.shrink();
    if (_bookId != book.item.id) {
      _bookId = book.item.id;
      _saved = ref.read(sessionProvider)?.queries.bookmarks(book.item.id);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Space.s2,
          children: [
            for (final (label, value) in const [
              ('Chapters', false),
              ('Bookmarks', true),
            ])
              IntrinsicWidth(
                child: AppChip(
                  label: label,
                  selected: _bookmarks == value,
                  onPressed: () => setState(() => _bookmarks = value),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.s2),
        Expanded(
          child: Material(
            type: MaterialType.transparency,
            child: _bookmarks
                ? _bookmarkList(player)
                : _chapterList(player, book),
          ),
        ),
      ],
    );
  }

  Widget _chapterList(BookPlayer player, LoadedBook book) =>
      ValueListenableBuilder(
        valueListenable: player.position,
        // The list itself only depends on which chapter is playing.
        builder: (context, _, _) => _ChapterList(
          player: player,
          book: book,
          current: player.chapter,
          controller: _scroll,
          rowHeight: _row,
          onChosen: widget.onChosen,
        ),
      );

  Widget _bookmarkList(BookPlayer player) => StreamBuilder(
    stream: _saved,
    builder: (context, snapshot) {
      final saved = snapshot.data ?? const [];
      if (saved.isEmpty) {
        return const EmptyState('No bookmarks in this book yet.');
      }
      return ListView.builder(
        itemCount: saved.length,
        itemBuilder: (context, i) {
          final b = saved[i];
          return _Row(
            title: b.title,
            time: formatClock(b.timeS.toDouble()),
            onPressed: () {
              unawaited(player.seek(b.timeS.toDouble(), undoable: true));
              widget.onChosen?.call();
            },
            trailing: IconButton(
              tooltip: 'Delete bookmark',
              icon: const Icon(Symbols.delete_rounded, size: 20),
              onPressed: () => player.sync.deleteBookmark(b.itemId, b.timeS),
            ),
          );
        },
      );
    },
  );
}

class _ChapterList extends StatefulWidget {
  const _ChapterList({
    required this.player,
    required this.book,
    required this.current,
    required this.controller,
    required this.rowHeight,
    required this.onChosen,
  });

  final BookPlayer player;
  final LoadedBook book;
  final int current;
  final ScrollController controller;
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
    if (old.current != widget.current || old.book != widget.book) _list = null;
  }

  @override
  Widget build(BuildContext context) => _list ??= ListView.builder(
    controller: widget.controller,
    itemCount: widget.book.chapters.length,
    itemExtent: widget.rowHeight,
    itemBuilder: (context, i) {
      final c = widget.book.chapters[i];
      return _Row(
        title: c.title,
        time: formatClock(c.endS - c.startS),
        selected: i == widget.current,
        onPressed: () {
          unawaited(widget.player.goToChapter(i));
          widget.onChosen?.call();
        },
      );
    },
  );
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
                    child: Icon(Symbols.graphic_eq_rounded, size: 18),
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
