import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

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
import '../library/library_queries.dart';
import 'cover_palette.dart';
import 'now_playing_screen.dart';
import 'player_controls.dart';

final playerProvider = Provider<BookPlayer?>(
  (ref) => ref.watch(sessionProvider)?.player,
);

/// True on Android and iOS (phones, tablets, and foldables).
bool isMobilePlatform(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
}

/// Compact circular cover button on mobile to reopen the full player without
/// stealing vertical height from a persistent MiniPlayer bar.
class NowPlayingOrb extends ConsumerWidget {
  const NowPlayingOrb({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isMobilePlatform(context)) return const SizedBox.shrink();
    final player = ref.watch(playerProvider);
    final session = ref.watch(sessionProvider);
    if (player == null || session == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final book = player.book;
        if (book == null) return const SizedBox.shrink();
        final playing = player.playing;
        final ringColor = playing
            ? context.colors.accent
            : context.colors.textTertiary;
        return Semantics(
          button: true,
          label: 'Open player, ${book.item.title}',
          excludeSemantics: true,
          child: Tooltip(
            message: playing
                ? 'Open player (hold to pause)'
                : 'Open player (hold to play)',
            child: GestureDetector(
              onLongPress: () {
                unawaited(HapticFeedback.mediumImpact());
                unawaited(player.toggle());
              },
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                elevation: 6,
                shadowColor: Colors.black54,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => unawaited(openNowPlaying(context)),
                  child: SizedBox.square(
                    dimension: 54,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.colors.raised,
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: ValueListenableBuilder(
                            valueListenable: player.position,
                            builder: (context, position, _) =>
                                CircularProgressIndicator(
                                  value: book.duration > 0
                                      ? (position / book.duration).clamp(
                                          0.0,
                                          1.0,
                                        )
                                      : 0,
                                  strokeWidth: 2.5,
                                  color: ringColor,
                                  backgroundColor: context.colors.separator,
                                ),
                          ),
                        ),
                        ClipOval(
                          child: SizedBox.square(
                            dimension: 44,
                            child: Cover(
                              itemId: book.item.id,
                              version: book.item.updatedAt,
                              hasCover: book.item.hasCover,
                              radius: 22,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: 19,
                            height: 19,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: playing
                                  ? context.colors.accent
                                  : context.colors.raised,
                              border: Border.all(
                                color: context.colors.canvas,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              playing
                                  ? Symbols.pause_rounded
                                  : Symbols.play_arrow_rounded,
                              size: 12,
                              fill: 1,
                              color: playing
                                  ? context.colors.onAccent
                                  : context.colors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The floating frosted bar at the bottom while a book is loaded (desktop only).
class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({super.key});

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer> {
  // False = chapter left (calm single datum), True = book left.
  bool _showBookLeft = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    if (isMobilePlatform(context)) return const SizedBox.shrink();
    final player = ref.watch(playerProvider);
    final session = ref.watch(sessionProvider);
    if (player == null || session == null) return const SizedBox.shrink();
    final useDynamic = ref.watch(dynamicAccentProvider);
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final book = player.book;
        if (book == null) {
          return ValueListenableBuilder<RemoteActivity?>(
            valueListenable: player.remoteActivity,
            builder: (context, remote, _) {
              if (remote == null) return const SizedBox.shrink();
              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(Space.s4),
                  child: _RemoteActivityBanner(
                    session: session,
                    player: player,
                    remote: remote,
                  ),
                ),
              );
            },
          );
        }
        return FutureBuilder<CoverHues>(
          future: useDynamic ? huesFor(session, book.item) : null,
          builder: (context, snap) {
            final hue = snap.data?.firstOrNull;
            final tint = hue == null
                ? context.colors.accent
                : oklch(0.72, math.max(0.11, hue.$2 * 1.4), hue.$1);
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
                        _PriorityBanner(session: session, player: player),
                        _Raised(
                          accentGlow: useDynamic && hue != null ? tint : null,
                          child: _bar(
                            context,
                            player,
                            book,
                            wide: wide,
                            accent: tint,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _bar(
    BuildContext context,
    BookPlayer player,
    LoadedBook book, {
    required bool wide,
    required Color accent,
  }) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Subtle grab handle cueing swipe-up to expand into Now Playing.
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: ExcludeSemantics(
            child: Container(
              width: 30,
              height: 3,
              decoration: BoxDecoration(
                color: context.colors.separator,
                borderRadius: BorderRadius.circular(Corner.pill),
              ),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: wide ? 68 : 54),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -220) {
                      unawaited(openNowPlaying(context));
                    } else if (v > 320 && player.playing) {
                      unawaited(HapticFeedback.lightImpact());
                      unawaited(player.pause());
                    }
                  },
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -300) {
                      unawaited(HapticFeedback.selectionClick());
                      unawaited(
                        player.skip(player.skipForwardSeconds.toDouble()),
                      );
                    } else if (v > 300) {
                      unawaited(HapticFeedback.selectionClick());
                      unawaited(
                        player.skip(-player.skipBackSeconds.toDouble()),
                      );
                    }
                  },
                  child: Pressable(
                    label: 'Open player, ${book.item.title}',
                    radius: Corner.card,
                    onPressed: () => openNowPlaying(context),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.s2,
                        Space.s1,
                        Space.s2,
                        Space.s2,
                      ),
                      child: Row(
                        children: [
                          SizedBox.square(
                            dimension: wide ? 52 : 42,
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
              ),
              if (player.undoPosition != null)
                Padding(
                  padding: const EdgeInsets.only(right: Space.s1),
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: Space.s2),
                    ),
                    onPressed: player.undo,
                    icon: const Icon(Symbols.undo_rounded, size: 16),
                    label: const Text('Undo'),
                  ),
                )
              else if (!wide)
                SkipButton(player, -player.skipBackSeconds, size: 22),
              if (wide)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _hovered ? 1.0 : 0.45,
                  child: SkipButton(player, -player.skipBackSeconds),
                ),
              PlayButton(player, size: 42),
              if (wide)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _hovered ? 1.0 : 0.45,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SkipButton(player, player.skipForwardSeconds),
                      SpeedButton(player),
                      SleepButton(player),
                      BookmarkButton(player),
                    ],
                  ),
                ),
              const SizedBox(width: Space.s2),
            ],
          ),
        ),
      ValueListenableBuilder(
        valueListenable: player.position,
        builder: (context, position, _) => LinearProgressIndicator(
          value: book.duration > 0 ? math.min(1, position / book.duration) : 0,
          minHeight: 3,
          color: accent,
          backgroundColor: context.colors.fill,
          semanticsLabel: 'Listened',
        ),
      ),
      ],
    ),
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
            final leftText = _showBookLeft
                ? '${formatDuration(math.max(0.0, book.duration - position) / player.speed)} left'
                : '${formatDuration(math.max(0.0, ch.endS - position) / player.speed)} left';
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _showBookLeft = !_showBookLeft),
              child: Text(
                player.error ?? '${ch.title} · $leftText',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: quiet,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Shows at most one banner above the miniplayer so cards never pile up.
/// Priority: cross-device handoff > next in series/queue > remote playing > notice.
class _PriorityBanner extends StatelessWidget {
  const _PriorityBanner({required this.session, required this.player});
  final Session session;
  final BookPlayer player;

  @override
  Widget build(BuildContext context) {
    if (player.otherPosition != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Space.s2),
        child: _Raised(child: OfferBar(player)),
      );
    }
    return ValueListenableBuilder<String?>(
      valueListenable: player.justFinishedId,
      builder: (context, finishedId, _) {
        if (finishedId != null) {
          return _NextInSeriesBanner(player: player);
        }
        return ValueListenableBuilder<RemoteActivity?>(
          valueListenable: player.remoteActivity,
          builder: (context, remote, _) {
            if (remote != null) {
              return Padding(
                padding: const EdgeInsets.only(bottom: Space.s2),
                child: _RemoteActivityBanner(
                  session: session,
                  player: player,
                  remote: remote,
                ),
              );
            }
            return ValueListenableBuilder<String?>(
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
                                onPressed: player.dismissOtherDeviceActive,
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
            );
          },
        );
      },
    );
  }
}

final _remoteItemProvider = StreamProvider.autoDispose.family<ItemRow?, String>(
  (ref, id) => ref.watch(queriesProvider)?.item(id) ?? const Stream.empty(),
);

class _RemoteActivityBanner extends ConsumerWidget {
  const _RemoteActivityBanner({
    required this.session,
    required this.player,
    required this.remote,
  });

  final Session session;
  final BookPlayer player;
  final RemoteActivity remote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(_remoteItemProvider(remote.itemId)).value;
    final title = item?.title ?? 'Audiobook';
    return _Raised(
      accentGlow: context.colors.accent,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s3,
          vertical: Space.s2,
        ),
        child: Row(
          children: [
            if (item != null) ...[
              SizedBox.square(
                dimension: 38,
                child: Cover(
                  itemId: item.id,
                  version: item.updatedAt,
                  hasCover: item.hasCover,
                  radius: Corner.coverSmall,
                ),
              ),
              const SizedBox(width: Space.s3),
            ] else ...[
              Icon(
                Symbols.graphic_eq_rounded,
                size: 20,
                color: context.colors.accent,
              ),
              const SizedBox(width: Space.s3),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'PLAYING ON ANOTHER DEVICE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.caption.copyWith(
                      color: context.colors.accent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '$title · ${formatClock(remote.positionS)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.callout.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s2),
            FilledButton.tonal(
              onPressed: () =>
                  unawaited(player.open(remote.itemId, at: remote.positionS)),
              child: const Text('Play here'),
            ),
            IconButton(
              tooltip: 'Dismiss',
              onPressed: player.dismissRemoteActivity,
              icon: const Icon(Symbols.close_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _Raised extends StatelessWidget {
  const _Raised({required this.child, this.accentGlow});
  final Widget child;
  final Color? accentGlow;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(Corner.card),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Container(
        decoration: BoxDecoration(
          color: context.colors.raised.withValues(alpha: 0.84),
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(
            color: accentGlow?.withValues(alpha: 0.35) ??
                context.colors.separator,
          ),
          boxShadow: [
            const BoxShadow(
              color: Color(0x29000000),
              offset: Offset(0, 8),
              blurRadius: 30,
            ),
            if (accentGlow != null)
              BoxShadow(
                color: accentGlow!.withValues(alpha: 0.16),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: child,
      ),
    ),
  );
}

class _NextInSeriesBanner extends ConsumerWidget {
  const _NextInSeriesBanner({required this.player});
  final BookPlayer player;

  Future<(String, String, bool, bool)?> _resolveNext(
    Session session,
    String finishedId,
  ) async {
    if (player.playNextQueue.isNotEmpty) {
      final id = player.playNextQueue.first;
      final row = await (session.db.select(
        session.db.item,
      )..where((i) => i.id.equals(id))).getSingleOrNull();
      if (row != null) {
        final dl = await (session.db.select(
          session.db.download,
        )..where((d) => d.itemId.equals(id))).getSingleOrNull();
        return (row.id, row.title, true, dl?.status == 'complete');
      }
    }
    final next = await session.queries.nextInSeries(finishedId);
    if (next != null) return (next.id, next.title, false, next.downloaded);
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    return ValueListenableBuilder<String?>(
      valueListenable: player.justFinishedId,
      builder: (context, finishedId, _) {
        if (finishedId == null) return const SizedBox.shrink();
        return FutureBuilder<(String, String, bool, bool)?>(
          future: _resolveNext(session, finishedId),
          builder: (context, snap) {
            final next = snap.data;
            if (next == null) return const SizedBox.shrink();
            final (id, title, fromQueue, downloaded) = next;
            return Padding(
              padding: const EdgeInsets.only(bottom: Space.s2),
              child: _Raised(
                child: Padding(
                  padding: const EdgeInsets.only(left: Space.s4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          fromQueue
                              ? 'Up next in queue: $title'
                              : 'Up next in series: $title',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.callout,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          player.clearJustFinished();
                          if (fromQueue) unawaited(player.removeFromQueue(id));
                          unawaited(player.open(id));
                        },
                        child: const Text('Play next'),
                      ),
                      if (!downloaded)
                        IconButton(
                          tooltip: 'Download next book',
                          onPressed: () {
                            unawaited(session.downloads.add(id));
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
