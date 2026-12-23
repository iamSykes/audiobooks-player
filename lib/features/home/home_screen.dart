import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../library/cover.dart';
import '../library/library_queries.dart';
import '../library/library_screen.dart';
import '../profile/profile_queries.dart';

final _recentProvider = StreamProvider<List<Book>>(
  (ref) =>
      ref.watch(queriesProvider)?.recentlyAdded(24) ?? const Stream.empty(),
);

/// Only the first few: the rest is on the profile.
const _shown = 6;

final _continueProvider = StreamProvider<List<ShelfBook>>(
  (ref) =>
      ref.watch(queriesProvider)?.shelf(PersonalShelf.current, limit: _shown) ??
      const Stream.empty(),
);

/// Where someone was, and what is new.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final started = ref.watch(_continueProvider);
    final recent = ref.watch(_recentProvider);
    final compact = MediaQuery.sizeOf(context).width < 600;
    final side = EdgeInsets.symmetric(horizontal: compact ? Space.s5 : 28);
    final current = started.value ?? const [], added = recent.value ?? const [];
    return RefreshIndicator(
      onRefresh: session.sync.syncAll,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: side.copyWith(top: Space.s5),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SyncBanner(session),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Home', style: context.type.display),
                      ),
                      OfflineLabel(session),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (current.isNotEmpty) ...[
            _heading(context, side, 'Currently listening'),
            SliverPadding(
              padding: side,
              sliver: SliverToBoxAdapter(child: _cards(session, current)),
            ),
          ],
          if (added.isNotEmpty) ...[
            _heading(context, side, 'Recently added'),
            SliverPadding(
              padding: side.copyWith(bottom: Space.s8),
              sliver: BookGrid(
                compact: compact,
                count: added.length,
                maxRows: compact ? 3 : 2,
                itemBuilder: (_, i) =>
                    BookTile(added[i], key: ValueKey(added[i].id)),
              ),
            ),
          ] else if (current.isEmpty && started.hasValue && recent.hasValue)
            SliverFillRemaining(hasScrollBody: false, child: _empty(session)),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, EdgeInsets side, String text) =>
      SliverPadding(
        padding: side.copyWith(top: Space.s6, bottom: Space.s4),
        sliver: SliverToBoxAdapter(
          child: Semantics(
            header: true,
            child: Text(text, style: context.type.title2),
          ),
        ),
      );

  Widget _cards(Session session, List<ShelfBook> books) => LayoutBuilder(
    builder: (context, box) {
      const gap = Space.s4;
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final columns = ((box.maxWidth + gap) / (300 * scale + gap))
          .floor()
          .clamp(1, 3);
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final b in books)
            SizedBox(
              key: ValueKey(b.id),
              width: width,
              child: _ContinueCard(session, b),
            ),
        ],
      );
    },
  );

  Widget _empty(Session session) => ValueListenableBuilder(
    valueListenable: session.sync.status,
    builder: (context, s, _) => s.running
        ? EmptyState('${s.message}…')
        : s.error != null
        ? EmptyState(
            s.error!,
            action: 'Try again',
            onAction: session.sync.syncAll,
          )
        : const EmptyState('There are no audiobooks on this server yet.'),
  );
}

/// One press goes on listening.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard(this.session, this.book);
  final Session session;
  final ShelfBook book;

  @override
  Widget build(BuildContext context) {
    final percent = (book.progress * 100).round();
    final quiet = context.type.caption.copyWith(
      color: context.colors.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return ValueListenableBuilder(
      valueListenable: session.offline,
      builder: (context, offline, child) =>
          Opacity(opacity: offline && !book.downloaded ? 0.4 : 1, child: child),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.fill,
          borderRadius: BorderRadius.circular(Corner.card),
        ),
        child: Row(
          children: [
            Expanded(
              child: Pressable(
                radius: Corner.card,
                label: [
                  'Resume ${book.title}',
                  if (book.author != null) 'by ${book.author}',
                  '$percent percent',
                ].join(', '),
                onPressed: () => unawaited(session.player.open(book.id)),
                child: Padding(
                  padding: const EdgeInsets.all(Space.s3),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 84,
                        child: Cover(
                          itemId: book.id,
                          version: book.version,
                          hasCover: book.hasCover,
                        ),
                      ),
                      const SizedBox(width: Space.s4),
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
                              book.author ?? 'Unknown author',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.subhead.copyWith(
                                color: context.colors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: Space.s3),
                            ThinProgress(book.progress),
                            const SizedBox(height: Space.s1),
                            Text(
                              '$percent% · ${formatDuration(book.left)} left',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: quiet,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Book details',
              onPressed: () => openBook(context, book.id),
              icon: const Icon(Symbols.info_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
