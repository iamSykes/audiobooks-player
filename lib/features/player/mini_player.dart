import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../playback/book_player.dart';
import '../library/cover.dart';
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
          builder: (context, position, _) => Text(
            player.error ??
                '${book.chapters[player.chapter].title} · '
                    '${formatDuration((book.duration - position) / player.speed)}'
                    ' left',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: quiet,
          ),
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
