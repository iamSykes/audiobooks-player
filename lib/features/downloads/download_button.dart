import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../downloads/download_manager.dart';
import '../library/library_queries.dart';

final downloadProvider = StreamProvider.autoDispose
    .family<DownloadRow?, String>(
      (ref, id) =>
          ref.watch(queriesProvider)?.download(id) ?? const Stream.empty(),
    );

/// False if the server does not let this account download.
final mayDownloadProvider = StreamProvider.autoDispose<bool>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting('can_download')
          .map((v) => v != '0') ??
      const Stream.empty(),
);

/// "120 MB of 312 MB", or what went wrong.
String downloadStatus(DownloadRow d, ActiveDownload? active) {
  final size = formatBytes(d.totalBytes);
  final here = active?.itemId == d.itemId ? active : null;
  return switch (d.status) {
    'complete' => size,
    'paused' => 'Paused · $size',
    'failed' => d.lastError ?? 'The download did not work.',
    _ when here == null => 'Waiting · $size',
    _ when here.waiting => 'Waiting for the connection',
    _ => '${formatBytes(here.received)} of $size',
  };
}

/// Shows the state of a book's download and offers the next step.
class DownloadButton extends ConsumerWidget {
  const DownloadButton(this.itemId, {this.label = false, super.key});
  final String itemId;

  /// Adds words, for the book page.
  final bool label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final state = ref.watch(downloadProvider(itemId));
    if (session == null || !state.hasValue) return const SizedBox.shrink();
    final downloads = session.downloads;
    final row = state.value;
    if (row == null) {
      if (!(ref.watch(mayDownloadProvider).value ?? true)) {
        return label
            ? Padding(
                padding: const EdgeInsets.all(Space.s2),
                child: Text(
                  'Your account may not download books.',
                  style: context.type.caption.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              )
            : const SizedBox.shrink();
      }
      return _button(
        icon: const Icon(Symbols.download_rounded, size: 20),
        text: 'Download',
        onPressed: () => unawaited(_add(context, downloads)),
      );
    }
    switch (row.status) {
      case 'complete':
        return PopupMenuButton<VoidCallback>(
          tooltip: 'Downloaded',
          color: context.colors.raised,
          onSelected: (action) => action(),
          itemBuilder: (_) => [
            CheckedPopupMenuItem(
              checked: row.keep,
              value: () =>
                  unawaited(downloads.setKeep(itemId, keep: !row.keep)),
              child: const Text('Keep after finishing'),
            ),
            PopupMenuItem(
              value: () => unawaited(confirmDelete(context, session, row)),
              child: const Text('Delete download'),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.all(Space.s2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Symbols.download_done_rounded,
                  size: 20,
                  color: context.colors.accent,
                ),
                if (label)
                  Padding(
                    padding: const EdgeInsets.only(left: Space.s2),
                    child: Text(
                      'Downloaded',
                      style: context.type.headline.copyWith(
                        color: context.colors.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      case 'failed':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _button(
              icon: Icon(
                Symbols.error_rounded,
                size: 20,
                color: context.colors.danger,
              ),
              text: 'Retry download',
              onPressed: () => unawaited(_add(context, downloads)),
            ),
            if (label)
              Flexible(
                child: Text(
                  downloadStatus(row, null),
                  style: context.type.caption.copyWith(
                    color: context.colors.danger,
                  ),
                ),
              ),
          ],
        );
      case 'paused':
        return _button(
          icon: _ring(context, null, Symbols.play_arrow_rounded),
          text: 'Resume download',
          onPressed: () => unawaited(downloads.resume(itemId)),
        );
    }
    return ValueListenableBuilder(
      valueListenable: downloads.active,
      builder: (context, active, _) => _button(
        icon: _ring(
          context,
          active?.itemId == itemId ? active!.fraction : 0,
          Symbols.pause_rounded,
        ),
        text: 'Pause download',
        note: downloadStatus(row, active),
        onPressed: () => unawaited(downloads.pause(itemId)),
      ),
    );
  }

  Widget _button({
    required Widget icon,
    required String text,
    required VoidCallback onPressed,
    String? note,
  }) => label
      ? Tooltip(
          message: note == null ? '' : text,
          child: TextButton.icon(
            onPressed: onPressed,
            icon: icon,
            label: Text(note ?? text),
          ),
        )
      : IconButton(tooltip: text, onPressed: onPressed, icon: icon);

  Widget _ring(BuildContext context, double? value, IconData icon) =>
      SizedBox.square(
        dimension: 24,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: value ?? 1,
              strokeWidth: 2.5,
              color: value == null
                  ? context.colors.textTertiary
                  : context.colors.accent,
              backgroundColor: context.colors.fillStrong,
              semanticsLabel: 'Downloaded',
            ),
            Icon(icon, size: 14, fill: 1),
          ],
        ),
      );

  Future<void> _add(BuildContext context, DownloadManager downloads) async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = await downloads.add(itemId);
    if (problem != null) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(problem)));
    }
  }
}

Future<void> confirmDelete(
  BuildContext context,
  Session session,
  DownloadRow row,
) async {
  final title = SavedBook.fromJson(row.metadata).item.title;
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete this download?'),
      content: Text(
        '"$title" takes up ${formatBytes(row.totalBytes)} on this device. '
        'Your place and bookmarks are kept.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.colors.danger,
            foregroundColor: context.colors.canvas,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete download'),
        ),
      ],
    ),
  );
  if (yes ?? false) await session.downloads.remove(row.itemId);
}
