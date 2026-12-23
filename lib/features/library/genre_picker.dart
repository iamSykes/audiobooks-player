import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/theme.dart';
import '../../design/widgets.dart';
import 'library_queries.dart';

/// Lets someone choose a genre. Null if they closed it without choosing;
/// a null [genre] inside the result means all genres.
Future<({String? genre})?> pickGenre(BuildContext context, String? current) =>
    showDialog<({String? genre})>(
      context: context,
      builder: (_) => _GenrePicker(current),
    );

/// Large libraries have thousands of genres, so this is a searchable list.
class _GenrePicker extends ConsumerStatefulWidget {
  const _GenrePicker(this.current);
  final String? current;

  @override
  ConsumerState<_GenrePicker> createState() => _GenrePickerState();
}

class _GenrePickerState extends ConsumerState<_GenrePicker> {
  String _text = '';

  @override
  Widget build(BuildContext context) {
    final genres = ref.watch(genresProvider);
    final wanted = _text.trim().toLowerCase();
    final shown = [
      for (final g in genres.value ?? const <(String, int)>[])
        if (g.$1.toLowerCase().contains(wanted)) g,
    ];
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 560),
        child: Padding(
          padding: const EdgeInsets.all(Space.s4),
          child: Column(
            children: [
              TextField(
                key: const Key('genreSearch'),
                autofocus: true,
                onChanged: (t) => setState(() => _text = t),
                decoration: const InputDecoration(
                  hintText: 'Find a genre',
                  prefixIcon: Icon(Symbols.search_rounded, size: 20),
                ),
              ),
              const SizedBox(height: Space.s2),
              _row(context, null, 'All genres', null),
              Expanded(
                child: genres.isLoading
                    ? const EmptyState('Loading genres…')
                    : shown.isEmpty
                    ? const EmptyState('No genres found.')
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, i) => _row(
                          context,
                          shown[i].$1,
                          shown[i].$1,
                          shown[i].$2,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String? genre, String label, int? count) {
    final selected = genre == widget.current;
    return Pressable(
      selected: selected,
      onPressed: () => Navigator.of(context).pop((genre: genre)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s3,
          vertical: Space.s3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: context.type.body.copyWith(
                  color: selected ? context.colors.accent : null,
                ),
              ),
            ),
            if (count != null)
              Text(
                '$count',
                style: context.type.caption.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
