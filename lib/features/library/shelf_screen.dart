import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import 'library_queries.dart';
import 'library_screen.dart';

/// Displays all books belonging to a server collection or user playlist.
class ShelfScreen extends ConsumerWidget {
  const ShelfScreen({required this.shelf, super.key});

  final ShelfRow shelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(shelfBooksProvider(shelf.id));
    final books = loaded.value ?? const <Book>[];
    final compact = MediaQuery.sizeOf(context).width < 600;
    final side = EdgeInsets.symmetric(horizontal: compact ? Space.s5 : 28);
    final label = shelf.kind == 'collection' ? 'Collection' : 'Playlist';
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(shelf.name, overflow: TextOverflow.ellipsis),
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
                itemBuilder: (_, i) => BookTile(
                  books[i],
                  key: ValueKey(books[i].id),
                  playable: true,
                ),
              ),
            )
          else if (loaded.hasValue)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState('No books in this list yet.'),
            ),
        ],
      ),
    );
  }
}
