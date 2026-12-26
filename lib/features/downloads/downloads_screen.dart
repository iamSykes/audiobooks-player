import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../downloads/download_manager.dart';
import '../library/library_screen.dart' show openBook;
import '../player/player_controls.dart';
import '../library/cover.dart';
import '../library/library_queries.dart';
import '../library/library_screen.dart' show OfflineLabel;
import 'download_button.dart';

typedef _Entry = ({DownloadRow row, ItemRow item});

/// Read once per change: the saved details of a book can be long.
final downloadsProvider = StreamProvider<List<_Entry>>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.downloads()
          .map(
            (rows) => [
              for (final r in rows)
                (row: r, item: SavedBook.fromJson(r.metadata).item),
            ],
          ) ??
      const Stream.empty(),
);

enum _DownloadFilter { all, inProgress, notStarted, finished }

final _downloadProgressMapProvider =
    StreamProvider.autoDispose<Map<String, ProgressRow>>((ref) {
      final db = ref.watch(sessionProvider)?.db;
      if (db == null) return const Stream.empty();
      return db
          .select(db.progress)
          .watch()
          .map((rows) => {for (final r in rows) r.itemId: r});
    });

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({required this.onBrowse, super.key});
  final VoidCallback onBrowse;

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  _DownloadFilter _filter = _DownloadFilter.all;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final all = ref.watch(downloadsProvider).value ?? const [];
    final progressMap =
        ref.watch(_downloadProgressMapProvider).value ?? const {};
    final saved = all.where((d) => d.row.status == 'complete');
    final space = saved.fold(0, (sum, d) => sum + d.row.totalBytes);
    final filtered = switch (_filter) {
      _DownloadFilter.all => all,
      _DownloadFilter.inProgress => all.where((d) {
        final p = progressMap[d.row.itemId];
        return p != null && !p.isFinished && p.positionS > 0;
      }).toList(),
      _DownloadFilter.notStarted => all.where((d) {
        final p = progressMap[d.row.itemId];
        return p == null || (!p.isFinished && p.positionS <= 0);
      }).toList(),
      _DownloadFilter.finished => all.where((d) {
        final p = progressMap[d.row.itemId];
        return p != null && p.isFinished;
      }).toList(),
    };
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(Space.s5),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Downloads', style: context.type.display),
                    ),
                    OfflineLabel(session),
                  ],
                ),
                if (saved.isNotEmpty)
                  Text(
                    '${saved.length == 1 ? '1 book' : '${saved.length} books'}'
                    ' · ${formatBytes(space)}',
                    style: context.type.callout.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                if (all.isNotEmpty) ...[
                  const SizedBox(height: Space.s3),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (f, label) in const [
                          (_DownloadFilter.all, 'All'),
                          (_DownloadFilter.inProgress, 'In progress'),
                          (_DownloadFilter.notStarted, 'Not started'),
                          (_DownloadFilter.finished, 'Finished'),
                        ]) ...[
                          IntrinsicWidth(
                            child: AppChip(
                              label: label,
                              selected: _filter == f,
                              onPressed: () => setState(() => _filter = f),
                            ),
                          ),
                          const SizedBox(width: Space.s2),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (all.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              'Books you download play without a connection.',
              action: 'Browse library',
              onAction: widget.onBrowse,
            ),
          )
        else if (filtered.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState('No downloads match this filter.'),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Space.s3, 0, Space.s3, Space.s8),
            sliver: SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, i) => _Tile(
                session,
                filtered[i],
                key: ValueKey(filtered[i].row.itemId),
              ),
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.session, this.entry, {super.key});
  final Session session;
  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final (:row, :item) = entry;
    final failed = row.status == 'failed';
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Row(
        children: [
          Expanded(
            child: Pressable(
              onPressed: () => openBook(context, row.itemId),
              radius: Corner.card,
              child: Padding(
                padding: const EdgeInsets.all(Space.s2),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 56,
                      child: Cover(
                        itemId: item.id,
                        version: item.updatedAt,
                        hasCover: item.hasCover,
                        radius: Corner.coverSmall,
                      ),
                    ),
                    const SizedBox(width: Space.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.headline,
                          ),
                          if (item.authorDisplay != null)
                            Text(
                              item.authorDisplay!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.caption.copyWith(
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ValueListenableBuilder(
                            valueListenable: session.downloads.active,
                            builder: (context, active, _) => Text(
                              '${downloadStatus(row, active)}'
                              '${row.keep ? ' · Kept' : ''}',
                              style: context.type.caption.copyWith(
                                color: failed
                                    ? context.colors.danger
                                    : context.colors.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Also streams a book that is still on its way.
          BookPlayButton(row.itemId, item.title, size: 36),
          DownloadButton(row.itemId),
          if (row.status != 'complete')
            IconButton(
              tooltip: 'Cancel download',
              onPressed: () => unawaited(confirmDelete(context, session, row)),
              icon: const Icon(Symbols.close_rounded, size: 20),
            ),
        ],
      ),
    );
  }

  DownloadRow get row => entry.row;
}
