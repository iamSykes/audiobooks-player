import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import 'profile_queries.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Finished 14 December 2026".
String finishedOn(int? at) {
  if (at == null || at <= 0) return 'Finished';
  final d = DateTime.fromMillisecondsSinceEpoch(at);
  return 'Finished ${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// Lets someone rate a book and write something about it.
Future<void> editNote(BuildContext context, NotesStore notes, ShelfBook book) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.raised,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _NoteSheet(notes, book),
    );

class _NoteSheet extends ConsumerStatefulWidget {
  const _NoteSheet(this.notes, this.book);
  final NotesStore notes;
  final ShelfBook book;

  @override
  ConsumerState<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends ConsumerState<_NoteSheet> {
  late final _note = TextEditingController(text: widget.book.note);
  late int? _rating = widget.book.rating;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final session = ref.read(sessionProvider);
    await widget.notes.save(widget.book.id, rating: _rating, note: _note.text);
    if (session != null) unawaited(session.notesSync.sync());
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Space.s6,
        Space.s6,
        Space.s6,
        Space.s6 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.book.title, style: context.type.title2),
          Text(finishedOn(widget.book.finishedAt), style: quiet),
          const SizedBox(height: Space.s4),
          Wrap(
            children: [
              for (var n = 1; n <= 5; n++)
                IconButton(
                  tooltip: n == 1 ? '1 star' : '$n stars',
                  isSelected: n == _rating,
                  // The same star again takes the rating away.
                  onPressed: () =>
                      setState(() => _rating = _rating == n ? null : n),
                  icon: Icon(
                    Symbols.star_rounded,
                    fill: n <= (_rating ?? 0) ? 1 : 0,
                    color: n <= (_rating ?? 0)
                        ? context.colors.accent
                        : context.colors.textTertiary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s3),
          TextField(
            controller: _note,
            minLines: 4,
            maxLines: 8,
            style: context.type.body,
            decoration: InputDecoration(
              filled: true,
              fillColor: context.colors.fill,
              hintText: 'Your note',
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Corner.control),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: Space.s3),
          Row(
            children: [
              Expanded(child: Text('Saved on this device only', style: quiet)),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: Space.s2),
              FilledButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ],
      ),
    );
  }
}
