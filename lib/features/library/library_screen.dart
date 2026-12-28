import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../sync/library_sync.dart';
import '../connect/connect_screen.dart';
import 'book_context_menu.dart';
import 'book_screen.dart';
import 'cover.dart';
import 'genre_picker.dart';
import '../player/player_controls.dart';
import 'library_queries.dart';
import 'related_books.dart';

enum _LibraryMode { books, series, authors }

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final _search = TextEditingController(
    text: ref.read(libraryViewProvider).search,
  );
  final _scroll = ScrollController();
  bool _listView = false;
  _LibraryMode _mode = _LibraryMode.books;
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _change(LibraryView Function(LibraryView) f) =>
      ref.read(libraryViewProvider.notifier).change(f);

  Future<void> _jumpToLetter(
    Session session,
    String libraryId,
    LibraryView view,
    int total,
    String letter,
  ) async {
    if (!_scroll.hasClients || total <= 0) return;
    final idx = await session.queries.indexOfLetter(libraryId, view, letter);
    if (!mounted || !_scroll.hasClients) return;
    final fraction = (idx / total).clamp(0.0, 1.0);
    final target = fraction * _scroll.position.maxScrollExtent;
    await _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final view = ref.watch(libraryViewProvider);
    final count = ref.watch(bookCountProvider);
    final current = ref.watch(currentLibraryProvider);
    final compact = MediaQuery.sizeOf(context).width < 600;
    final margin = compact ? Space.s5 : 28.0;
    final side = EdgeInsets.symmetric(horizontal: margin);
    final total = count.value ?? 0;
    final showRail =
        _mode == _LibraryMode.books &&
        current != null &&
        view.sort == BookSort.title &&
        view.search.isEmpty &&
        total > 20;

    return Stack(
      children: [
        const AmbientCoverGlow(),
        RefreshIndicator(
          onRefresh: () => session.sync.syncAll(full: true),
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverPadding(
                padding: side.copyWith(top: Space.s5),
                sliver: SliverToBoxAdapter(
                  child: _header(context, session, view),
                ),
              ),
              if (_mode == _LibraryMode.books) ...[
                SliverToBoxAdapter(child: _filters(view, side)),
                ...switch (count) {
                  AsyncValue(:final value?) when value > 0 => [
                    SliverPadding(
                      padding: side.copyWith(
                        bottom: Space.s8,
                        right: showRail ? margin + 18 : margin,
                      ),
                      sliver: _listView
                          ? SliverList.separated(
                              itemCount: value,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                color: context.colors.separator,
                              ),
                              itemBuilder: (_, i) => _BookListAt(i),
                            )
                          : BookGrid(
                              compact: compact,
                              count: value,
                              itemBuilder: (_, i) => _BookAt(i),
                            ),
                    ),
                  ],
                  AsyncValue(hasError: true) => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState('Your library could not be opened.'),
                    ),
                  ],
                  _ => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _Empty(session: session, view: view),
                    ),
                  ],
                },
              ] else ...[
                SliverPadding(
                  padding: side.copyWith(top: Space.s4, bottom: Space.s8),
                  sliver: _GroupSliver(
                    relation: _mode == _LibraryMode.series
                        ? Relation.series
                        : Relation.author,
                    libraryId: current?.id,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showRail)
          Positioned(
            right: 4,
            top: 120,
            bottom: 80,
            child: Center(
              child: _AlphabetRail(
                onLetter: (l) => unawaited(
                  _jumpToLetter(session, current.id, view, total, l),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _header(BuildContext context, Session session, LibraryView view) {
    final libraries = ref.watch(librariesProvider).value ?? const [];
    final current = ref.watch(currentLibraryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SyncBanner(session),
        Row(
          children: [
            Expanded(
              child: Text(
                current?.name ?? 'Library',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.display,
              ),
            ),
            OfflineLabel(session),
            IconButton(
              tooltip: _listView ? 'Grid view' : 'List view',
              icon: Icon(
                _listView
                    ? Symbols.grid_view_rounded
                    : Symbols.view_list_rounded,
              ),
              onPressed: () => setState(() => _listView = !_listView),
            ),
            if (current != null)
              IconButton(
                tooltip: 'Pick my next listen',
                icon: const Icon(Symbols.shuffle_rounded),
                onPressed: () async {
                  final picked = await session.queries.randomBookId(
                    current.id,
                    view,
                  );
                  if (picked != null && context.mounted) {
                    openBook(context, picked);
                  }
                },
              ),
            if (libraries.length > 1)
              PopupMenuButton<String>(
                tooltip: 'Switch library',
                icon: const Icon(Symbols.unfold_more_rounded),
                onSelected: (id) {
                  _typing?.cancel();
                  _search.clear();
                  ref.read(libraryViewProvider.notifier).open(id);
                },
                itemBuilder: (_) => [
                  for (final l in libraries)
                    CheckedPopupMenuItem(
                      value: l.id,
                      checked: l.id == current?.id,
                      child: Text(l.name),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: Space.s3),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SearchField(
            fieldKey: const Key('search'),
            controller: _search,
            hint: switch (_mode) {
              _LibraryMode.books => 'Search titles, authors, narrators, series',
              _LibraryMode.series => 'Search series',
              _LibraryMode.authors => 'Search authors',
            },
            onChanged: (text) {
              // Search once typing pauses, not for every letter.
              _typing?.cancel();
              if (text.isEmpty) return _change((v) => v.copyWith(search: ''));
              _typing = Timer(
                const Duration(milliseconds: 200),
                () => _change((v) => v.copyWith(search: text)),
              );
            },
          ),
        ),
        const SizedBox(height: Space.s3),
        Wrap(
          spacing: Space.s2,
          children: [
            for (final (mode, label) in const [
              (_LibraryMode.books, 'Books'),
              (_LibraryMode.series, 'Series'),
              (_LibraryMode.authors, 'Authors'),
            ])
              AppChip(
                label: label,
                selected: _mode == mode,
                onPressed: () => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }

  Widget _filters(LibraryView view, EdgeInsets side) {
    final style = context.type.subhead;
    final line =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return SizedBox(
      height: Space.s4 + Space.s5 + math.max(36, line + 12),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: side.copyWith(top: Space.s4, bottom: Space.s5),
        children: [
          for (final f in BookFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: Space.s2),
              child: AppChip(
                label: f.label,
                selected: view.filter == f,
                onPressed: () => _change((v) => v.copyWith(filter: f)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: Space.s2),
            child: ChoiceMenu<LengthFilter>(
              tooltip: 'Length',
              label: view.length.label,
              active: view.length != LengthFilter.any,
              value: view.length,
              options: {for (final l in LengthFilter.values) l: l.label},
              onSelected: (l) => _change((v) => v.copyWith(length: l)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: Space.s2),
            child: AppChip(
              label: view.genre ?? 'Genre',
              selected: view.genre != null,
              opensMenu: true,
              onPressed: () async {
                final choice = await pickGenre(context, view.genre);
                if (choice == null) return;
                _change((v) => v.copyWith(genre: () => choice.genre));
              },
            ),
          ),
          ChoiceMenu<BookSort>(
            tooltip: 'Sort',
            label: view.sort.label,
            active: false,
            value: view.sort,
            options: {for (final s in BookSort.values) s: s.label},
            onSelected: (s) => _change((v) => v.copyWith(sort: s)),
          ),
        ],
      ),
    );
  }
}

void openBook(BuildContext context, String itemId) => unawaited(
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => BookScreen(itemId: itemId))),
);

/// Covers in as many columns as fit.
class BookGrid extends StatelessWidget {
  const BookGrid({
    required this.compact,
    required this.count,
    required this.itemBuilder,
    this.maxRows,
    super.key,
  });

  final bool compact;
  final int count;
  final int? maxRows;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    final t = context.type;
    double line(TextStyle s) => scale.scale(s.fontSize!) * s.height!;
    final caption = line(t.subhead) + line(t.caption) + 28;
    // Larger text needs wider columns.
    final minWidth =
        (compact ? 104.0 : 160.0) * (scale.scale(16) / 16).clamp(1.0, 1.8);
    return SliverLayoutBuilder(
      builder: (context, box) {
        const gap = Space.s5;
        final columns = ((box.crossAxisExtent + gap) / (minWidth + gap))
            .floor()
            .clamp(1, 12);
        final width = (box.crossAxisExtent - gap * (columns - 1)) / columns;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: Space.s5,
            crossAxisSpacing: gap,
            mainAxisExtent: width + caption,
          ),
          itemCount: maxRows == null
              ? count
              : math.min(count, columns * maxRows!),
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}

/// The book at a position in the current view, or a blank tile until its page
/// has loaded.
class _BookAt extends ConsumerWidget {
  const _BookAt(this.index);
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const size = LibraryQueries.pageSize;
    final book = ref.watch(
      bookPageProvider(index ~/ size)
          .select((page) => page.value?.elementAtOrNull(index % size)),
    );
    if (book != null) return BookTile(book, key: ValueKey(book.id));
    return const Align(
      alignment: Alignment.topCenter,
      child: AspectRatio(
        aspectRatio: 1,
        child: ShimmerBox(radius: Corner.coverGrid),
      ),
    );
  }
}

/// Compact list row for Library List view.
class _BookListAt extends ConsumerWidget {
  const _BookListAt(this.index);
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const size = LibraryQueries.pageSize;
    final book = ref.watch(
      bookPageProvider(index ~/ size)
          .select((page) => page.value?.elementAtOrNull(index % size)),
    );
    if (book == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: Space.s3),
        child: Row(
          children: [
            ShimmerBox(width: 56, height: 56, radius: Corner.coverSmall),
            SizedBox(width: Space.s3),
            Expanded(child: ShimmerBox(height: 18, radius: 6)),
          ],
        ),
      );
    }
    final remaining = book.durationS > 0
        ? book.durationS * (1 - book.progress).clamp(0.0, 1.0)
        : 0.0;
    final session = ref.watch(sessionProvider);
    final row = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTapUp: (d) =>
          showBookContextMenu(context, ref, book, d.globalPosition),
      onLongPressStart: (d) =>
          showBookContextMenu(context, ref, book, d.globalPosition),
      child: Pressable(
        onPressed: () => openBook(context, book.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.s2),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 56,
                child: Cover(
                  itemId: book.id,
                  version: book.version,
                  hasCover: book.hasCover,
                  radius: Corner.coverSmall,
                ),
              ),
              const SizedBox(width: Space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.headline,
                    ),
                    Text(
                      [
                        if (book.author != null) book.author!,
                        if (book.finished)
                          'Finished'
                        else if (book.progress > 0 && remaining > 0)
                          '${formatDuration(remaining)} left'
                        else if (book.durationS > 0)
                          formatDuration(book.durationS),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.caption.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                    if (book.progress > 0 && !book.finished) ...[
                      const SizedBox(height: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: ThinProgress(book.progress),
                      ),
                    ],
                  ],
                ),
              ),
              if (book.downloaded)
                Padding(
                  padding: const EdgeInsets.only(right: Space.s2),
                  child: Icon(
                    Symbols.download_done_rounded,
                    size: 18,
                    color: context.colors.accent,
                  ),
                ),
              BookPlayButton(book.id, book.title, size: 36),
            ],
          ),
        ),
      ),
    );
    if (session == null) return row;
    return Dismissible(
      key: ValueKey('swipe-${book.id}'),
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: Space.s4),
        color: context.colors.accentSoft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Symbols.queue_music_rounded, color: context.colors.accent),
            const SizedBox(width: Space.s2),
            Text(
              'Play next',
              style: context.type.callout.copyWith(
                color: context.colors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Space.s4),
        color: context.colors.fillStrong,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Planned',
              style: context.type.callout.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: Space.s2),
            const Icon(Symbols.bookmark_add_rounded),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        final messenger = ScaffoldMessenger.of(context);
        if (direction == DismissDirection.startToEnd) {
          await session.player.addToQueue(book.id);
          messenger
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(content: Text('Added "${book.title}" to Play Next.')),
            );
        } else {
          final item = await (session.db.select(
            session.db.item,
          )..where((i) => i.id.equals(book.id))).getSingleOrNull();
          if (item != null) {
            final planned = await session.db
                .select(session.db.planned)
                .get()
                .then((rows) => rows.any((r) => r.itemId == book.id));
            await session.progress.editPlanned(
              (s, now) => planned
                  ? s.remove(item.libraryId, book.id, now)
                  : s.add(item.libraryId, book.id, now),
            );
            messenger
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    planned
                        ? 'Removed "${book.title}" from Planned.'
                        : 'Saved "${book.title}" to Planned.',
                  ),
                ),
              );
          }
        }
        return false;
      },
      child: row,
    );
  }
}

/// Compact A–Z edge jump rail for large libraries sorted by Title.
class _AlphabetRail extends StatelessWidget {
  const _AlphabetRail({required this.onLetter});
  final ValueChanged<String> onLetter;

  static const _letters = [
    'A', 'C', 'E', 'G', 'I', 'K', 'M', 'O', 'Q', 'S', 'U', 'W', 'Z',
  ];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
    decoration: BoxDecoration(
      color: context.colors.canvas.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(Corner.pill),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final l in _letters)
          GestureDetector(
            onTap: () => onLetter(l),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 3),
              child: Text(
                l,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class BookTile extends ConsumerWidget {
  const BookTile(this.book, {this.caption, this.playable = false, super.key});
  final Book book;

  /// Shown instead of the author.
  final String? caption;

  /// Puts a play button on the cover.
  final bool playable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final tile = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTapUp: (d) =>
          showBookContextMenu(context, ref, book, d.globalPosition),
      onLongPressStart: (d) =>
          showBookContextMenu(context, ref, book, d.globalPosition),
      child: _tile(context),
    );
    if (session == null || book.downloaded) return tile;
    return ValueListenableBuilder(
      valueListenable: session.offline,
      // Cannot be played right now.
      builder: (context, offline, child) =>
          Opacity(opacity: offline ? 0.4 : 1, child: child),
      child: tile,
    );
  }

  Widget _tile(BuildContext context) => !playable
      ? _book(context)
      : LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              _book(context),
              Positioned(
                left: 2,
                // The cover is square and at the top.
                top: box.maxWidth - 46,
                child: BookPlayButton(book.id, book.title, size: 34),
              ),
            ],
          ),
        );

  Widget _book(BuildContext context) {
    final percent = (book.progress * 100).round();
    return Tooltip(
      message: book.title,
      excludeFromSemantics: true,
      waitDuration: const Duration(milliseconds: 700),
      child: Pressable(
        radius: Corner.coverGrid,
        color: Colors.transparent,
        label: [
          book.title,
          if (caption case final text?)
            if (text.isNotEmpty) text else ...[]
          else if (book.author != null)
            'by ${book.author}',
          if (book.finished)
            'finished'
          else if (percent > 0)
            '$percent percent',
          if (book.downloaded) 'downloaded',
        ].join(', '),
        onPressed: () => openBook(context, book.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Cover(
                  itemId: book.id,
                  version: book.version,
                  hasCover: book.hasCover,
                ),
                if (book.downloaded)
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: context.colors.canvas,
                      child: Icon(
                        Symbols.download_done_rounded,
                        size: 16,
                        color: context.colors.accent,
                      ),
                    ),
                  ),
                if (book.seriesBadge != null && !book.finished)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0D1016),
                        borderRadius: BorderRadius.circular(Corner.pill),
                      ),
                      child: Text(
                        book.seriesBadge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                if (book.finished)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: context.colors.success,
                      child: Icon(
                        Symbols.check_rounded,
                        size: 16,
                        color: context.colors.canvas,
                      ),
                    ),
                  )
                else if (book.progress > 0 && book.durationS > 0 && !playable)
                  Positioned(
                    left: 8,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0D1016),
                        borderRadius: BorderRadius.circular(Corner.pill),
                      ),
                      child: Text(
                        formatDuration(
                          book.durationS * (1 - book.progress).clamp(0.0, 1.0),
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                if (book.progress > 0 && !book.finished)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(Corner.coverGrid),
                      ),
                      child: LinearProgressIndicator(
                        value: book.progress.clamp(0.0, 1.0),
                        minHeight: 3.5,
                        backgroundColor: const Color(0x73000000),
                        valueColor: AlwaysStoppedAnimation(
                          context.colors.accent,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.subhead.copyWith(
                fontVariations: const [FontVariation('wght', 600)],
              ),
            ),
            Text(
              caption ?? book.author ?? 'Unknown author',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.session, required this.view});
  final Session session;
  final LibraryView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ValueListenableBuilder(
    valueListenable: session.sync.status,
    builder: (context, status, _) {
      final narrowed =
          view.search.isNotEmpty ||
          view.genre != null ||
          view.filter != BookFilter.all;
      if (narrowed && status.running) {
        return const EmptyState(
          'Nothing here yet. Your library is still loading.',
        );
      }
      if (narrowed) {
        return EmptyState(
          view.search.isEmpty
              ? 'No books match these filters.'
              : 'Nothing found for "${view.search}".',
        );
      }
      if (status.running) return EmptyState('${status.message}…');
      if (status.error != null) {
        return EmptyState(
          status.error!,
          action: 'Try again',
          onAction: session.sync.syncAll,
        );
      }
      return const EmptyState('There are no audiobooks in this library yet.');
    },
  );
}

/// A small "Offline" next to a page title while there is no connection.
class OfflineLabel extends StatelessWidget {
  const OfflineLabel(this.session, {super.key});
  final Session session;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: session.offline,
    builder: (context, offline, _) => offline
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Symbols.cloud_off_rounded,
                size: 18,
                color: context.colors.warning,
              ),
              const SizedBox(width: Space.s1),
              Text(
                'Offline',
                style: context.type.subhead.copyWith(
                  color: context.colors.warning,
                ),
              ),
            ],
          )
        : const SizedBox.shrink(),
  );
}

/// Quiet status above the library: syncing, offline or signed out.
class SyncBanner extends StatelessWidget {
  const SyncBanner(this.session, {super.key});
  final Session session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session.signInExpired, session.sync.status]),
    builder: (context, _) {
      if (session.signInExpired.value) {
        return Padding(
          padding: const EdgeInsets.only(bottom: Space.s3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'You need to sign in again. Your saved library still works.',
                  style: context.type.callout.copyWith(
                    color: context.colors.warning,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConnectScreen(
                      initialAddress: '${session.account.baseUrl}',
                    ),
                  ),
                ),
                child: const Text('Sign in'),
              ),
            ],
          ),
        );
      }
      final SyncStatus s = session.sync.status.value;
      if (!s.running && s.error == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: Space.s3),
        child: Text(
          s.running
              ? '${s.message}${s.progress == null ? '' : ' ${(s.progress! * 100).round()}%'}'
              : s.error!,
          style: context.type.caption.copyWith(
            color: s.running
                ? context.colors.textSecondary
                : context.colors.warning,
          ),
        ),
      );
    },
  );
}

class _GroupSliver extends ConsumerWidget {
  const _GroupSliver({required this.relation, required this.libraryId});
  final Relation relation;
  final String? libraryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (libraryId == null) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final data = ref.watch(
      relation == Relation.series ? seriesGroupsProvider : authorGroupsProvider,
    );
    return switch (data) {
      AsyncValue(:final value?) when value.isNotEmpty => SliverList.separated(
        itemCount: value.length,
        separatorBuilder: (_, _) => const SizedBox(height: Space.s2),
        itemBuilder: (context, i) {
          final group = value[i];
          final booksLabel = group.count == 1
              ? '1 book'
              : '${group.count} books';
          return Material(
            color: context.colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Corner.card),
              side: BorderSide(
                color: context.colors.separator.withValues(alpha: 0.7),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => openRelated(
                context,
                (by: relation, libraryId: libraryId!, name: group.name),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Space.s3),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 52,
                      child: Cover(
                        itemId: group.sampleItemId,
                        version: group.sampleVersion,
                        hasCover: group.sampleHasCover,
                        radius: 8,
                      ),
                    ),
                    const SizedBox(width: Space.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.headline,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            booksLabel,
                            style: context.type.caption.copyWith(
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Symbols.chevron_right_rounded,
                      color: context.colors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      AsyncValue(isLoading: true) => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      _ => SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          relation == Relation.series ? 'No series found.' : 'No authors found.',
        ),
      ),
    };
  }
}
