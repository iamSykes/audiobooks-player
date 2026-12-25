import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../library/cover.dart';
import '../library/library_queries.dart';
import '../library/library_screen.dart';
import '../library/shelf_actions.dart';
import '../player/mini_player.dart' show playerProvider;
import '../player/player_controls.dart';
import '../profile/profile_queries.dart';
import '../recommended/recommender.dart';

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

final _plannedHomeProvider = StreamProvider<List<ShelfBook>>(
  (ref) =>
      ref.watch(queriesProvider)?.shelf(PersonalShelf.planned, limit: 12) ??
      const Stream.empty(),
);

final _becauseYouReadProvider = StreamProvider<BecauseYouRead?>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return const Stream.empty();
  return session.queries.becauseYouRead(session.client.clock.now, limit: 12);
});

/// Where someone was, and what is new.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final started = ref.watch(_continueProvider);
    final recent = ref.watch(_recentProvider);
    final planned = ref.watch(_plannedHomeProvider).value ?? const [];
    final because = ref.watch(_becauseYouReadProvider).value;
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
                      const _DailyGoalRing(),
                      const SizedBox(width: Space.s2),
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
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _HeroResumeCard(session, current.first),
                    if (current.length > 1) ...[
                      const SizedBox(height: Space.s4),
                      _cards(session, current.sublist(1)),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (added.isNotEmpty) ...[
            _heading(context, side, 'Recently added'),
            SliverPadding(
              padding: side.copyWith(bottom: Space.s4),
              sliver: BookGrid(
                compact: compact,
                count: added.length,
                maxRows: compact ? 3 : 2,
                itemBuilder: (_, i) => BookTile(
                  added[i],
                  key: ValueKey(added[i].id),
                  playable: true,
                ),
              ),
            ),
          ] else if (current.isEmpty && started.hasValue && recent.hasValue)
            SliverFillRemaining(hasScrollBody: false, child: _empty(session)),
          if (planned.isNotEmpty) ...[
            _heading(context, side, 'Planned to listen'),
            SliverToBoxAdapter(
              child: _ShelfCarousel(books: planned, side: side),
            ),
          ],
          if (because != null && because.books.isNotEmpty) ...[
            _heading(context, side, 'Because you read ${because.seedTitle}'),
            SliverToBoxAdapter(
              child: _BecauseCarousel(items: because.books, side: side),
            ),
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: Space.s8)),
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

/// Opens the book. The button goes on listening right away.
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
                  book.title,
                  if (book.author != null) 'by ${book.author}',
                  '$percent percent',
                ].join(', '),
                onPressed: () => openBook(context, book.id),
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
            Padding(
              padding: const EdgeInsets.only(right: Space.s2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BookPlayButton(book.id, book.title),
                  PopupMenuButton<String>(
                    tooltip: 'More for ${book.title}',
                    color: context.colors.raised,
                    icon: const Icon(Symbols.more_horiz_rounded, size: 20),
                    onSelected: (_) => removeFromContinueListening(
                      context,
                      session,
                      book.id,
                      book.title,
                    ),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'remove',
                        child: Text('Remove from Continue Listening'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wide featured hero card for the most recently played audiobook.
class _HeroResumeCard extends ConsumerWidget {
  const _HeroResumeCard(this.session, this.book);
  final Session session;
  final ShelfBook book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final percent = (book.progress * 100).round();
    final speed = player?.book?.item.id == book.id ? player!.speed : 1.0;
    final coverFuture = book.hasCover
        ? session.covers.get(book.id, book.version)
        : null;
    final quiet = context.type.caption.copyWith(
      color: Colors.white70,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return ValueListenableBuilder(
      valueListenable: session.offline,
      builder: (context, offline, child) =>
          Opacity(opacity: offline && !book.downloaded ? 0.5 : 1, child: child),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Corner.card + 2),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF161922),
            borderRadius: BorderRadius.circular(Corner.card + 2),
            border: Border.all(color: context.colors.separator),
          ),
          child: Stack(
            children: [
              if (coverFuture != null)
                Positioned.fill(
                  child: FutureBuilder<File?>(
                    future: coverFuture,
                    builder: (context, snap) {
                      final file = snap.data;
                      if (file == null) return const SizedBox.shrink();
                      return Opacity(
                        opacity: 0.28,
                        child: Transform.scale(
                          scale: 1.2,
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: 24,
                              sigmaY: 24,
                            ),
                            child: Image.file(
                              file,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              gaplessPlayback: true,
                              errorBuilder: (context, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              Pressable(
                radius: Corner.card + 2,
                color: Colors.transparent,
                onPressed: () => openBook(context, book.id),
                child: Padding(
                  padding: const EdgeInsets.all(Space.s4),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 108,
                        child: Cover(
                          itemId: book.id,
                          version: book.version,
                          hasCover: book.hasCover,
                          radius: Corner.coverGrid,
                          heroTag: 'cover-${book.id}',
                        ),
                      ),
                      const SizedBox(width: Space.s5),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'CONTINUE LISTENING',
                              style: context.type.caption.copyWith(
                                color: Colors.white60,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              book.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.title2.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              book.author ?? 'Unknown author',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.subhead.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: Space.s3),
                            ThinProgress(book.progress),
                            const SizedBox(height: Space.s1),
                            Text(
                              '$percent% · ${formatDurationLeft(book.left, speed)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: quiet,
                            ),
                            const SizedBox(height: Space.s3),
                            FilledButton.icon(
                              onPressed: () =>
                                  player?.open(book.id),
                              icon: const Icon(
                                Symbols.play_arrow_rounded,
                                fill: 1,
                                size: 20,
                              ),
                              label: const Text('Resume'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: Space.s2,
                right: Space.s2,
                child: PopupMenuButton<String>(
                  tooltip: 'More for ${book.title}',
                  color: context.colors.raised,
                  icon: const Icon(
                    Symbols.more_horiz_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                  onSelected: (_) => removeFromContinueListening(
                    context,
                    session,
                    book.id,
                    book.title,
                  ),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove from Continue Listening'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal scrolling shelf carousel for Planned books.
class _ShelfCarousel extends StatelessWidget {
  const _ShelfCarousel({required this.books, required this.side});
  final List<ShelfBook> books;
  final EdgeInsets side;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 214,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: side,
      itemCount: books.length,
      separatorBuilder: (_, _) => const SizedBox(width: Space.s4),
      itemBuilder: (context, i) {
        final b = books[i];
        return _CarouselCard(
          id: b.id,
          version: b.version,
          hasCover: b.hasCover,
          downloaded: b.downloaded,
          title: b.title,
          author: b.author ?? '',
        );
      },
    ),
  );
}

/// Horizontal scrolling recommendations carousel ("Because you read ...").
class _BecauseCarousel extends StatelessWidget {
  const _BecauseCarousel({required this.items, required this.side});
  final List<(Book, String)> items;
  final EdgeInsets side;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SizedBox(
      height: 152 + 80 * scale.clamp(1.0, 2.2),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: side,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.s4),
        itemBuilder: (context, i) {
          final (b, reason) = items[i];
          return _CarouselCard(
            id: b.id,
            version: b.version,
            hasCover: b.hasCover,
            downloaded: b.downloaded,
            title: b.title,
            author: b.author ?? '',
            reason: reason,
          );
        },
      ),
    );
  }
}

class _CarouselCard extends StatelessWidget {
  const _CarouselCard({
    required this.id,
    required this.version,
    required this.hasCover,
    required this.downloaded,
    required this.title,
    required this.author,
    this.reason,
  });

  final String id;
  final int version;
  final bool hasCover;
  final bool downloaded;
  final String title;
  final String author;
  final String? reason;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 136,
    child: Pressable(
      radius: Corner.coverGrid,
      color: Colors.transparent,
      onPressed: () => openBook(context, id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Cover(itemId: id, version: version, hasCover: hasCover),
              if (downloaded)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: CircleAvatar(
                    radius: 10,
                    backgroundColor: context.colors.canvas,
                    child: Icon(
                      Symbols.download_done_rounded,
                      size: 13,
                      color: context.colors.accent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.subhead,
          ),
          Text(
            author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.caption.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          if (reason != null)
            Text(
              reason!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.type.caption.copyWith(
                color: context.colors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    ),
  );
}

final _dailyGoalMinutesProvider = StreamProvider.autoDispose<int>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.dailyGoalMinutesKey)
          .map((v) => int.tryParse(v ?? '') ?? 30) ??
      const Stream.empty(),
);

/// Glanceable Apple-style circular daily listening goal ring on Home.
class _DailyGoalRing extends ConsumerWidget {
  const _DailyGoalRing();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(listeningDaysProvider).value;
    if (days == null) return const SizedBox.shrink();
    final goal = (ref.watch(_dailyGoalMinutesProvider).value ?? 30).clamp(
      5,
      480,
    );
    final minutes = ((days[dayKey(DateTime.now())] ?? 0) / 60).floor();
    final frac = (minutes / goal).clamp(0.0, 1.0);
    final done = minutes >= goal;
    return Tooltip(
      message: done
          ? 'Daily goal reached: $minutes / $goal min'
          : 'Today: $minutes / $goal min',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s3,
          vertical: Space.s1,
        ),
        decoration: BoxDecoration(
          color: context.colors.fill,
          borderRadius: BorderRadius.circular(Corner.pill),
          border: Border.all(
            color: done ? context.colors.accent : context.colors.separator,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                value: frac,
                strokeWidth: 2.8,
                backgroundColor: context.colors.fillStrong,
                color: done ? context.colors.success : context.colors.accent,
                semanticsLabel: 'Daily listening goal',
              ),
            ),
            const SizedBox(width: Space.s2),
            Text(
              '$minutes / ${goal}m',
              style: context.type.caption.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: done ? context.colors.success : context.colors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
