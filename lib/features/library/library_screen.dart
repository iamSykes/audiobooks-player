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
import 'book_screen.dart';
import 'cover.dart';
import 'genre_picker.dart';
import 'library_queries.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final _search = TextEditingController(
    text: ref.read(libraryViewProvider).search,
  );

  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _change(LibraryView Function(LibraryView) f) =>
      ref.read(libraryViewProvider.notifier).change(f);

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final view = ref.watch(libraryViewProvider);
    final count = ref.watch(bookCountProvider);
    final compact = MediaQuery.sizeOf(context).width < 600;
    final margin = compact ? Space.s5 : 28.0;
    final side = EdgeInsets.symmetric(horizontal: margin);

    return RefreshIndicator(
      onRefresh: () => session.sync.syncAll(full: true),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: side.copyWith(top: Space.s5),
            sliver: SliverToBoxAdapter(child: _header(context, session, view)),
          ),
          SliverToBoxAdapter(child: _filters(view, side)),
          ...switch (count) {
            AsyncValue(:final value?) when value > 0 => [
              SliverPadding(
                padding: side.copyWith(bottom: Space.s8),
                sliver: _grid(context, value, compact),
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
        ],
      ),
    );
  }

  Widget _header(BuildContext context, Session session, LibraryView view) {
    final libraries = ref.watch(librariesProvider).value ?? const [];
    final current = ref.watch(currentLibraryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SyncBanner(session),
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
          child: TextField(
            key: const Key('search'),
            controller: _search,
            onChanged: (text) {
              // Search once typing pauses, not for every letter.
              _typing?.cancel();
              _typing = Timer(
                const Duration(milliseconds: 200),
                () => _change((v) => v.copyWith(search: text)),
              );
            },
            textInputAction: TextInputAction.search,
            style: context.type.callout,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: context.colors.fill,
              hintText: 'Search titles, authors, narrators, series',
              prefixIcon: const Icon(Symbols.search_rounded, size: 20),
              suffixIcon: view.search.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Symbols.close_rounded, size: 18),
                      onPressed: () {
                        _typing?.cancel();
                        _search.clear();
                        _change((v) => v.copyWith(search: ''));
                      },
                    ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Corner.control),
                borderSide: BorderSide.none,
              ),
            ),
          ),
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
          _Menu<BookSort>(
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

  Widget _grid(BuildContext context, int count, bool compact) {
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
          itemCount: count,
          itemBuilder: (context, i) => _BookAt(i),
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
    return Align(
      alignment: Alignment.topCenter,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.fill,
            borderRadius: BorderRadius.circular(Corner.coverGrid),
          ),
        ),
      ),
    );
  }
}

class BookTile extends ConsumerWidget {
  const BookTile(this.book, {super.key});
  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null || book.downloaded) return _tile(context);
    return ValueListenableBuilder(
      valueListenable: session.offline,
      // Cannot be played right now.
      builder: (context, offline, tile) =>
          Opacity(opacity: offline ? 0.4 : 1, child: tile),
      child: _tile(context),
    );
  }

  Widget _tile(BuildContext context) {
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
          if (book.author != null) 'by ${book.author}',
          if (book.finished)
            'finished'
          else if (percent > 0)
            '$percent percent',
          if (book.downloaded) 'downloaded',
        ].join(', '),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => BookScreen(itemId: book.id)),
        ),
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
                  ),
              ],
            ),
            SizedBox(
              height: 14,
              child: book.progress > 0
                  ? Center(child: ThinProgress(book.progress))
                  : null,
            ),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.subhead.copyWith(
                fontVariations: const [FontVariation('wght', 600)],
              ),
            ),
            Text(
              book.author ?? 'Unknown author',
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

class _Menu<T> extends StatelessWidget {
  const _Menu({
    required this.tooltip,
    required this.label,
    required this.active,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final String tooltip, label;
  final bool active;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: Space.s2),
    child: MenuAnchor(
      menuChildren: [
        for (final MapEntry(:key, value: text) in options.entries)
          MenuItemButton(
            onPressed: () => onSelected(key),
            leadingIcon: Icon(
              Symbols.check_rounded,
              size: 18,
              color: key == value ? context.colors.accent : Colors.transparent,
            ),
            child: Text(text),
          ),
      ],
      builder: (context, menu, _) => Semantics(
        hint: tooltip,
        child: AppChip(
          label: label,
          opensMenu: true,
          selected: active,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    ),
  );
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
class _SyncBanner extends StatelessWidget {
  const _SyncBanner(this.session);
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
