import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import 'library_queries.dart';
import 'library_screen.dart';
import 'shelf_actions.dart';

/// Displays all books belonging to a server collection or user playlist.
class ShelfScreen extends ConsumerWidget {
  const ShelfScreen({required this.shelf, super.key});

  final ShelfRow shelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final loaded = ref.watch(shelfBooksProvider(shelf.id));
    final books = loaded.value ?? const <Book>[];
    final compact = MediaQuery.sizeOf(context).width < 600;
    final side = EdgeInsets.symmetric(horizontal: compact ? Space.s5 : 28);
    final label = shelf.kind == 'collection' ? 'Collection' : 'Shelf';
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(shelf.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Add books',
            onPressed: () =>
                unawaited(showAddBooksToShelfDialog(context, ref, shelf)),
            icon: const Icon(Symbols.add_rounded),
          ),
          IconButton(
            tooltip: 'Delete ${label.toLowerCase()}',
            onPressed: () async {
              final deleted = await confirmDeleteShelf(context, ref, shelf);
              if (deleted && context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Symbols.delete_outline_rounded),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: side.copyWith(top: Space.s4, bottom: Space.s4),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        shelf.kind == 'collection'
                            ? Symbols.collections_bookmark_rounded
                            : Symbols.queue_music_rounded,
                        size: 18,
                        color: context.colors.accent,
                      ),
                      const SizedBox(width: Space.s2),
                      Text(
                        '$label · ${books.length} '
                        '${books.length == 1 ? 'book' : 'books'}',
                        style: context.type.callout.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (shelf.description != null &&
                      shelf.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: Space.s2),
                    Text(shelf.description!, style: context.type.body),
                  ],
                ],
              ),
            ),
          ),
          if (books.isNotEmpty)
            SliverPadding(
              padding: side.copyWith(bottom: Space.s8),
              sliver: BookGrid(
                compact: compact,
                count: books.length,
                itemBuilder: (_, i) {
                  final b = books[i];
                  return Stack(
                    key: ValueKey(b.id),
                    children: [
                      BookTile(b, playable: true),
                      if (session != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Material(
                            color: Colors.black54,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => unawaited(
                                removeBookFromShelf(
                                  context,
                                  session,
                                  shelf,
                                  b.id,
                                  b.title,
                                ),
                              ),
                              child: const Tooltip(
                                message: 'Remove from list',
                                child: Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Symbols.close_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            )
          else if (loaded.hasValue)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                'No books in this ${label.toLowerCase()} yet.',
                action: 'Add books',
                onAction: () =>
                    unawaited(showAddBooksToShelfDialog(context, ref, shelf)),
              ),
            ),
        ],
      ),
    );
  }
}
