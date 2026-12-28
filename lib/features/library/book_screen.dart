import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/api/abs_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/db/database.dart';
import '../../core/html_text.dart';
import '../../core/session.dart';
import '../../playback/book_player.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../downloads/download_button.dart';
import '../player/mini_player.dart';
import '../player/now_playing_screen.dart';
import 'cover.dart';
import 'library_queries.dart';
import 'related_books.dart';
import 'shelf_actions.dart';
import '../profile/profile_queries.dart';

final _companionFilesProvider = FutureProvider.autoDispose
    .family<List<CompanionFile>, String>((ref, id) async {
      final session = ref.watch(sessionProvider);
      if (session == null) return const [];
      try {
        return await session.client.companionFiles(id);
      } catch (_) {
        return const [];
      }
    }, retry: (_, _) => null);

final _itemProvider = StreamProvider.autoDispose.family<ItemRow?, String>(
  (ref, id) => ref.watch(queriesProvider)?.item(id) ?? const Stream.empty(),
);
final _progressProvider = StreamProvider.autoDispose
    .family<ProgressRow?, String>(
      (ref, id) =>
          ref.watch(queriesProvider)?.progress(id) ?? const Stream.empty(),
    );
final _chaptersProvider = StreamProvider.autoDispose
    .family<List<ChapterRow>, String>(
      (ref, id) =>
          ref.watch(queriesProvider)?.chapters(id) ?? const Stream.empty(),
    );

/// Fetches chapters the first time a book is opened. False without them.
final _detailsProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  id,
) async {
  try {
    await ref.watch(sessionProvider)?.sync.ensureDetails(id);
    return true;
  } on ApiException catch (_) {
    return false;
  }
}, retry: (_, _) => null);

final _ratingProvider = StreamProvider.autoDispose.family<ItemNoteRow?, String>((
  ref,
  id,
) {
  final session = ref.watch(sessionProvider);
  if (session == null) return const Stream.empty();
  return (session.db.select(
    session.db.itemNote,
  )..where((n) => n.itemId.equals(id))).watchSingleOrNull();
});

class BookScreen extends ConsumerWidget {
  const BookScreen({required this.itemId, super.key});
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_itemProvider(itemId));
    final item = async.value;
    final progress = ref.watch(_progressProvider(itemId)).value;
    final chapters = ref.watch(_chaptersProvider(itemId)).value ?? const [];
    final details = ref.watch(_detailsProvider(itemId));
    final player = ref.watch(playerProvider);
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final session = ref.watch(sessionProvider);
    final coverFuture = (session != null && item != null && item.hasCover)
        ? session.covers.get(item.id, item.updatedAt)
        : null;
    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      floatingActionButton: const NowPlayingOrb(),
      body: Stack(
        children: [
          if (coverFuture != null)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 560,
              child: IgnorePointer(
                child: FutureBuilder<File?>(
                  future: coverFuture,
                  builder: (context, snap) {
                    final file = snap.data;
                    if (file == null) return const SizedBox.shrink();
                    final canvas = context.colors.canvas;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: 0.28,
                          child: Transform.scale(
                            scale: 1.25,
                            child: ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: 40,
                                sigmaY: 40,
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
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.38, 0.72, 1.0],
                              colors: [
                                canvas.withValues(alpha: 0.18),
                                canvas.withValues(alpha: 0.45),
                                canvas.withValues(alpha: 0.88),
                                canvas,
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.s2,
                      vertical: Space.s2,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Symbols.arrow_back_rounded),
                        ),
                        const Spacer(),
                        if (item != null && player != null)
                          _BookMoreMenu(item, progress, player),
                      ],
                    ),
                  ),
                ),
                if (item == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: async.isLoading
                        ? const SizedBox.shrink()
                        : const EmptyState('This book is no longer available.'),
                  )
                else ...[
                  _centered(
                    SliverToBoxAdapter(
                      child: _About(item, progress, wide: wide),
                    ),
                  ),
                  // Before the chapters, since there can be hundreds of those.
                  if (item.seriesDisplay != null)
                    for (final name
                        in ref
                                .watch(
                                  namesProvider((
                                    item: item,
                                    by: Relation.series,
                                  )),
                                )
                                .value ??
                            const <String>[])
                      _centered(SeriesSection(item, name, key: ValueKey(name))),
                  if (chapters.isEmpty && !(details.value ?? false))
                    _centered(
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: Space.s8),
                          child: Text(
                            details.isLoading
                                ? 'Loading chapters…'
                                : 'Chapters will load when the server can be '
                                      'reached.',
                            style: context.type.callout.copyWith(
                              color: context.colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (chapters.isNotEmpty) ...[
                    _centered(
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: Space.s8,
                            bottom: Space.s2,
                          ),
                          child: Text(
                            chapters.length == 1
                                ? '1 chapter'
                                : '${chapters.length} chapters',
                            style: context.type.title2,
                          ),
                        ),
                      ),
                    ),
                    _centered(
                      SliverList.separated(
                        itemCount: chapters.length,
                        separatorBuilder: (context, _) =>
                            Divider(height: 1, color: context.colors.separator),
                        itemBuilder: (context, i) => _Chapter(
                          chapters[i],
                          onPressed: () => ref
                              .read(playerProvider)
                              ?.open(itemId, at: chapters[i].startS),
                        ),
                      ),
                    ),
                  ],
                  const SliverPadding(
                    padding: EdgeInsets.only(bottom: Space.s12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// At most 960 wide, in the middle of wide windows.
  Widget _centered(Widget sliver) => SliverLayoutBuilder(
    builder: (context, box) => SliverPadding(
      padding: EdgeInsets.symmetric(
        horizontal: math.max(Space.s5, (box.crossAxisExtent - 960) / 2),
      ),
      sliver: sliver,
    ),
  );
}

class _BookMoreMenu extends ConsumerWidget {
  const _BookMoreMenu(this.item, this.progress, this.player);
  final ItemRow item;
  final ProgressRow? progress;
  final BookPlayer player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final finished = progress?.isFinished ?? false;
    final started = !finished && (progress?.positionS ?? 0) > 0;
    final canHide = session != null && started && !(progress?.hidden ?? false);
    final download = ref.watch(downloadProvider(item.id)).value;
    final canDeleteDownload =
        session != null && download != null && download.status == 'complete';
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More options',
      color: context.colors.raised,
      icon: const Icon(Symbols.more_horiz_rounded),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => player.setFinished(item.id, finished: !finished),
          child: Row(
            children: [
              Icon(
                finished
                    ? Symbols.replay_rounded
                    : Symbols.check_circle_rounded,
                size: 20,
              ),
              const SizedBox(width: Space.s3),
              Text(finished ? 'Mark as not finished' : 'Mark as finished'),
            ],
          ),
        ),
        if (canHide)
          PopupMenuItem(
            value: () => unawaited(
              removeFromContinueListening(
                context,
                session,
                item.id,
                item.title,
              ),
            ),
            child: const Row(
              children: [
                Icon(Symbols.visibility_off_rounded, size: 20),
                SizedBox(width: Space.s3),
                Text('Remove from Continue'),
              ],
            ),
          ),
        if (canDeleteDownload)
          PopupMenuItem(
            value: () => unawaited(confirmDelete(context, session, download)),
            child: Row(
              children: [
                Icon(
                  Symbols.delete_rounded,
                  size: 20,
                  color: context.colors.danger,
                ),
                const SizedBox(width: Space.s3),
                Text(
                  'Delete download',
                  style: TextStyle(color: context.colors.danger),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _About extends ConsumerWidget {
  const _About(this.item, this.progress, {required this.wide});
  final ItemRow item;
  final ProgressRow? progress;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final rating = ref.watch(_ratingProvider(item.id)).value?.rating ?? 0;
    final cover = GestureDetector(
      onTap: () {
        if (ref.read(playerProvider)?.book?.item.id == item.id) {
          unawaited(openNowPlaying(context));
        }
      },
      child: Container(
        width: wide ? 260 : 220,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Corner.coverHero),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.36),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Cover(
          itemId: item.id,
          version: item.updatedAt,
          hasCover: item.hasCover,
          radius: Corner.coverHero,
        ),
      ),
    );
    final header = _heroInfo(context, player, rating, centered: !wide);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CompanionFilesSection(item.id),
        if (item.description != null &&
            item.description!.trim().isNotEmpty) ...[
          const SizedBox(height: Space.s6),
          _CollapsibleDescription(htmlToText(item.description!)),
        ],
        const SizedBox(height: Space.s6),
        _DetailsCard(item),
      ],
    );

    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cover,
              const SizedBox(width: Space.s8),
              Expanded(child: header),
            ],
          ),
          body,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.s2),
        Center(child: cover),
        const SizedBox(height: Space.s6),
        header,
        body,
      ],
    );
  }

  Widget _heroInfo(
    BuildContext context,
    BookPlayer? player,
    int rating, {
    required bool centered,
  }) {
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    final p = progress;
    final percent = p == null || item.durationS <= 0
        ? 0.0
        : (p.positionS / item.durationS).clamp(0.0, 1.0);
    final meta = [
      if (item.durationS > 0) formatDuration(item.durationS),
      if (item.publishedYear != null) '${item.publishedYear}',
      if (rating > 0) '★ $rating',
    ].join(' · ');
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        DefaultTextStyle.merge(
          textAlign: centered ? TextAlign.center : TextAlign.start,
          child: BookTitle(item),
        ),
        if (item.subtitle != null && item.subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: Space.s1),
          Text(
            item.subtitle!,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: quiet,
          ),
        ],
        if (item.authorDisplay != null) ...[
          const SizedBox(height: Space.s2),
          AuthorLinks(item, key: ValueKey(item.id), centered: centered),
        ],
        if (item.seriesDisplay != null) ...[
          const SizedBox(height: Space.s1),
          SeriesLinks(
            item,
            key: ValueKey('${item.id} series'),
            centered: centered,
          ),
        ],
        if (meta.isNotEmpty) ...[
          const SizedBox(height: Space.s2),
          Text(
            meta,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: context.type.caption.copyWith(
              color: context.colors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
        if (p != null && p.isFinished) ...[
          const SizedBox(height: Space.s4),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s3,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: context.colors.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(Corner.pill),
            ),
            child: Text(
              'Finished',
              style: context.type.caption.copyWith(
                color: context.colors.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ] else if (percent > 0 || (player != null && player.book?.item.id == item.id)) ...[
          const SizedBox(height: Space.s4),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: centered ? double.infinity : 420,
            ),
            child: player == null
                ? Column(
                    crossAxisAlignment: centered
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      ThinProgress(percent),
                      const SizedBox(height: 6),
                      Text(
                        '${formatDuration(item.durationS - p!.positionS)} left',
                        style: context.type.caption.copyWith(
                          color: context.colors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  )
                : ListenableBuilder(
                    listenable: player,
                    builder: (context, _) {
                      final here = player.book?.item.id == item.id;
                      final playing = here && player.playing;
                      final remote = player.remoteActivity.value;
                      final remoteHere =
                          !playing && remote != null && remote.itemId == item.id;
                      if (!here) {
                        return Column(
                          crossAxisAlignment: centered
                              ? CrossAxisAlignment.center
                              : CrossAxisAlignment.start,
                          children: [
                            ThinProgress(percent),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (remoteHere) ...[
                                  Icon(
                                    Symbols.graphic_eq_rounded,
                                    size: 14,
                                    color: context.colors.accent,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  remoteHere
                                      ? 'Playing on another device · ${formatClock(remote.positionS)}'
                                      : '${formatDuration(item.durationS - p!.positionS)} left',
                                  style: context.type.caption.copyWith(
                                    color: remoteHere
                                        ? context.colors.accent
                                        : context.colors.textSecondary,
                                    fontWeight: remoteHere
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      }
                      return ValueListenableBuilder(
                        valueListenable: player.position,
                        builder: (context, pos, _) {
                          final total = player.book!.duration;
                          final liveFrac = total > 0
                              ? (pos / total).clamp(0.0, 1.0)
                              : percent;
                          final left = (total - pos).clamp(0.0, total);
                          return Column(
                            crossAxisAlignment: centered
                                ? CrossAxisAlignment.center
                                : CrossAxisAlignment.start,
                            children: [
                              ThinProgress(liveFrac),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (playing) ...[
                                    Icon(
                                      Symbols.graphic_eq_rounded,
                                      size: 14,
                                      color: context.colors.accent,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    playing
                                        ? 'Playing · ${formatDurationLeft(left, player.speed)}'
                                        : formatDurationLeft(
                                            left,
                                            player.speed,
                                          ),
                                    style: context.type.caption.copyWith(
                                      color: playing
                                          ? context.colors.accent
                                          : context.colors.textSecondary,
                                      fontWeight: playing
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
        if (player != null) ...[
          const SizedBox(height: Space.s5),
          _Actions(item, progress, player, wide: !centered),
        ],
      ],
    );
  }
}

class _CollapsibleDescription extends StatefulWidget {
  const _CollapsibleDescription(this.text);
  final String text;

  @override
  State<_CollapsibleDescription> createState() =>
      _CollapsibleDescriptionState();
}

class _CollapsibleDescriptionState extends State<_CollapsibleDescription> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final long = widget.text.length > 320;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!long || _expanded)
          SelectableText(
            widget.text,
            style: context.type.body.copyWith(
              height: 1.55,
              color: context.colors.text.withValues(alpha: 0.92),
            ),
          )
        else
          Text(
            widget.text,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: context.type.body.copyWith(
              height: 1.55,
              color: context.colors.text.withValues(alpha: 0.92),
            ),
          ),
        if (long)
          Padding(
            padding: const EdgeInsets.only(top: Space.s1),
            child: Pressable(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded ? 'Show less' : 'More',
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

class _DetailsCard extends ConsumerWidget {
  const _DetailsCard(this.item);
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = <(String, Widget)>[
      if (item.narratorDisplay != null &&
          item.narratorDisplay!.trim().isNotEmpty)
        (
          'Narrator',
          NarratorLinks(
            item,
            key: ValueKey('${item.id} narrator'),
            showPrefix: false,
          ),
        ),
      if (item.publisher != null && item.publisher!.trim().isNotEmpty)
        ('Publisher', Text(item.publisher!, style: context.type.callout)),
      if (item.sizeBytes > 0)
        (
          'Size',
          Text(
            formatBytes(item.sizeBytes),
            style: context.type.callout.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      if (item.numTracks > 0)
        (
          'Tracks',
          Text(
            '${item.numTracks}',
            style: context.type.callout.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      if (item.language != null && item.language!.trim().isNotEmpty)
        ('Language', Text(item.language!, style: context.type.callout)),
      ('Your rating', _InlineStarRating(item.id)),
    ];
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.separator.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: Space.s4,
                endIndent: Space.s4,
                color: context.colors.separator,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.s4,
                vertical: Space.s3,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      rows[i].$1,
                      style: context.type.callout.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.s3),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: DefaultTextStyle.merge(
                        textAlign: TextAlign.end,
                        child: rows[i].$2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompanionFilesSection extends ConsumerStatefulWidget {
  const _CompanionFilesSection(this.itemId);
  final String itemId;

  @override
  ConsumerState<_CompanionFilesSection> createState() =>
      _CompanionFilesSectionState();
}

class _CompanionFilesSectionState
    extends ConsumerState<_CompanionFilesSection> {
  String? _opening;

  Future<void> _open(CompanionFile file) async {
    final session = ref.read(sessionProvider);
    if (session == null) return;
    setState(() => _opening = file.ino);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final base = await getTemporaryDirectory();
      final safeName = file.filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final dest = File(
        p.join(base.path, 'companions', widget.itemId, safeName),
      );
      if (!await dest.exists()) {
        await session.client.downloadFileTo(widget.itemId, file.ino, dest);
      }
      if (Platform.isWindows) {
        await Process.run('cmd', ['/c', 'start', '', dest.path]);
      } else if (Platform.isAndroid) {
        await const MethodChannel(
          'audiobooks/open',
        ).invokeMethod<void>('file', {'path': dest.path});
      } else {
        await Process.run('xdg-open', [dest.path]);
      }
    } catch (e) {
      if (mounted) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text('Could not open ${file.filename}: $e')),
          );
      }
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final files =
        ref.watch(_companionFilesProvider(widget.itemId)).value ?? const [];
    if (files.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.s5),
      child: Wrap(
        spacing: Space.s2,
        runSpacing: Space.s2,
        children: [
          for (final f in files)
            OutlinedButton.icon(
              onPressed: _opening == f.ino ? null : () => unawaited(_open(f)),
              icon: _opening == f.ino
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      f.filename.toLowerCase().endsWith('.pdf')
                          ? Symbols.picture_as_pdf_rounded
                          : Symbols.menu_book_rounded,
                      size: 18,
                    ),
              label: Text(
                f.sizeBytes > 0
                    ? '${f.filename} (${formatBytes(f.sizeBytes)})'
                    : f.filename,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.item, this.progress, this.player, {required this.wide});
  final ItemRow item;
  final ProgressRow? progress;
  final BookPlayer player;
  final bool wide;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) {
      final here = player.book?.item.id == item.id;
      final playing = here && player.playing;
      final waiting = here && player.waiting;
      final remote = player.remoteActivity.value;
      final remoteHere = !playing && remote != null && remote.itemId == item.id;
      final finished = progress?.isFinished ?? false;
      final started = !finished && (progress?.positionS ?? 0) > 0;
      final queued = player.playNextQueue.contains(item.id);
      final primary = SizedBox(
        width: wide ? null : double.infinity,
        height: 50,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: Space.s6),
            shape: const StadiumBorder(),
          ),
          onPressed: () => playing
              ? player.pause()
              : player.open(item.id, at: remoteHere ? remote.positionS : null),
          icon: waiting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  playing ? Symbols.pause_rounded : Symbols.play_arrow_rounded,
                  fill: 1,
                ),
          label: Text(
            playing
                ? 'Pause'
                : remoteHere
                ? 'Continue here'
                : started
                ? 'Resume'
                : finished
                ? 'Play again'
                : 'Play',
          ),
        ),
      );
      final tiles = ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 420 : double.infinity),
        child: Row(
          children: [
            Expanded(
              child: _ActionTile(
                icon: queued
                    ? Symbols.playlist_add_check_rounded
                    : Symbols.queue_music_rounded,
                label: queued ? 'Queued' : 'Queue',
                tooltip: queued ? 'Remove from queue' : 'Play next',
                active: queued,
                onPressed: () => unawaited(
                  queued
                      ? player.removeFromQueue(item.id)
                      : player.addToQueue(item.id),
                ),
              ),
            ),
            if (!finished) ...[
              const SizedBox(width: Space.s2),
              Expanded(child: _PlanTile(item)),
            ],
            const SizedBox(width: Space.s2),
            Expanded(child: _ShelfTile(item)),
            const SizedBox(width: Space.s2),
            Expanded(child: DownloadButton(item.id, tile: true)),
          ],
        ),
      );
      return Column(
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.stretch,
        children: [
          primary,
          const SizedBox(height: Space.s3),
          tiles,
        ],
      );
    },
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = active ? context.colors.accent : context.colors.text;
    final tile = Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: Container(
          width: double.infinity,
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: Space.s1),
          decoration: BoxDecoration(
            color: active
                ? context.colors.accent.withValues(alpha: 0.14)
                : context.colors.fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? context.colors.accent.withValues(alpha: 0.35)
                  : context.colors.separator,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: color, fill: active ? 1 : 0),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? tile : Tooltip(message: tooltip!, child: tile);
  }
}

class _ShelfTile extends ConsumerWidget {
  const _ShelfTile(this.item);
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _ActionTile(
    icon: Symbols.library_add_rounded,
    label: 'Shelf',
    tooltip: 'Add to shelf',
    onPressed: () => unawaited(
      showAddToShelfSheet(
        context,
        ref,
        itemId: item.id,
        libraryId: item.libraryId,
        title: item.title,
      ),
    ),
  );
}

class _PlanTile extends ConsumerWidget {
  const _PlanTile(this.item);
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final planned = ref.watch(isPlannedProvider(item.id)).value;
    if (session == null || planned == null) return const SizedBox(height: 62);
    return _ActionTile(
      icon: planned
          ? Symbols.bookmark_added_rounded
          : Symbols.bookmark_add_rounded,
      label: planned ? 'Planned' : 'Plan',
      tooltip: planned ? 'Remove from Planned' : 'Add to Planned',
      active: planned,
      onPressed: () => session.progress.editPlanned<void>(
        (s, now) => planned
            ? s.remove(item.libraryId, item.id, now)
            : s.add(item.libraryId, item.id, now),
      ),
    );
  }
}

class _Chapter extends StatelessWidget {
  const _Chapter(this.chapter, {required this.onPressed});
  final ChapterRow chapter;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        vertical: Space.s3,
        horizontal: Space.s2,
      ),
      child: Row(
        children: [
          Expanded(child: Text(chapter.title, style: context.type.body)),
          const SizedBox(width: Space.s4),
          Text(
            formatDuration(chapter.endS - chapter.startS),
            style: context.type.caption.copyWith(
              color: context.colors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}

class _InlineStarRating extends ConsumerWidget {
  const _InlineStarRating(this.itemId);
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final current = ref.watch(_ratingProvider(itemId)).value;
    final stars = current?.rating ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            tooltip: n == stars ? 'Clear rating' : 'Rate $n of 5',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.all(2),
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            onPressed: () {
              unawaited(HapticFeedback.selectionClick());
              unawaited(
                NotesStore(session.db).save(
                  itemId,
                  rating: n == stars ? null : n,
                  note: current?.note,
                ),
              );
            },
            icon: Icon(
              Symbols.star_rounded,
              size: 20,
              fill: n <= stars ? 1 : 0,
              color: n <= stars
                  ? context.colors.accent
                  : context.colors.textTertiary,
            ),
          ),
      ],
    );
  }
}
