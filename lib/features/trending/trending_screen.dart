import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../library/library_screen.dart';
import 'audible_charts.dart';

typedef _Choice = (AudibleList list, AudibleGenre? genre);

final _chartProvider = FutureProvider.autoDispose
    .family<({Chart chart, Map<String, String> owned}), _Choice>((
      ref,
      choice,
    ) async {
      final session = ref.watch(sessionProvider);
      if (session == null) throw const ChartException();
      final chart = await ref
          .watch(audibleChartsProvider)
          .get(
            session.progress.store,
            choice.$1,
            genre: choice.$2,
            stopped: () => !ref.mounted,
          );
      if (!ref.mounted) return (chart: chart, owned: const <String, String>{});
      return (
        chart: chart,
        owned: await session.queries.inLibrary(chart.books),
      );
    }, retry: (_, _) => null);

/// What is popular on Audible right now.
class TrendingScreen extends ConsumerStatefulWidget {
  const TrendingScreen({super.key});

  /// To call when the tab is opened again. Audible is only asked if the copy
  /// here is old.
  static void refresh(WidgetRef ref) => ref.invalidate(_chartProvider);

  @override
  ConsumerState<TrendingScreen> createState() => _TrendingScreenState();
}

class _TrendingScreenState extends ConsumerState<TrendingScreen> {
  AudibleList _list = AudibleList.mostListened;
  AudibleGenre? _genre;

  _Choice get _choice => (_list, _list.byGenre ? _genre : null);

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final loaded = ref.watch(_chartProvider(_choice));
    final found = loaded.value;
    final compact = MediaQuery.sizeOf(context).width < 600;
    final side = EdgeInsets.symmetric(horizontal: compact ? Space.s5 : 28);
    final lists = [
      for (final list in AudibleList.values)
        IntrinsicWidth(
          child: AppChip(
            label: list.label,
            selected: _list == list,
            onPressed: () => setState(() => _list = list),
          ),
        ),
    ];
    final genres = IntrinsicWidth(
      child: ChoiceMenu<AudibleGenre?>(
        tooltip: 'Choose a genre',
        label: _genre?.label ?? 'All genres',
        active: _genre != null,
        value: _genre,
        options: {
          null: 'All genres',
          for (final g in AudibleGenre.values) g: g.label,
        },
        onSelected: (g) => setState(() => _genre = g),
      ),
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: side.copyWith(top: Space.s5, bottom: Space.s5),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Trending', style: context.type.display),
                      ),
                    ),
                    OfflineLabel(session),
                  ],
                ),
                Text(
                  'Popular on Audible in the US.'
                  '${found == null ? '' : ' ${_age(found.chart.fetchedAt)}'}',
                  style: context.type.subhead.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: Space.s4),
                if (compact) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(spacing: Space.s2, children: lists),
                  ),
                  if (_list.byGenre) ...[
                    const SizedBox(height: Space.s2),
                    genres,
                  ],
                ] else
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [...lists, if (_list.byGenre) genres],
                  ),
              ],
            ),
          ),
        ),
        if (found != null)
          SliverPadding(
            padding: side,
            sliver: BookGrid(
              compact: compact,
              count: found.chart.books.length,
              itemBuilder: (_, i) {
                final book = found.chart.books[i];
                return _ChartTile(
                  book,
                  key: ValueKey(book.asin),
                  ranked: _list.ranked,
                  itemId: found.owned[book.asin],
                );
              },
            ),
          )
        else
          SliverFillRemaining(
            hasScrollBody: false,
            child: loaded.isLoading
                ? const EmptyState('Getting the list from Audible…')
                : EmptyState(
                    'The list could not be loaded from Audible. Check your '
                    'connection.',
                    action: 'Try again',
                    onAction: () => ref.invalidate(_chartProvider(_choice)),
                  ),
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: Space.s8)),
      ],
    );
  }

  String _age(DateTime at) => DateUtils.isSameDay(at, DateTime.now())
      ? 'Updated today.'
      : 'Updated ${MaterialLocalizations.of(context).formatMediumDate(at)}.';
}

class _ChartTile extends StatelessWidget {
  const _ChartTile(
    this.book, {
    required this.ranked,
    required this.itemId,
    super.key,
  });

  final ChartBook book;
  final bool ranked;

  /// The same book in the library.
  final String? itemId;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: book.title,
    excludeFromSemantics: true,
    waitDuration: const Duration(milliseconds: 700),
    child: Pressable(
      radius: Corner.coverGrid,
      color: Colors.transparent,
      label: [
        if (ranked) 'Number ${book.place}',
        book.title,
        if (book.authors.isNotEmpty) 'by ${book.authors.join(', ')}',
        if (itemId != null) 'in your library',
      ].join(', '),
      onPressed: () => switch (itemId) {
        final id? => openBook(context, id),
        null => _showDetails(context, book),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              _ChartCover(book),
              if (ranked)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: _Badge(
                    color: context.colors.canvas,
                    child: Text(
                      '${book.place}',
                      textScaler: TextScaler.noScaling,
                      style: context.type.subhead.copyWith(
                        fontVariations: const [FontVariation('wght', 700)],
                      ),
                    ),
                  ),
                ),
              if (itemId != null)
                Positioned(
                  right: 8,
                  top: 8,
                  child: _Badge(
                    color: context.colors.accent,
                    child: Icon(
                      Symbols.library_add_check_rounded,
                      size: 16,
                      color: context.colors.canvas,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            book.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.subhead.copyWith(
              fontVariations: const [FontVariation('wght', 600)],
            ),
          ),
          Text(
            book.authors.isEmpty ? 'Unknown author' : book.authors.join(', '),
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

class _Badge extends StatelessWidget {
  const _Badge({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    constraints: const BoxConstraints(minWidth: 26),
    padding: const EdgeInsets.symmetric(horizontal: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(Corner.pill),
    ),
    child: Center(widthFactor: 1, child: child),
  );
}

class _ChartCover extends StatelessWidget {
  const _ChartCover(this.book);
  final ChartBook book;

  @override
  Widget build(BuildContext context) {
    final empty = ColoredBox(
      color: context.colors.fill,
      child: Icon(
        Symbols.headphones_rounded,
        color: context.colors.textSecondary,
      ),
    );
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Corner.coverGrid),
        child: book.cover == null
            ? empty
            : Image.network(
                book.cover!,
                fit: BoxFit.cover,
                cacheWidth: 500,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => empty,
                loadingBuilder: (_, image, progress) =>
                    progress == null ? image : empty,
              ),
      ),
    );
  }
}

void _showDetails(BuildContext context, ChartBook book) => unawaited(
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.raised,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _Details(book),
  ),
);

/// A book that is not in the library.
class _Details extends StatefulWidget {
  const _Details(this.book);
  final ChartBook book;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    final date = book.released;
    final facts = [
      if (book.rating case final r? when book.ratings > 0)
        '${r.toStringAsFixed(1)} of 5 stars (${book.ratings} ratings)',
      if (book.minutes > 0) '${book.minutes ~/ 60} h ${book.minutes % 60} min',
      if (date != null)
        '${date.isAfter(DateTime.now()) ? 'Comes out' : 'Released'} '
            '${MaterialLocalizations.of(context).formatShortDate(date)}',
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Space.s6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 120, child: _ChartCover(book)),
              const SizedBox(width: Space.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(book.title, style: context.type.title2),
                    if (book.subtitle case final text?)
                      Text(text, style: quiet),
                    const SizedBox(height: Space.s2),
                    if (book.authors.isNotEmpty)
                      Text(
                        'By ${book.authors.join(', ')}',
                        style: context.type.callout,
                      ),
                    if (book.narrators.isNotEmpty)
                      Text(
                        'Read by ${book.narrators.take(4).join(', ')}'
                        '${book.narrators.length > 4 ? ' and others' : ''}',
                        style: quiet,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s4),
          for (final fact in facts) Text(fact, style: quiet),
          if (book.summary.isNotEmpty) ...[
            const SizedBox(height: Space.s4),
            Text(book.summary, style: context.type.body),
          ],
          const SizedBox(height: Space.s4),
          Text('This book is not in your library.', style: quiet),
          const SizedBox(height: Space.s4),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: Space.s2,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
              FilledButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: book.link));
                  if (mounted) setState(() => _copied = true);
                },
                child: Text(_copied ? 'Link copied' : 'Copy Audible link'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
