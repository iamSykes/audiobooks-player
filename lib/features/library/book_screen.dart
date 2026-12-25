import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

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

class BookScreen extends ConsumerWidget {
  const BookScreen({required this.itemId, super.key});
  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_itemProvider(itemId));
    final item = async.value;
    final chapters = ref.watch(_chaptersProvider(itemId)).value ?? const [];
    final details = ref.watch(_detailsProvider(itemId));
    final wide = MediaQuery.sizeOf(context).width >= 720;
    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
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
                  child: _About(
                    item,
                    ref.watch(_progressProvider(itemId)).value,
                    wide: wide,
                  ),
                ),
              ),
              // Before the chapters, since there can be hundreds of those.
              if (item.seriesDisplay != null)
                for (final name
                    in ref
                            .watch(
                              namesProvider((item: item, by: Relation.series)),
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
              const SliverPadding(padding: EdgeInsets.only(bottom: Space.s12)),
            ],
          ],
        ),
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

class _About extends ConsumerWidget {
  const _About(this.item, this.progress, {required this.wide});
  final ItemRow item;
  final ProgressRow? progress;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = SizedBox(
      width: wide ? 280 : 240,
      child: Cover(
        itemId: item.id,
        version: item.updatedAt,
        hasCover: item.hasCover,
        radius: Corner.coverHero,
      ),
    );
    final details = _details(context, ref.watch(playerProvider));
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              cover,
              const SizedBox(width: Space.s8),
              Expanded(child: details),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: cover),
              const SizedBox(height: Space.s6),
              details,
            ],
          );
  }

  Widget _details(BuildContext context, BookPlayer? player) {
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    final p = progress;
    final percent = p == null || item.durationS <= 0
        ? 0.0
        : p.positionS / item.durationS;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookTitle(item),
        if (item.subtitle != null) Text(item.subtitle!, style: quiet),
        const SizedBox(height: Space.s2),
        if (item.authorDisplay != null)
          AuthorLinks(item, key: ValueKey(item.id)),
        const SizedBox(height: Space.s1),
        if (item.narratorDisplay != null)
          NarratorLinks(item, key: ValueKey('${item.id} narrator')),
        if (item.seriesDisplay != null)
          SeriesLinks(item, key: ValueKey('${item.id} series')),
        Text(
          [
            formatDuration(item.durationS),
            if (item.publishedYear != null) '${item.publishedYear}',
            ?item.publisher,
          ].join(' · '),
          style: quiet,
        ),
        if (p != null && p.isFinished)
          Padding(
            padding: const EdgeInsets.only(top: Space.s4),
            child: Text(
              'Finished',
              style: context.type.headline.copyWith(
                color: context.colors.success,
              ),
            ),
          )
        else if (percent > 0) ...[
          const SizedBox(height: Space.s4),
          ThinProgress(percent),
          const SizedBox(height: Space.s1),
          Text(
            player != null && player.book?.item.id == item.id
                ? formatDurationLeft(
                    item.durationS - p!.positionS,
                    player.speed,
                  )
                : '${formatDuration(item.durationS - p!.positionS)} left',
            style: context.type.caption.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
        if (player != null) ...[
          const SizedBox(height: Space.s5),
          _Actions(item, progress, player),
        ],
        _CompanionFilesSection(item.id),
        if (item.description != null) ...[
          const SizedBox(height: Space.s5),
          SelectableText(
            htmlToText(item.description!),
            style: context.type.body,
          ),
        ],
      ],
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
      padding: const EdgeInsets.only(top: Space.s4),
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
                  : const Icon(Symbols.picture_as_pdf_rounded, size: 18),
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
  const _Actions(this.item, this.progress, this.player);
  final ItemRow item;
  final ProgressRow? progress;
  final BookPlayer player;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) {
      final here = player.book?.item.id == item.id;
      final playing = here && player.playing;
      final finished = progress?.isFinished ?? false;
      final started = !finished && (progress?.positionS ?? 0) > 0;
      final queued = player.playNextQueue.contains(item.id);
      return Wrap(
        spacing: Space.s2,
        runSpacing: Space.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: () => playing ? player.pause() : player.open(item.id),
            icon: Icon(
              playing ? Symbols.pause_rounded : Symbols.play_arrow_rounded,
              fill: 1,
            ),
            label: Text(
              playing
                  ? 'Pause'
                  : started
                  ? 'Resume'
                  : finished
                  ? 'Play again'
                  : 'Play',
            ),
          ),
          TextButton.icon(
            onPressed: () => unawaited(
              queued
                  ? player.removeFromQueue(item.id)
                  : player.addToQueue(item.id),
            ),
            icon: Icon(
              queued
                  ? Symbols.playlist_add_check_rounded
                  : Symbols.queue_music_rounded,
              size: 20,
            ),
            label: Text(queued ? 'In queue' : 'Play next'),
          ),
          TextButton(
            onPressed: () => player.setFinished(item.id, finished: !finished),
            child: Text(finished ? 'Mark as not finished' : 'Mark as finished'),
          ),
          if (!finished) _PlanButton(item),
          _AddToShelfButton(item),
          if (started && !(progress?.hidden ?? false))
            _RemoveFromContinueButton(item),
          DownloadButton(item.id, label: true),
        ],
      );
    },
  );
}

class _AddToShelfButton extends ConsumerWidget {
  const _AddToShelfButton(this.item);
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    onPressed: () => unawaited(
      showAddToShelfSheet(
        context,
        ref,
        itemId: item.id,
        libraryId: item.libraryId,
        title: item.title,
      ),
    ),
    icon: const Icon(Symbols.library_add_rounded, size: 20),
    label: const Text('Add to shelf'),
  );
}

class _RemoveFromContinueButton extends ConsumerWidget {
  const _RemoveFromContinueButton(this.item);
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () => unawaited(
        removeFromContinueListening(context, session, item.id, item.title),
      ),
      icon: const Icon(Symbols.visibility_off_rounded, size: 18),
      label: const Text('Remove from Continue'),
    );
  }
}

class _PlanButton extends ConsumerWidget {
  const _PlanButton(this.item);
  final ItemRow item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final planned = ref.watch(isPlannedProvider(item.id)).value;
    if (session == null || planned == null) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () => session.progress.editPlanned<void>(
        (s, now) => planned
            ? s.remove(item.libraryId, item.id, now)
            : s.add(item.libraryId, item.id, now),
      ),
      icon: Icon(
        planned ? Symbols.bookmark_added_rounded : Symbols.bookmark_add_rounded,
        size: 20,
      ),
      label: Text(planned ? 'Planned' : 'Add to Planned'),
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
