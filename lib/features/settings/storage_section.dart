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

final _autoDownloadProvider = StreamProvider.autoDispose<bool>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.autoDownloadNextKey)
          .map((v) => v == '1') ??
      const Stream.empty(),
);

final _wifiOnlyProvider = StreamProvider.autoDispose<bool>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.wifiOnlyDownloadsKey)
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
        _switchRow(
          context,
          title: 'Delete finished downloads',
          subtitle:
              'After the server knows you finished them. Books marked '
              '"Keep after finishing" stay.',
          value: ref.watch(_deleteFinishedProvider).value ?? false,
          onChanged: (on) => widget.session.progress.store.saveSetting(
            Session.deleteFinishedKey,
            on ? '1' : '0',
          ),
        ),
        const SizedBox(height: Space.s2),
        _switchRow(
          context,
          title: 'Auto-download next planned book',
          subtitle:
              'Queues the first undownloaded title on your Planned to Listen '
              'shelf whenever progress syncs.',
          value: ref.watch(_autoDownloadProvider).value ?? false,
          onChanged: (on) => widget.session.progress.store.saveSetting(
            Session.autoDownloadNextKey,
            on ? '1' : '0',
          ),
        ),
        const SizedBox(height: Space.s2),
        _switchRow(
          context,
          title: 'Wi-Fi only auto-downloads',
          subtitle:
              'Pauses automatic queueing when offline or on metered links.',
          value: ref.watch(_wifiOnlyProvider).value ?? false,
          onChanged: (on) => widget.session.progress.store.saveSetting(
            Session.wifiOnlyDownloadsKey,
            on ? '1' : '0',
          ),
        ),
      ],
    );
  }

  Widget _switchRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => MergeSemantics(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.type.callout),
              Text(
                subtitle,
                style: context.type.caption.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );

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
