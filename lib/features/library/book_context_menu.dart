import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import 'library_queries.dart';
import 'library_screen.dart' show openBook;
import 'shelf_actions.dart';

/// Shows a quick-action context menu for [book] at [globalPosition] (on
/// desktop right-click or mobile long-press).
Future<void> showBookContextMenu(
  BuildContext context,
  WidgetRef ref,
  Book book,
  Offset globalPosition,
) async {
  final session = ref.read(sessionProvider);
  if (session == null) return;
  final overlay =
      Overlay.of(context).context.findRenderObject() as RenderBox?;
  if (overlay == null) return;

  final isPlanned = await session.db
      .select(session.db.planned)
      .get()
      .then((rows) => rows.any((r) => r.itemId == book.id));
  if (!context.mounted) return;

  final playingHere =
      session.player.book?.item.id == book.id && session.player.playing;
  final choice = await showMenu<String>(
    context: context,
    color: context.colors.raised,
    position: RelativeRect.fromRect(
      Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 1, 1),
      Offset.zero & overlay.size,
    ),
    items: [
      PopupMenuItem(
        value: 'play',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            playingHere ? Symbols.pause_rounded : Symbols.play_arrow_rounded,
          ),
          title: Text(
            playingHere
                ? 'Pause'
                : book.progress > 0 && !book.finished
                ? 'Resume'
                : 'Play',
          ),
        ),
      ),
      const PopupMenuItem(
        value: 'open',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(Symbols.menu_book_rounded),
          title: Text('Open book page'),
        ),
      ),
      const PopupMenuItem(
        value: 'queue',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(Symbols.queue_music_rounded),
          title: Text('Add to Play Next queue'),
        ),
      ),
      PopupMenuItem(
        value: 'planned',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            isPlanned ? Symbols.bookmark_remove_rounded : Symbols.bookmark_add_rounded,
          ),
          title: Text(
            isPlanned ? 'Remove from Planned' : 'Add to Planned to Listen',
          ),
        ),
      ),
      const PopupMenuItem(
        value: 'shelf',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(Symbols.library_add_rounded),
          title: Text('Add to shelf or collection…'),
        ),
      ),
      PopupMenuItem(
        value: 'download',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            book.downloaded ? Symbols.delete_rounded : Symbols.download_rounded,
          ),
          title: Text(book.downloaded ? 'Remove download' : 'Download'),
        ),
      ),
      PopupMenuItem(
        value: 'finished',
        child: ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            book.finished
                ? Symbols.replay_rounded
                : Symbols.check_circle_rounded,
          ),
          title: Text(book.finished ? 'Mark unfinished' : 'Mark finished'),
        ),
      ),
    ],
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case 'play':
      unawaited(
        playingHere ? session.player.pause() : session.player.open(book.id),
      );
    case 'open':
      openBook(context, book.id);
    case 'queue':
      await session.player.addToQueue(book.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text('Added "${book.title}" to Play Next.')),
          );
      }
    case 'planned':
      final item = await (session.db.select(
        session.db.item,
      )..where((i) => i.id.equals(book.id))).getSingleOrNull();
      if (item == null) return;
      await session.progress.editPlanned(
        (store, now) => isPlanned
            ? store.remove(item.libraryId, book.id, now)
            : store.add(item.libraryId, book.id, now),
      );
      unawaited(session.progress.push());
    case 'shelf':
      final item = await (session.db.select(
        session.db.item,
      )..where((i) => i.id.equals(book.id))).getSingleOrNull();
      if (item == null || !context.mounted) return;
      await showAddToShelfSheet(
        context,
        ref,
        itemId: book.id,
        libraryId: item.libraryId,
        title: book.title,
      );
    case 'download':
      if (book.downloaded) {
        await session.downloads.remove(book.id);
      } else {
        await session.downloads.add(book.id);
      }
    case 'finished':
      await session.player.setFinished(book.id, finished: !book.finished);
  }
}
