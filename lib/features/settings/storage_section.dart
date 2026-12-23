import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../downloads/downloads_screen.dart';
import '../library/library_queries.dart';

final _deleteFinishedProvider = StreamProvider.autoDispose<bool>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.deleteFinishedKey)
          .map((v) => v == '1') ??
      const Stream.empty(),
);

/// Space used by downloads and covers, and what to do about it.
class StorageSection extends ConsumerStatefulWidget {
  const StorageSection(this.session, {super.key});
  final Session session;

  @override
  ConsumerState<StorageSection> createState() => _StorageSectionState();
}

class _StorageSectionState extends ConsumerState<StorageSection> {
  int? _covers;
  bool _clearing = false;

  /// Runs again each time the settings come into view.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Visibility.of(context)) unawaited(_measure());
  }

  Future<void> _measure() async {
    final size = await widget.session.covers.size();
    if (mounted) setState(() => _covers = size);
  }

  Future<void> _clear(Set<String> keep) async {
    setState(() => _clearing = true);
    await widget.session.covers.clear(keep: keep);
    if (!mounted) return;
    _clearing = false;
    await _measure();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(downloadsProvider).value ?? const [];
    final space = all
        .where((d) => d.row.status == 'complete')
        .fold(0, (sum, d) => sum + d.row.totalBytes);
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line('Downloads', all.isEmpty ? 'None' : formatBytes(space), quiet),
        _line(
          'Covers',
          _covers == null ? 'Checking…' : formatBytes(_covers!),
          quiet,
        ),
        TextButton(
          onPressed: _clearing || (_covers ?? 0) == 0
              ? null
              : () => _clear({for (final d in all) d.row.itemId}),
          child: const Text('Clear covers'),
        ),
        MergeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delete finished downloads',
                      style: context.type.callout,
                    ),
                    Text(
                      'After the server knows you finished them. Books marked '
                      '"Keep after finishing" stay.',
                      style: context.type.caption.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: ref.watch(_deleteFinishedProvider).value ?? false,
                onChanged: (on) => widget.session.progress.store.saveSetting(
                  Session.deleteFinishedKey,
                  on ? '1' : '0',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _line(String label, String value, TextStyle quiet) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.s2),
    child: Row(
      children: [
        SizedBox(width: 140, child: Text(label, style: quiet)),
        Expanded(child: Text(value, style: context.type.callout)),
      ],
    ),
  );
}
