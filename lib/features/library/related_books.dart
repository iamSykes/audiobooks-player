import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../player/mini_player.dart';
import '../player/player_controls.dart';
import 'cover.dart';
import 'library_queries.dart';
import 'library_screen.dart';

enum Relation { series, author, narrator }

/// The books of a series, an author, or a narrator. Names are unique within a library.
typedef Related = ({Relation by, String libraryId, String name});

@immutable
class RelatedBook {
  const RelatedBook(this.book, this.caption);
  final Book book;

  /// "Book 2" in a series; the series or the year for an author.
  final String caption;
}

/// Finds [name] in "Dune #2, Other Series". Null if it is not in there, and
/// empty if it has no number.
String? sequenceIn(String? display, String name) {
  final m = RegExp(
    '(?:^|, )${RegExp.escape(name)}(?: #([^,]+))?(?=, |\$)',
    caseSensitive: false,
  ).firstMatch(display ?? '');
  return m == null ? null : m[1]?.trim() ?? '';
}

double _number(String sequence) => double.parse(
  RegExp(r'\d+(\.\d+)?').firstMatch(sequence)?.group(0) ?? 'Infinity',
);

extension RelatedQueries on LibraryQueries {
  /// The authors, series, or narrators of a book.
  Stream<List<String>> namesFor(ItemRow item, Relation by) =>
      live({db.item, db.itemAuthor, db.itemSeries, db.itemFacet}, () async {
        final rows = await db
            .customSelect(
              switch (by) {
                Relation.author =>
                  'SELECT a.name FROM item_author x JOIN author a '
                      'ON a.id = x.author_id WHERE x.item_id = ? '
                      'ORDER BY x.position',
                Relation.series =>
                  'SELECT s.name FROM item_series x JOIN series s '
                      'ON s.id = x.series_id WHERE x.item_id = ? '
                      'ORDER BY s.name',
                Relation.narrator =>
                  "SELECT value AS name FROM item_facet "
                      "WHERE item_id = ? AND kind = 'narrator' ORDER BY value",
              },
              variables: [Variable(item.id)],
            )
            .get();
        if (rows.isNotEmpty) return [for (final r in rows) r.read('name')];
        final text = switch (by) {
          Relation.author => item.authorDisplay,
          Relation.series => item.seriesDisplay,
          Relation.narrator => item.narratorDisplay,
        };
        return [
          for (final part in (text ?? '').split(', '))
            if (part.trim().isNotEmpty)
              by == Relation.series
                  ? part.replaceFirst(RegExp(r' #[^#]*$'), '').trim()
                  : part.trim(),
        ];
      });

  Stream<List<RelatedBook>> related(Related r) {
    final words = RegExp(
      r'[\p{L}\p{N}\p{M}]+',
      unicode: true,
    ).allMatches(r.name).map((m) => m[0]).join(' ');
    if (words.isEmpty) return Stream.value(const []);
    final column = switch (r.by) {
      Relation.author => 'authors',
      Relation.series => 'series',
      Relation.narrator => 'narrators',
    };
    return live({db.item, db.progress, db.download}, () async {
      final rows = await db
          .customSelect(
            '${LibraryQueries.bookColumns}, i.series_display, '
            'i.narrator_display, i.published_year, i.title_sort FROM item i '
            'LEFT JOIN progress p ON p.item_id = i.id '
            'WHERE i.pk IN (SELECT rowid FROM item_fts WHERE item_fts MATCH ?) '
            'AND i.library_id = ? AND i.removed_at IS NULL '
            'AND i.num_tracks > 0 ORDER BY i.title_sort, i.pk',
            variables: [Variable('$column : "$words"'), Variable(r.libraryId)],
          )
          .get();
      if (r.by == Relation.author) {
        final name = r.name.toLowerCase();
        return [
          for (final row in rows)
            if (', ${row.read<String?>('author_display')}, '
                .toLowerCase()
                .contains(', $name, '))
              RelatedBook(
                bookFrom(row),
                row.read<String?>('series_display') ??
                    row.read<int?>('published_year')?.toString() ??
                    '',
              ),
        ];
      }
      if (r.by == Relation.narrator) {
        final name = r.name.toLowerCase();
        return [
          for (final row in rows)
            if (', ${row.read<String?>('narrator_display')}, '
                .toLowerCase()
                .contains(', $name, '))
              RelatedBook(
                bookFrom(row),
                row.read<String?>('author_display') ??
                    row.read<int?>('published_year')?.toString() ??
                    '',
              ),
        ];
      }
      final found = [
        for (final (n, row) in rows.indexed)
          if (sequenceIn(row.read('series_display'), r.name)
              case final sequence?)
            (
              _number(sequence),
              n,
              RelatedBook(
                bookFrom(row),
                sequence.isEmpty ? '' : 'Book $sequence',
              ),
            ),
      ];
      // Books without a number go last, by title.
      found.sort(
        (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
      );
      return [for (final (_, _, book) in found) book];
    });
  }
}

final namesProvider = StreamProvider.autoDispose
    .family<List<String>, ({ItemRow item, Relation by})>(
      (ref, key) =>
          ref.watch(queriesProvider)?.namesFor(key.item, key.by) ??
          const Stream.empty(),
    );

final relatedProvider = StreamProvider.autoDispose
    .family<List<RelatedBook>, Related>(
      (ref, related) =>
          ref.watch(queriesProvider)?.related(related) ?? const Stream.empty(),
    );

void openRelated(BuildContext context, Related related) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => RelatedScreen(related)));

/// The authors of a book. Each one opens all of their books.
class AuthorLinks extends ConsumerWidget {
  const AuthorLinks(this.item, {this.centered = false, super.key});
  final ItemRow item;
  final bool centered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names =
        ref.watch(namesProvider((item: item, by: Relation.author))).value ??
        const [];
    // The plain text holds the place until the names are there.
    if (names.isEmpty) {
      return Text(
        item.authorDisplay ?? '',
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: context.type.headline,
      );
    }
    return Wrap(
      spacing: Space.s3,
      alignment: centered ? WrapAlignment.center : WrapAlignment.start,
      children: [
        for (final name in names)
          Tooltip(
            message: 'All books by $name',
            excludeFromSemantics: true,
            child: Pressable(
              label: 'All books by $name',
              onPressed: () => openRelated(context, (
                by: Relation.author,
                libraryId: item.libraryId,
                name: name,
              )),
              child: Text(
                name,
                style: context.type.headline.copyWith(
                  color: context.colors.accent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The series of a book that have more books in them.
List<Related> _seriesOf(WidgetRef ref, ItemRow item) => [
  if (item.seriesDisplay != null)
    for (final name
        in ref.watch(namesProvider((item: item, by: Relation.series))).value ??
            const <String>[])
      if ((by: Relation.series, libraryId: item.libraryId, name: name)
          case final related
          when (ref.watch(relatedProvider(related)).value?.length ?? 0) > 1)
        related,
];

/// The title on a book's page. It opens the series, if there is one.
class BookTitle extends ConsumerWidget {
  const BookTitle(this.item, {super.key});
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = Text(item.title, style: context.type.title1);
    final series = _seriesOf(ref, item).firstOrNull;
    if (series == null) return title;
    return Tooltip(
      message: 'All books in ${series.name}',
      excludeFromSemantics: true,
      child: Pressable(
        label: '${item.title}, all books in ${series.name}',
        onPressed: () => openRelated(context, series),
        child: title,
      ),
    );
  }
}

/// "Dune #2". Each series opens its books, unless this is the only one.
class SeriesLinks extends ConsumerWidget {
  const SeriesLinks(this.item, {this.centered = false, super.key});
  final ItemRow item;
  final bool centered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = _seriesOf(ref, item);
    if (series.isEmpty) {
      return Text(
        item.seriesDisplay ?? '',
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: context.type.callout.copyWith(
          color: context.colors.textSecondary,
        ),
      );
    }
    return Wrap(
      spacing: Space.s3,
      alignment: centered ? WrapAlignment.center : WrapAlignment.start,
      children: [
        for (final s in series)
          Tooltip(
            message: 'All books in ${s.name}',
            excludeFromSemantics: true,
            child: Pressable(
              label: 'All books in ${s.name}',
              onPressed: () => openRelated(context, s),
              child: Text(
                switch (sequenceIn(item.seriesDisplay, s.name)) {
                  final n? when n.isNotEmpty => '${s.name} #$n',
                  _ => s.name,
                },
                style: context.type.callout.copyWith(
                  color: context.colors.accent,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The narrators of a book. Each one opens all books they narrated.
class NarratorLinks extends ConsumerWidget {
  const NarratorLinks(this.item, {this.showPrefix = true, super.key});
  final ItemRow item;
  final bool showPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    final names =
        ref.watch(namesProvider((item: item, by: Relation.narrator))).value ??
        const [];
    if (names.isEmpty) {
      return Text(
        showPrefix
            ? 'Read by ${item.narratorDisplay}'
            : (item.narratorDisplay ?? ''),
        style: quiet,
      );
    }
    return Wrap(
      spacing: Space.s2,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showPrefix) Text('Read by', style: quiet),
        for (final name in names)
          Tooltip(
            message: 'All books narrated by $name',
            excludeFromSemantics: true,
            child: Pressable(
              label: 'All books narrated by $name',
              onPressed: () => openRelated(context, (
                by: Relation.narrator,
                libraryId: item.libraryId,
                name: name,
              )),
              child: Text(
                name,
                style: quiet.copyWith(color: context.colors.accent),
              ),
            ),
          ),
      ],
    );
  }
}

/// One series on a book's page. Nothing if this is its only book.
class SeriesSection extends ConsumerWidget {
  const SeriesSection(this.item, this.name, {super.key});
  final ItemRow item;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final related = (
      by: Relation.series,
      libraryId: item.libraryId,
      name: name,
    );
    final books = ref.watch(relatedProvider(related)).value ?? const [];
    if (books.length < 2) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final finishedCount = books.where((b) => b.book.finished).length;
    // In a long series, begin with the book before this one.
    final here = books.indexWhere((b) => b.book.id == item.id);
    final currentBook = here >= 0 ? books[here].book : null;
    final upNext =
        currentBook != null &&
            (currentBook.finished || currentBook.progress >= 0.9)
        ? books.skip(here + 1).where((b) => !b.book.finished).firstOrNull
        : null;
    final from = books.length <= 10
        ? 0
        : math.max(0, math.min(here - 1, books.length - 10));
    final shown = books.sublist(from, math.min(from + 10, books.length));
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Space.s8, bottom: Space.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Space.s4,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(name, style: context.type.title2),
                    ),
                    TextButton(
                      onPressed: () => openRelated(context, related),
                      child: Text('All ${books.length} books'),
                    ),
                  ],
                ),
                const SizedBox(height: Space.s1),
                Text(
                  '$finishedCount of ${books.length} finished',
                  style: context.type.caption.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: Space.s1),
                ThinProgress(finishedCount / books.length),
                if (upNext != null) ...[
                  const SizedBox(height: Space.s4),
                  _UpNextSeriesCard(upNext),
                ],
              ],
            ),
          ),
        ),
        _grid(context, shown, current: item.id),
      ],
    );
  }
}

class _UpNextSeriesCard extends StatelessWidget {
  const _UpNextSeriesCard(this.next);
  final RelatedBook next;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(Space.s3),
    decoration: BoxDecoration(
      color: context.colors.fill,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: context.colors.accent.withValues(alpha: 0.35),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Pressable(
            radius: 12,
            onPressed: () => openBook(context, next.book.id),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 52,
                  child: Cover(
                    itemId: next.book.id,
                    version: next.book.version,
                    hasCover: next.book.hasCover,
                    radius: Corner.coverSmall,
                  ),
                ),
                const SizedBox(width: Space.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        next.caption.isEmpty
                            ? 'UP NEXT IN SERIES'
                            : 'UP NEXT · ${next.caption.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.caption.copyWith(
                          color: context.colors.accent,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        next.book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.headline,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.s2),
        BookPlayButton(next.book.id, next.book.title, size: 38),
      ],
    ),
  );
}

Widget _grid(
  BuildContext context,
  List<RelatedBook> books, {
  String? current,
}) => BookGrid(
  compact: MediaQuery.sizeOf(context).width < 600,
  count: books.length,
  itemBuilder: (_, i) {
    final RelatedBook(:book, :caption) = books[i];
    final here = book.id == current;
    return IgnorePointer(
      key: ValueKey(book.id),
      ignoring: here,
      child: BookTile(
        book,
        caption: here
            ? [if (caption.isNotEmpty) caption, 'This book'].join(' · ')
            : caption,
      ),
    );
  },
);

/// All books of a series, an author, or a narrator.
class RelatedScreen extends ConsumerWidget {
  const RelatedScreen(this.related, {super.key});
  final Related related;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(relatedProvider(related));
    final books = loaded.value ?? const [];
    final finishedCount = books.where((b) => b.book.finished).length;
    final kindLabel = switch (related.by) {
      Relation.series => 'Series',
      Relation.author => 'Author',
      Relation.narrator => 'Narrator',
    };
    final side = EdgeInsets.symmetric(
      horizontal: MediaQuery.sizeOf(context).width < 600 ? Space.s5 : 28,
    );
    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      floatingActionButton: const NowPlayingOrb(),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(Space.s2),
                  child: IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Symbols.arrow_back_rounded),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: side.copyWith(bottom: Space.s5),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(related.name, style: context.type.title1),
                    if (books.isNotEmpty) ...[
                      Text(
                        '$kindLabel · ${books.length} '
                        '${books.length == 1 ? 'book' : 'books'}',
                        style: context.type.callout.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                      if (related.by == Relation.series) ...[
                        const SizedBox(height: Space.s2),
                        Text(
                          '$finishedCount of ${books.length} finished',
                          style: context.type.caption.copyWith(
                            color: context.colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: Space.s1),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: ThinProgress(finishedCount / books.length),
                        ),
                        if (books.any((b) => !b.book.downloaded)) ...[
                          const SizedBox(height: Space.s3),
                          _DownloadSeriesButton(
                            seriesName: related.name,
                            missing: [
                              for (final b in books)
                                if (!b.book.downloaded) b.book,
                            ],
                          ),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ),
            if (books.isEmpty && !loaded.isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState('No books found.'),
              )
            else
              SliverPadding(
                padding: side.copyWith(bottom: Space.s8),
                sliver: _grid(context, books),
              ),
          ],
        ),
      ),
    );
  }
}

class _DownloadSeriesButton extends ConsumerStatefulWidget {
  const _DownloadSeriesButton({
    required this.seriesName,
    required this.missing,
  });

  final String seriesName;
  final List<Book> missing;

  @override
  ConsumerState<_DownloadSeriesButton> createState() =>
      _DownloadSeriesButtonState();
}

class _DownloadSeriesButtonState extends ConsumerState<_DownloadSeriesButton> {
  bool _busy = false;

  Future<void> _confirmAndQueue() async {
    final session = ref.read(sessionProvider);
    if (session == null || widget.missing.isEmpty) return;
    final ids = [for (final b in widget.missing) b.id];
    final rows = await (session.db.select(
      session.db.item,
    )..where((i) => i.id.isIn(ids))).get();
    final totalBytes = rows.fold<int>(0, (sum, r) => sum + r.sizeBytes);
    if (!mounted) return;
    final sizeText = totalBytes > 0 ? ' (~${formatBytes(totalBytes)})' : '';
    final count = widget.missing.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Download ${widget.seriesName}?'),
        content: Text(
          'Queues $count ${count == 1 ? 'book' : 'books'}$sizeText for offline '
          'listening.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Download all'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    var queued = 0;
    for (final b in widget.missing) {
      final err = await session.downloads.add(b.id);
      if (err == null) queued++;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Queued $queued ${queued == 1 ? 'book' : 'books'} for download.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : () => unawaited(_confirmAndQueue()),
    icon: _busy
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Symbols.download_rounded, size: 18),
    label: Text(
      widget.missing.length == 1
          ? 'Download 1 remaining book'
          : 'Download ${widget.missing.length} remaining books',
    ),
  );
}
