import 'dart:async';

import 'package:drift/drift.dart'
    show BooleanExpressionOperators, ComparableExpr, OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../design/theme.dart';
import '../../sync/library_store.dart';
import 'library_queries.dart';

/// Hides [itemId] from Continue Listening (Home & Profile Current shelf) and
/// offers an Undo snackbar. Syncs `hideFromContinueListening` to the server.
Future<void> removeFromContinueListening(
  BuildContext context,
  Session session,
  String itemId,
  String title,
) async {
  final messenger = ScaffoldMessenger.of(context);
  await session.progress.hideFromContinue(itemId, hidden: true);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text('"$title" removed from Continue Listening.'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => unawaited(
            session.progress.hideFromContinue(itemId, hidden: false),
          ),
        ),
      ),
    );
}

String _friendlyShelfError(Object error, {required String kind}) {
  if (error is ApiException) {
    if (error.error == ApiError.forbidden) {
      return kind == 'collection'
          ? 'Only admins can edit collections on this server.'
          : 'This account cannot edit shelves on this server.';
    }
    if (error.error == ApiError.unreachable) {
      return 'Connect to your server to make changes.';
    }
  }
  return 'Could not save changes to the server.';
}

/// Dialog to create a new Shelf (Playlist) or Collection on the server.
/// Returns the created [ShelfRow], or null if canceled or failed.
Future<ShelfRow?> showCreateShelfDialog(
  BuildContext context,
  WidgetRef ref, {
  String? libraryId,
  List<String> initialItemIds = const [],
}) async {
  final session = ref.read(sessionProvider);
  if (session == null) return null;
  final libs = await session.db.select(session.db.library).get();
  if (libs.isEmpty) return null;
  final chosenLib = libraryId ?? ref.read(currentLibraryProvider)?.id ?? libs.first.id;
  if (!context.mounted) return null;

  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  var kind = 'playlist';
  var selectedLib = chosenLib;
  var saving = false;
  String? error;

  final created = await showDialog<ShelfRow>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        Future<void> submit() async {
          final name = nameCtrl.text.trim();
          if (name.isEmpty) {
            setState(() => error = 'Enter a name.');
            return;
          }
          setState(() {
            saving = true;
            error = null;
          });
          final desc = descCtrl.text.trim();
          try {
            final id = kind == 'collection'
                ? await session.client.createCollection(
                    selectedLib,
                    name,
                    initialItemIds,
                    description: desc.isEmpty ? null : desc,
                  )
                : await session.client.createPlaylist(
                    selectedLib,
                    name,
                    initialItemIds,
                    description: desc.isEmpty ? null : desc,
                  );
            final now = session.client.clock.now();
            await LibraryStore(session.db).upsertShelf(
              id: id,
              kind: kind,
              libraryId: selectedLib,
              name: name,
              description: desc.isEmpty ? null : desc,
              itemIds: initialItemIds,
              updatedAt: now,
            );
            final row = ShelfRow(
              id: id,
              kind: kind,
              libraryId: selectedLib,
              name: name,
              description: desc.isEmpty ? null : desc,
              updatedAt: now,
            );
            if (ctx.mounted) Navigator.of(ctx).pop(row);
          } catch (e) {
            if (ctx.mounted) {
              setState(() {
                saving = false;
                error = _friendlyShelfError(e, kind: kind);
              });
            }
          }
        }

        return AlertDialog(
          title: const Text('New shelf or collection'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'playlist',
                      label: Text('Shelf'),
                      icon: Icon(Symbols.queue_music_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 'collection',
                      label: Text('Collection'),
                      icon: Icon(Symbols.collections_bookmark_rounded, size: 18),
                    ),
                  ],
                  selected: {kind},
                  onSelectionChanged: saving
                      ? null
                      : (s) => setState(() => kind = s.first),
                ),
                const SizedBox(height: Space.s2),
                Text(
                  kind == 'collection'
                      ? 'Collections are shared on the server (admin only).'
                      : 'Shelves (playlists) belong to your account.',
                  style: ctx.type.caption.copyWith(
                    color: ctx.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: Space.s4),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  enabled: !saving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'e.g. Weekend Sci-Fi',
                  ),
                ),
                const SizedBox(height: Space.s3),
                TextField(
                  controller: descCtrl,
                  enabled: !saving,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                ),
                if (libs.length > 1) ...[
                  const SizedBox(height: Space.s3),
                  DropdownButtonFormField<String>(
                    initialValue: selectedLib,
                    decoration: const InputDecoration(labelText: 'Library'),
                    items: [
                      for (final l in libs)
                        DropdownMenuItem(value: l.id, child: Text(l.name)),
                    ],
                    onChanged: saving
                        ? null
                        : (v) {
                            if (v != null) setState(() => selectedLib = v);
                          },
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: Space.s3),
                  Text(
                    error!,
                    style: ctx.type.caption.copyWith(color: ctx.colors.danger),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving ? null : () => unawaited(submit()),
              child: Text(saving ? 'Creating…' : 'Create'),
            ),
          ],
        );
      },
    ),
  );
  nameCtrl.dispose();
  descCtrl.dispose();
  if (created != null && context.mounted) {
    final label = created.kind == 'collection' ? 'collection' : 'shelf';
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Created $label "${created.name}".')),
      );
  }
  return created;
}

/// Confirms and deletes a shelf (playlist) or collection on the server and DB.
Future<bool> confirmDeleteShelf(
  BuildContext context,
  WidgetRef ref,
  ShelfRow shelf,
) async {
  final session = ref.read(sessionProvider);
  if (session == null) return false;
  final label = shelf.kind == 'collection' ? 'collection' : 'shelf';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete $label?'),
      content: Text(
        'Delete "${shelf.name}"? The audiobooks stay in your library.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: ctx.colors.danger,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (shelf.kind == 'collection') {
      await session.client.deleteCollection(shelf.id);
    } else {
      await session.client.deletePlaylist(shelf.id);
    }
    await LibraryStore(session.db).deleteShelfLocal(shelf.id);
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text('Deleted "${shelf.name}".')));
    return true;
  } catch (e) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(_friendlyShelfError(e, kind: shelf.kind))),
      );
    return false;
  }
}

/// Removes a single book from a shelf (playlist) or collection.
Future<bool> removeBookFromShelf(
  BuildContext context,
  Session session,
  ShelfRow shelf,
  String itemId,
  String bookTitle,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    if (shelf.kind == 'collection') {
      await session.client.removeFromCollection(shelf.id, [itemId]);
    } else {
      await session.client.removeFromPlaylist(shelf.id, [itemId]);
    }
    await LibraryStore(session.db).removeShelfItemLocal(shelf.id, itemId);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Removed "$bookTitle" from "${shelf.name}".')),
      );
    return true;
  } catch (e) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(_friendlyShelfError(e, kind: shelf.kind))),
      );
    return false;
  }
}

/// Modal sheet letting the user toggle a book across shelves & collections, or
/// create a new one right from the sheet.
Future<void> showAddToShelfSheet(
  BuildContext context,
  WidgetRef ref, {
  required String itemId,
  required String libraryId,
  required String title,
}) async {
  final session = ref.read(sessionProvider);
  if (session == null) return;

  final shelves = await session.queries.shelvesList().first;
  final matching = [
    for (final s in shelves)
      if (s.libraryId == libraryId) s,
  ];
  final memberRows = await (session.db.select(
    session.db.shelfItem,
  )..where((si) => si.itemId.equals(itemId))).get();
  final memberOf = {for (final r in memberRows) r.shelfId};
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.colors.raised,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        Future<void> toggle(ShelfRow shelf) async {
          final has = memberOf.contains(shelf.id);
          try {
            if (shelf.kind == 'collection') {
              if (has) {
                await session.client.removeFromCollection(shelf.id, [itemId]);
              } else {
                await session.client.addToCollection(shelf.id, [itemId]);
              }
            } else {
              if (has) {
                await session.client.removeFromPlaylist(shelf.id, [itemId]);
              } else {
                await session.client.addToPlaylist(shelf.id, [itemId]);
              }
            }
            if (has) {
              await LibraryStore(session.db)
                  .removeShelfItemLocal(shelf.id, itemId);
              setState(() => memberOf.remove(shelf.id));
            } else {
              await LibraryStore(session.db)
                  .addShelfItemsLocal(shelf.id, [itemId]);
              setState(() => memberOf.add(shelf.id));
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(_friendlyShelfError(e, kind: shelf.kind)),
                  ),
                );
            }
          }
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.s5,
                  0,
                  Space.s5,
                  Space.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Add "$title" to…',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ctx.type.headline,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final created = await showCreateShelfDialog(
                          ctx,
                          ref,
                          libraryId: libraryId,
                          initialItemIds: [itemId],
                        );
                        if (created != null && ctx.mounted) {
                          setState(() {
                            matching.add(created);
                            memberOf.add(created.id);
                          });
                        }
                      },
                      icon: const Icon(Symbols.add_rounded, size: 18),
                      label: const Text('New'),
                    ),
                  ],
                ),
              ),
              if (matching.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.s6),
                  child: Text(
                    'No shelves or collections in this library yet. '
                    'Tap New to create one.',
                    textAlign: TextAlign.center,
                    style: ctx.type.callout.copyWith(
                      color: ctx.colors.textSecondary,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: matching.length,
                    itemBuilder: (_, i) {
                      final s = matching[i];
                      final checked = memberOf.contains(s.id);
                      return ListTile(
                        leading: Icon(
                          s.kind == 'collection'
                              ? Symbols.collections_bookmark_rounded
                              : Symbols.queue_music_rounded,
                          color: checked
                              ? ctx.colors.accent
                              : ctx.colors.textSecondary,
                        ),
                        title: Text(s.name),
                        subtitle: Text(
                          s.kind == 'collection' ? 'Collection' : 'Shelf',
                        ),
                        trailing: Icon(
                          checked
                              ? Symbols.check_circle_rounded
                              : Symbols.add_circle_outline_rounded,
                          color: checked
                              ? ctx.colors.accent
                              : ctx.colors.textTertiary,
                        ),
                        onTap: () => unawaited(toggle(s)),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

/// Dialog allowing the user to search and add library books to [shelf].
Future<void> showAddBooksToShelfDialog(
  BuildContext context,
  WidgetRef ref,
  ShelfRow shelf,
) async {
  final session = ref.read(sessionProvider);
  if (session == null) return;
  final existing = await (session.db.select(
    session.db.shelfItem,
  )..where((si) => si.shelfId.equals(shelf.id))).get();
  final have = {for (final r in existing) r.itemId};
  final items =
      await (session.db.select(session.db.item)
            ..where(
              (i) =>
                  i.libraryId.equals(shelf.libraryId) &
                  i.removedAt.isNull() &
                  i.numTracks.isBiggerThanValue(0),
            )
            ..orderBy([(i) => OrderingTerm(expression: i.titleSort)]))
          .get();
  final candidates = [
    for (final i in items)
      if (!have.contains(i.id)) i,
  ];
  if (!context.mounted) return;

  final searchCtrl = TextEditingController();
  final picked = <String>{};
  var saving = false;

  final added = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final q = searchCtrl.text.trim().toLowerCase();
        final shown = [
          for (final i in candidates)
            if (q.isEmpty ||
                i.title.toLowerCase().contains(q) ||
                (i.authorDisplay ?? '').toLowerCase().contains(q))
              i,
        ];
        Future<void> save() async {
          if (picked.isEmpty) return;
          setState(() => saving = true);
          try {
            final ids = picked.toList();
            if (shelf.kind == 'collection') {
              await session.client.addToCollection(shelf.id, ids);
            } else {
              await session.client.addToPlaylist(shelf.id, ids);
            }
            await LibraryStore(session.db).addShelfItemsLocal(shelf.id, ids);
            if (ctx.mounted) Navigator.of(ctx).pop(true);
          } catch (e) {
            if (ctx.mounted) {
              setState(() => saving = false);
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(_friendlyShelfError(e, kind: shelf.kind)),
                  ),
                );
            }
          }
        }

        return AlertDialog(
          title: Text('Add books to ${shelf.name}'),
          content: SizedBox(
            width: 420,
            height: 360,
            child: Column(
              children: [
                TextField(
                  controller: searchCtrl,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Symbols.search_rounded),
                    hintText: 'Search books…',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: Space.s2),
                Expanded(
                  child: shown.isEmpty
                      ? Center(
                          child: Text(
                            candidates.isEmpty
                                ? 'All library books are already here.'
                                : 'No matches.',
                            style: ctx.type.callout.copyWith(
                              color: ctx.colors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: shown.length,
                          itemBuilder: (_, i) {
                            final b = shown[i];
                            final selected = picked.contains(b.id);
                            return CheckboxListTile(
                              dense: true,
                              value: selected,
                              title: Text(
                                b.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: b.authorDisplay == null
                                  ? null
                                  : Text(
                                      b.authorDisplay!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                              onChanged: saving
                                  ? null
                                  : (v) => setState(() {
                                      if (v == true) {
                                        picked.add(b.id);
                                      } else {
                                        picked.remove(b.id);
                                      }
                                    }),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving || picked.isEmpty
                  ? null
                  : () => unawaited(save()),
              child: Text(
                picked.isEmpty ? 'Add' : 'Add (${picked.length})',
              ),
            ),
          ],
        );
      },
    ),
  );
  searchCtrl.dispose();
  if (added == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added ${picked.length} '
            '${picked.length == 1 ? 'book' : 'books'} to "${shelf.name}".',
          ),
        ),
      );
  }
}
