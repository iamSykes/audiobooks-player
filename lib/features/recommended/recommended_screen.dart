import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../library/library_screen.dart';
import 'recommender.dart';

final _recommendationsProvider = StreamProvider<Recommendations>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return const Stream.empty();
  return session.queries.recommendations(session.client.clock.now);
});

/// Books from the library that fit what someone listens to.
class RecommendedScreen extends ConsumerWidget {
  const RecommendedScreen({required this.onBrowse, super.key});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final loaded = ref.watch(_recommendationsProvider);
    final found = loaded.value;
    final compact = MediaQuery.sizeOf(context).width < 600;
    final side = EdgeInsets.symmetric(horizontal: compact ? Space.s5 : 28);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: side.copyWith(top: Space.s5),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Recommended', style: context.type.display),
                      ),
                    ),
                    OfflineLabel(session),
                  ],
                ),
                if (found != null && found.groups.isNotEmpty)
                  Text(
                    'From your library, based on what you listen to, finish '
                    'and rate.',
                    style: context.type.subhead.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final group in found?.groups ?? const <Suggestions>[]) ...[
          SliverPadding(
            padding: side.copyWith(top: Space.s6, bottom: Space.s4),
            sliver: SliverToBoxAdapter(
              child: Semantics(
                header: true,
                child: Text(group.reason, style: context.type.title2),
              ),
            ),
          ),
          SliverPadding(
            padding: side,
            sliver: BookGrid(
              compact: compact,
              count: group.books.length,
              maxRows: 2,
              itemBuilder: (_, i) =>
                  BookTile(group.books[i], key: ValueKey(group.books[i].id)),
            ),
          ),
        ],
        if (loaded.hasError || (found != null && found.groups.isEmpty))
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              loaded.hasError
                  ? 'The recommendations could not be loaded.'
                  : found!.hasHistory
                  ? 'Nothing in your library fits what you listened to yet.'
                  : 'Listen to a book, and suggestions like it appear here.',
              action: 'Browse library',
              onAction: onBrowse,
            ),
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: Space.s8)),
      ],
    );
  }
}
