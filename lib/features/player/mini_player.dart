import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../playback/book_player.dart';
import '../library/cover.dart';
import '../library/library_queries.dart';
import 'now_playing_screen.dart';
import 'player_controls.dart';

final playerProvider = Provider<BookPlayer?>(
  (ref) => ref.watch(sessionProvider)?.player,
);

/// The bar at the bottom while a book is loaded.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    if (player == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final book = player.book;
        if (book == null) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 560;
              return Padding(
                padding: EdgeInsets.all(wide ? Space.s4 : Space.s2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (player.otherPosition != null) ...[
                      _Raised(child: OfferBar(player)),
                      const SizedBox(height: Space.s2),
                    ],
                    ValueListenableBuilder<String?>(
                      valueListenable: player.otherDeviceActive,
                      builder: (context, notice, _) => notice == null
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(bottom: Space.s2),
                              child: _Raised(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: Space.s4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          notice,
                                          style: context.type.callout,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Dismiss',
                                        onPressed:
                                            player.dismissOtherDeviceActive,
                                        icon: const Icon(
                                          Symbols.close_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                    _NextInSeriesBanner(player: player),
                    _Raised(child: _bar(context, player, book, wide: wide)),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _bar(
    BuildContext context,
    BookPlayer player,
    LoadedBook book, {
    required bool wide,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: wide ? 72 : 56),
        child: Row(
          children: [
            Expanded(
              child: Pressable(
                label: 'Open player, ${book.item.title}',
                radius: Corner.card,
                onPressed: () => openNowPlaying(context),
                child: Padding(
                  padding: const EdgeInsets.all(Space.s2),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: wide ? 56 : 44,
                        child: Cover(
                          itemId: book.item.id,
                          version: book.item.updatedAt,
                          hasCover: book.item.hasCover,
                          radius: Corner.coverSmall,
                        ),
                      ),
                      const SizedBox(width: Space.s3),
                      Expanded(child: _titles(context, player, book)),
                    ],
                  ),
                ),
              ),
            ),
            if (wide) SkipButton(player, -15),
            PlayButton(player, size: 44),
            if (wide) ...[
              SkipButton(player, 30),
              SpeedButton(player),
              SleepButton(player),
              BookmarkButton(player),
            ],
            const SizedBox(width: Space.s2),
          ],
        ),
      ),
      ValueListenableBuilder(
        valueListenable: player.position,
        builder: (context, position, _) => LinearProgressIndicator(
          value: book.duration > 0 ? math.min(1, position / book.duration) : 0,
          minHeight: 3,
          color: context.colors.accent,
          backgroundColor: context.colors.fill,
          semanticsLabel: 'Listened',
        ),
      ),
    ],
  );

  Widget _titles(BuildContext context, BookPlayer player, LoadedBook book) {
    final quiet = context.type.caption.copyWith(
      color: player.error == null
          ? context.colors.textSecondary
          : context.colors.danger,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          book.item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.type.headline,
        ),
        ValueListenableBuilder(
          valueListenable: player.position,
          builder: (context, position, _) {
            final ch = book.chapters[player.chapter];
            final chLeft = math.max(0.0, ch.endS - position) / player.speed;
            return Text(
              player.error ??
                  '${ch.title} · ${formatDuration(chLeft)} left in ch. · '
                      '${formatDuration((book.duration - position) / player.speed)}'
                      ' left',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: quiet,
            );
          },
        ),
      ],
    );
  }
}

class _Raised extends StatelessWidget {
  const _Raised({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.colors.raised,
      borderRadius: BorderRadius.circular(Corner.card),
      border: Border.all(color: context.colors.separator),
      boxShadow: const [
        BoxShadow(
          color: Color(0x29000000),
          offset: Offset(0, 8),
          blurRadius: 30,
        ),
      ],
    ),
    child: child,
  );
}

class _NextInSeriesBanner extends ConsumerWidget {
  const _NextInSeriesBanner({required this.player});
  final BookPlayer player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    return ValueListenableBuilder<String?>(
      valueListenable: player.justFinishedId,
      builder: (context, finishedId, _) {
        if (finishedId == null) return const SizedBox.shrink();
        return FutureBuilder<Book?>(
          future: session.queries.nextInSeries(finishedId),
          builder: (context, snap) {
            final next = snap.data;
            if (next == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: Space.s2),
              child: _Raised(
                child: Padding(
                  padding: const EdgeInsets.only(left: Space.s4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Up next in series: ${next.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.callout,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          player.clearJustFinished();
                          unawaited(player.open(next.id));
                        },
                        child: const Text('Play next'),
                      ),
                      if (!next.downloaded)
                        IconButton(
                          tooltip: 'Download next book',
                          onPressed: () {
                            unawaited(session.downloads.add(next.id));
                            player.clearJustFinished();
                          },
                          icon: const Icon(Symbols.download_rounded, size: 20),
                        ),
                      IconButton(
                        tooltip: 'Dismiss',
                        onPressed: player.clearJustFinished,
                        icon: const Icon(Symbols.close_rounded, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
