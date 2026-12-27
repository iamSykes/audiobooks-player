import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../library/cover.dart';
import '../library/library_queries.dart';
import '../library/library_screen.dart' show OfflineLabel, openBook;
import '../library/related_books.dart';
import '../library/shelf_actions.dart';
import '../library/shelf_screen.dart';
import 'listening_goals.dart';
import 'note_sheet.dart';
import 'profile_header.dart';
import 'profile_queries.dart';

final _statsProvider = StreamProvider<ListeningStats>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return const Stream.empty();
  return session.queries.stats(session.client.clock.now);
});

/// Where exported notes go. Replaced in tests.
final exportFolderProvider = Provider<Future<Directory?> Function()>(
  (_) => getDownloadsDirectory,
);

/// How much was listened to, and the three personal shelves.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({
    required this.onBrowse,
    required this.onSettings,
    super.key,
  });

  final VoidCallback onBrowse, onSettings;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _search = {
    for (final s in PersonalShelf.values) s: TextEditingController(),
  };
  final _sort = {for (final s in PersonalShelf.values) s: s.sorts.first};
  var _shelf = PersonalShelf.current;
  Session? _told;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _told = ref.read(sessionProvider);
    _told?.stats.visible = Visibility.of(context);
  }

  @override
  void dispose() {
    _told?.stats.visible = false;
    for (final c in _search.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final stats = ref.watch(_statsProvider).value;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final loaded = ref.watch(shelfProvider(_shelf));
    final all = loaded.value ?? const <ShelfBook>[];
    final books = arrange(all, _search[_shelf]!.text, _sort[_shelf]!);
    return LayoutBuilder(
      builder: (context, box) {
        // At most 960 wide, in the middle of wide windows.
        final side = EdgeInsets.symmetric(
          horizontal: math.max(
            narrow ? Space.s5 : 28,
            (box.maxWidth - 960) / 2,
          ),
        );
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: side.copyWith(top: Space.s5),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Profile', style: context.type.display),
                      ),
                      OfflineLabel(session),
                      if (stats?.overdue ?? false)
                        IconButton(
                          tooltip:
                              'Some listening has not reached the server for '
                              'over a day',
                          onPressed: widget.onSettings,
                          icon: Icon(
                            Symbols.warning_rounded,
                            color: context.colors.warning,
                          ),
                        ),
                      if (narrow)
                        IconButton(
                          tooltip: 'Settings',
                          onPressed: widget.onSettings,
                          icon: const Icon(Symbols.settings_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.s4),
                  ProfileHeader(session),
                  const SizedBox(height: Space.s5),
                  _Figures(stats),
                  const SizedBox(height: Space.s5),
                  _Week(stats?.week ?? const []),
                  const SizedBox(height: Space.s6),
                  _segments(context),
                  if (all.isNotEmpty) _tools(context),
                  const SizedBox(height: Space.s2),
                ],
              ),
            ),
            if (all.isEmpty && loaded.hasValue)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  switch (_shelf) {
                    PersonalShelf.current => 'Nothing started yet.',
                    PersonalShelf.planned => 'Nothing planned yet.',
                    PersonalShelf.completed => 'Nothing finished yet.',
                  },
                  action: 'Browse library',
                  onAction: widget.onBrowse,
                ),
              )
            else if (books.isEmpty && all.isNotEmpty)
              SliverPadding(
                padding: side,
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    'Nothing found for "${_search[_shelf]!.text}".',
                  ),
                ),
              )
            else
              ..._rows(session, books, side),
            if (_shelf == PersonalShelf.completed &&
                all.any((b) => b.rating != null || b.note != null))
              SliverPadding(
                padding: side.copyWith(top: Space.s4),
                sliver: SliverToBoxAdapter(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => unawaited(_export(all)),
                      child: const Text('Export ratings and notes'),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: side.copyWith(top: Space.s6),
              sliver: const SliverToBoxAdapter(child: _SeriesProgressOverview()),
            ),
            SliverPadding(
              padding: side.copyWith(top: Space.s6),
              sliver: const SliverToBoxAdapter(child: _ShelvesSection()),
            ),
            SliverPadding(
              padding: side.copyWith(top: Space.s6),
              sliver: SliverToBoxAdapter(
                child: ListeningGoalsCard(completedCount: stats?.completed ?? 0),
              ),
            ),
            SliverPadding(
              padding: side.copyWith(top: Space.s6),
              sliver: SliverToBoxAdapter(
                child: _ListeningRecapCard(stats: stats),
              ),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: Space.s8)),
          ],
        );
      },
    );
  }

  Widget _segments(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.colors.fillStrong,
      borderRadius: BorderRadius.circular(Corner.control),
    ),
    padding: const EdgeInsets.all(3),
    child: Row(
      children: [
        for (final s in PersonalShelf.values)
          Expanded(
            child: Pressable(
              selected: s == _shelf,
              radius: Corner.control - 2,
              color: s == _shelf ? context.colors.raised : Colors.transparent,
              onPressed: () => setState(() => _shelf = s),
              child: Container(
                constraints: const BoxConstraints(minHeight: 38),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: Space.s1),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    s.label,
                    maxLines: 1,
                    softWrap: false,
                    style: context.type.subhead.copyWith(
                      fontVariations: const [FontVariation('wght', 600)],
                      color: s == _shelf
                          ? context.colors.text
                          : context.colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _tools(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.s4),
    child: Row(
      children: [
        Expanded(
          child: SearchField(
            key: ValueKey(_shelf),
            controller: _search[_shelf]!,
            hint: 'Search this shelf',
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(width: Space.s2),
        ChoiceMenu<ShelfSort>(
          tooltip: 'Sort',
          label: _sort[_shelf]!.label,
          active: false,
          value: _sort[_shelf]!,
          options: {for (final s in _shelf.sorts) s: s.label},
          onSelected: (s) => setState(() => _sort[_shelf] = s),
        ),
      ],
    ),
  );

  List<Widget> _rows(Session session, List<ShelfBook> books, EdgeInsets side) {
    if (_shelf != PersonalShelf.planned) {
      return [
        SliverPadding(
          padding: side,
          sliver: SliverList.builder(
            itemCount: books.length,
            itemBuilder: (context, i) => _Row(
              books[i],
              key: ValueKey(books[i].id),
              shelf: _shelf,
              trailing: _shelf == PersonalShelf.current
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Resume ${books[i].title}',
                          onPressed: () =>
                              unawaited(session.player.open(books[i].id)),
                          icon: const Icon(Symbols.play_arrow_rounded, fill: 1),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'More for ${books[i].title}',
                          color: context.colors.raised,
                          icon: const Icon(
                            Symbols.more_horiz_rounded,
                            size: 20,
                          ),
                          onSelected: (_) => removeFromContinueListening(
                            context,
                            session,
                            books[i].id,
                            books[i].title,
                          ),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'remove',
                              child: Text('Remove from Continue Listening'),
                            ),
                          ],
                        ),
                      ],
                    )
                  : IconButton(
                      tooltip: 'Rating and note',
                      onPressed: () => unawaited(
                        editNote(context, NotesStore(session.db), books[i]),
                      ),
                      icon: const Icon(Symbols.edit_note_rounded),
                    ),
            ),
          ),
        ),
      ];
    }
    final names = {
      for (final l in ref.watch(librariesProvider).value ?? const [])
        l.id: l.name,
    };
    final groups = <String, List<ShelfBook>>{};
    for (final b in books) {
      groups.putIfAbsent(b.libraryId, () => []).add(b);
    }
    // Moving books only makes sense while all are shown in their own order.
    final movable =
        _sort[_shelf] == ShelfSort.own && _search[_shelf]!.text.trim().isEmpty;
    return [
      for (final MapEntry(key: library, value: books) in groups.entries) ...[
        if (groups.length > 1)
          SliverPadding(
            padding: side.copyWith(top: Space.s4),
            sliver: SliverToBoxAdapter(
              child: Text(
                names[library] ?? 'Library',
                style: context.type.headline,
              ),
            ),
          ),
        SliverPadding(
          padding: side,
          sliver: _Planned(
            session,
            library,
            books,
            key: ValueKey(library),
            movable: movable,
          ),
        ),
      ],
    ];
  }

  Future<void> _export(List<ShelfBook> books) async {
    final messenger = ScaffoldMessenger.of(context);
    String result;
    try {
      final folder = await ref.read(exportFolderProvider)();
      final now = DateTime.now();
      final file = File(
        p.join(
          folder!.path,
          'Audiobook notes ${dayKey(now)} '
          '${now.hour}-${now.minute}-${now.second}.csv',
        ),
      );
      // The mark at the start tells spreadsheets that this is UTF-8.
      await file.writeAsString('\u{FEFF}${notesCsv(books)}');
      result = 'Saved as ${file.path}';
    } on Object catch (_) {
      result = 'The file could not be saved.';
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(result)));
  }
}

class _Figures extends StatelessWidget {
  const _Figures(this.stats);
  final ListeningStats? stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (value, label) in [
          (
            s == null
                ? '–'
                : s.total >= 36000
                ? '${s.total ~/ 3600}h'
                : formatDuration(s.total),
            'Listened',
          ),
          (s == null ? '–' : '${s.streak}', 'Day streak'),
          (s == null ? '–' : '${s.completed}', 'Completed'),
        ])
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: context.type.title1.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    label,
                    style: context.type.caption.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The last seven days. The chosen one shows its minutes; today at first.
class _Week extends StatefulWidget {
  const _Week(this.days);
  final List<(DateTime, double)> days;

  @override
  State<_Week> createState() => _WeekState();
}

class _WeekState extends State<_Week> {
  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _full = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  int _chosen = 6;

  @override
  Widget build(BuildContext context) {
    final most = widget.days.fold(60.0, (m, d) => math.max(m, d.$2));
    final label = context.type.caption.copyWith(
      color: context.colors.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final line =
        MediaQuery.textScalerOf(context).scale(label.fontSize!) * label.height!;
    return SizedBox(
      height: 66 + line * 2 + Space.s2 * 2,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (day, seconds)) in widget.days.indexed)
            Expanded(
              child: Pressable(
                selected: i == _chosen,
                label: '${_full[day.weekday - 1]}, ${formatDuration(seconds)}',
                onPressed: () => setState(() => _chosen = i),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (i == _chosen)
                      Text(
                        formatDuration(seconds),
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                        softWrap: false,
                        style: label.copyWith(color: context.colors.text),
                      ),
                    const SizedBox(height: Space.s1),
                    Container(
                      width: 24,
                      height: math.max(3, 66 * seconds / most),
                      decoration: BoxDecoration(
                        color: seconds <= 0
                            ? context.colors.fillStrong
                            : i == _chosen
                            ? context.colors.accent
                            : context.colors.accent.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(Corner.small),
                      ),
                    ),
                    const SizedBox(height: Space.s1),
                    Text(
                      _names[day.weekday - 1],
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: label,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The planned books of one library.
class _Planned extends StatefulWidget {
  const _Planned(
    this.session,
    this.libraryId,
    this.books, {
    required this.movable,
    super.key,
  });

  final Session session;
  final String libraryId;
  final List<ShelfBook> books;
  final bool movable;

  @override
  State<_Planned> createState() => _PlannedState();
}

class _PlannedState extends State<_Planned> {
  /// Shows a move at once, before it has been stored.
  late var _books = widget.books;

  @override
  void didUpdateWidget(_Planned old) {
    super.didUpdateWidget(old);
    _books = widget.books;
  }

  void _move(int from, int to) {
    if (to < 0 || to >= _books.length || from == to) return;
    unawaited(HapticFeedback.mediumImpact());
    final book = _books[from];
    setState(
      () => _books = [..._books]
        ..removeAt(from)
        ..insert(to, book),
    );
    final before = to + 1 < _books.length ? _books[to + 1].id : null;
    unawaited(
      widget.session.progress.editPlanned(
        (s, now) => s.move(widget.libraryId, book.id, before, now),
      ),
    );
  }

  Future<void> _remove(ShelfBook book) async {
    final progress = widget.session.progress;
    final messenger = ScaffoldMessenger.of(context);
    final was = await progress.editPlanned(
      (s, now) => s.remove(widget.libraryId, book.id, now),
    );
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('"${book.title}" is no longer planned.'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => unawaited(
              progress.editPlanned(
                (s, now) => s.add(
                  widget.libraryId,
                  book.id,
                  now,
                  at: was < 0 ? null : was,
                ),
              ),
            ),
          ),
        ),
      );
  }

  Widget _row(int i) {
    final book = _books[i];
    return _Row(
      book,
      key: ValueKey(book.id),
      shelf: PersonalShelf.planned,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopupMenuButton<VoidCallback>(
            tooltip: 'More for ${book.title}',
            color: context.colors.raised,
            icon: const Icon(Symbols.more_horiz_rounded, size: 20),
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              if (widget.movable && i > 0)
                PopupMenuItem(
                  value: () => _move(i, i - 1),
                  child: const Text('Move up'),
                ),
              if (widget.movable && i < _books.length - 1)
                PopupMenuItem(
                  value: () => _move(i, i + 1),
                  child: const Text('Move down'),
                ),
              PopupMenuItem(
                value: () => unawaited(_remove(book)),
                child: const Text('Remove from Planned'),
              ),
            ],
          ),
          if (widget.movable)
            ReorderableDragStartListener(
              index: i,
              child: MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(
                      Symbols.drag_handle_rounded,
                      color: context.colors.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.movable
      ? SliverReorderableList(
          itemCount: _books.length,
          itemBuilder: (_, i) => _row(i),
          onReorderStart: (_) => unawaited(HapticFeedback.mediumImpact()),
          onReorderItem: _move,
          proxyDecorator: (child, _, _) => Material(
            color: context.colors.raised,
            elevation: 6,
            borderRadius: BorderRadius.circular(Corner.card),
            child: child,
          ),
        )
      : SliverList.builder(
          itemCount: _books.length,
          itemBuilder: (_, i) => _row(i),
        );
}

class _Row extends StatelessWidget {
  const _Row(
    this.book, {
    required this.shelf,
    required this.trailing,
    super.key,
  });

  final ShelfBook book;
  final PersonalShelf shelf;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final quiet = context.type.caption.copyWith(
      color: context.colors.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.separator)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              onPressed: () => openBook(context, book.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: Space.s1,
                ),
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
                          ...switch (shelf) {
                            PersonalShelf.current => [
                              const SizedBox(height: Space.s2),
                              ThinProgress(book.progress),
                              const SizedBox(height: Space.s1),
                              Text(
                                '${(book.progress * 100).round()}% · '
                                '${formatDuration(book.left)} left',
                                style: quiet,
                              ),
                            ],
                            PersonalShelf.planned => [
                              Text(
                                [
                                  ?book.author,
                                  formatDuration(book.duration),
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: quiet,
                              ),
                            ],
                            PersonalShelf.completed => [
                              Text(
                                [
                                  finishedOn(book.finishedAt),
                                  if (book.rating case final n?)
                                    n == 1 ? '1 star' : '$n stars',
                                ].join(' · '),
                                style: quiet,
                              ),
                              if (book.note != null)
                                Text(
                                  book.note!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: quiet,
                                ),
                            ],
                          },
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

/// Manages user shelves (playlists) and server collections from Profile.
class _ShelvesSection extends ConsumerWidget {
  const _ShelvesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shelves = ref.watch(shelvesListProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Shelves & Collections',
                style: context.type.title2,
              ),
            ),
            TextButton.icon(
              onPressed: () => unawaited(showCreateShelfDialog(context, ref)),
              icon: const Icon(Symbols.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ],
        ),
        const SizedBox(height: Space.s2),
        if (shelves.isEmpty)
          Text(
            'Create a shelf or collection to organize your audiobooks.',
            style: context.type.callout.copyWith(
              color: context.colors.textSecondary,
            ),
          )
        else
          for (final shelf in shelves)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s2),
              child: Material(
                color: context.colors.fill,
                borderRadius: BorderRadius.circular(Corner.card),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Corner.card),
                  ),
                leading: Icon(
                  shelf.kind == 'collection'
                      ? Symbols.collections_bookmark_rounded
                      : Symbols.queue_music_rounded,
                  color: context.colors.accent,
                ),
                title: Text(
                  shelf.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  shelf.kind == 'collection' ? 'Collection' : 'Shelf',
                  style: context.type.caption.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Delete ${shelf.name}',
                  onPressed: () =>
                      unawaited(confirmDeleteShelf(context, ref, shelf)),
                  icon: Icon(
                    Symbols.delete_outline_rounded,
                    size: 20,
                    color: context.colors.textSecondary,
                  ),
                ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ShelfScreen(shelf: shelf),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

typedef _SeriesSummary = ({
  String name,
  String libraryId,
  int total,
  int finished,
});

final _startedSeriesProvider = StreamProvider.autoDispose<List<_SeriesSummary>>(
  (ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const Stream.empty();
    return session.queries.live({
      session.db.item,
      session.db.itemSeries,
      session.db.series,
      session.db.progress,
    }, () async {
      final rows = await session.db
          .customSelect(
            'SELECT s.name AS name, i.library_id AS library_id, '
            'COUNT(DISTINCT i.id) AS total, '
            'SUM(CASE WHEN p.is_finished = 1 THEN 1 ELSE 0 END) AS finished, '
            'SUM(CASE WHEN p.position_s > 0 OR p.is_finished = 1 THEN 1 ELSE 0 END) AS touched '
            'FROM item_series x '
            'JOIN series s ON s.id = x.series_id '
            'JOIN item i ON i.id = x.item_id '
            'LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE i.removed_at IS NULL AND i.num_tracks > 0 '
            'GROUP BY s.id, i.library_id '
            'HAVING COUNT(DISTINCT i.id) > 1 AND touched > 0 '
            'ORDER BY (finished * 1.0 / COUNT(DISTINCT i.id)) DESC, s.name ASC '
            'LIMIT 6',
          )
          .get();
      return [
        for (final r in rows)
          (
            name: r.read<String>('name'),
            libraryId: r.read<String>('library_id'),
            total: r.read<int>('total'),
            finished: r.read<int>('finished'),
          ),
      ];
    });
  },
);

class _SeriesProgressOverview extends ConsumerWidget {
  const _SeriesProgressOverview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_startedSeriesProvider).value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text('Series in Progress', style: context.type.title2),
        ),
        const SizedBox(height: Space.s3),
        Container(
          decoration: BoxDecoration(
            color: context.colors.fill,
            borderRadius: BorderRadius.circular(Corner.card),
            border: Border.all(color: context.colors.separator),
          ),
          child: Column(
            children: [
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: Space.s4,
                    endIndent: Space.s4,
                    color: context.colors.separator,
                  ),
                Pressable(
                  radius: Corner.card,
                  onPressed: () => openRelated(context, (
                    by: Relation.series,
                    libraryId: list[i].libraryId,
                    name: list[i].name,
                  )),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s4,
                      vertical: Space.s3,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                list[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.headline,
                              ),
                            ),
                            Text(
                              '${list[i].finished}/${list[i].total}',
                              style: context.type.caption.copyWith(
                                color: context.colors.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: Space.s1),
                            Icon(
                              Symbols.chevron_right_rounded,
                              size: 18,
                              color: context.colors.textTertiary,
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.s2),
                        ThinProgress(
                          list[i].total > 0
                              ? list[i].finished / list[i].total
                              : 0,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

final _topNarratorProvider = StreamProvider.autoDispose<String?>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return const Stream.empty();
  return session.queries.live({session.db.item, session.db.progress}, () async {
    final rows = await session.db
        .customSelect(
          'SELECT i.narrator_display AS name, SUM(p.position_s) AS secs '
          'FROM progress p JOIN item i ON i.id = p.item_id '
          'WHERE i.narrator_display IS NOT NULL AND i.narrator_display != \'\' '
          'AND p.position_s > 0 '
          'GROUP BY i.narrator_display '
          'ORDER BY secs DESC LIMIT 1',
        )
        .get();
    return rows.isEmpty ? null : rows.first.read<String?>('name');
  });
});

class _ListeningRecapCard extends ConsumerWidget {
  const _ListeningRecapCard({required this.stats});
  final ListeningStats? stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = stats;
    if (s == null || (s.total <= 0 && s.completed <= 0)) {
      return const SizedBox.shrink();
    }
    final topNarrator = ref.watch(_topNarratorProvider).value;
    final hours = (s.total / 3600).toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(Space.s4),
      decoration: BoxDecoration(
        color: context.colors.fill,
        borderRadius: BorderRadius.circular(Corner.card),
        border: Border.all(
          color: context.colors.accent.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Symbols.auto_awesome_rounded,
                size: 18,
                color: context.colors.accent,
              ),
              const SizedBox(width: Space.s2),
              Text(
                'LISTENING RECAP',
                style: context.type.caption.copyWith(
                  color: context.colors.accent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s3),
          Wrap(
            spacing: Space.s6,
            runSpacing: Space.s3,
            children: [
              _RecapStat(value: '${hours}h', label: 'Hours listened'),
              _RecapStat(value: '${s.completed}', label: 'Books finished'),
              _RecapStat(value: '${s.streak}d', label: 'Current streak'),
            ],
          ),
          if (topNarrator != null && topNarrator.trim().isNotEmpty) ...[
            const SizedBox(height: Space.s3),
            Divider(height: 1, color: context.colors.separator),
            const SizedBox(height: Space.s2),
            Text(
              'Most listened narrator: $topNarrator',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.callout.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecapStat extends StatelessWidget {
  const _RecapStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: context.type.title1.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      Text(
        label,
        style: context.type.caption.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    ],
  );
}
