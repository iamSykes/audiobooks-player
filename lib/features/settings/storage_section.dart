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

final _deleteDaysProvider = StreamProvider.autoDispose<int>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.deleteFinishedDaysKey)
          .map((v) => int.tryParse(v ?? '') ?? 0) ??
      const Stream.empty(),
);

final _maxStorageProvider = StreamProvider.autoDispose<int>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.maxStorageGbKey)
          .map((v) => int.tryParse(v ?? '') ?? 0) ??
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
    final deleteFinished = ref.watch(_deleteFinishedProvider).value ?? false;
    final deleteDays = ref.watch(_deleteDaysProvider).value ?? 0;
    final maxGb = ref.watch(_maxStorageProvider).value ?? 0;
    final coversBytes = _covers ?? 0;
    final totalUsed = space + coversBytes;
    final limitBytes = maxGb > 0 ? maxGb * 1024 * 1024 * 1024 : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (totalUsed > 0 || limitBytes > 0) ...[
          _StorageBar(
            downloadsBytes: space,
            coversBytes: coversBytes,
            limitBytes: limitBytes,
          ),
          const SizedBox(height: Space.s2),
        ],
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
          value: deleteFinished,
          onChanged: (on) => widget.session.progress.store.saveSetting(
            Session.deleteFinishedKey,
            on ? '1' : '0',
          ),
        ),
        if (deleteFinished) ...[
          const SizedBox(height: Space.s2),
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            children: [
              for (final (days, label) in const [
                (0, 'Immediately'),
                (3, 'After 3d'),
                (7, 'After 7d'),
                (30, 'After 30d'),
              ])
                IntrinsicWidth(
                  child: AppChip(
                    label: label,
                    selected: deleteDays == days,
                    onPressed: () => widget.session.progress.store.saveSetting(
                      Session.deleteFinishedDaysKey,
                      '$days',
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: Space.s3),
        Text('Max download cache', style: context.type.callout),
        const SizedBox(height: Space.s2),
        Wrap(
          spacing: Space.s2,
          runSpacing: Space.s2,
          children: [
            for (final gb in const [0, 2, 5, 10, 25])
              IntrinsicWidth(
                child: AppChip(
                  label: gb == 0 ? 'Unlimited' : '$gb GB',
                  selected: maxGb == gb,
                  onPressed: () => widget.session.progress.store.saveSetting(
                    Session.maxStorageGbKey,
                    '$gb',
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.s3),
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

class _StorageBar extends StatelessWidget {
  const _StorageBar({
    required this.downloadsBytes,
    required this.coversBytes,
    required this.limitBytes,
  });

  final int downloadsBytes;
  final int coversBytes;
  final int limitBytes;

  @override
  Widget build(BuildContext context) {
    final used = downloadsBytes + coversBytes;
    final capacity = limitBytes > used ? limitBytes : (used > 0 ? used : 1);
    final dlFrac = (downloadsBytes / capacity).clamp(0.0, 1.0);
    final cvFrac = (coversBytes / capacity).clamp(0.0, 1.0 - dlFrac);
    final emptyFrac = (1.0 - dlFrac - cvFrac).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(Corner.pill),
          child: SizedBox(
            height: 8,
            child: Row(
              children: [
                if (dlFrac > 0)
                  Expanded(
                    flex: (dlFrac * 1000).round().clamp(1, 1000),
                    child: ColoredBox(color: context.colors.accent),
                  ),
                if (cvFrac > 0)
                  Expanded(
                    flex: (cvFrac * 1000).round().clamp(1, 1000),
                    child: ColoredBox(
                      color: context.colors.textSecondary.withValues(alpha: 0.6),
                    ),
                  ),
                if (emptyFrac > 0)
                  Expanded(
                    flex: (emptyFrac * 1000).round().clamp(1, 1000),
                    child: ColoredBox(color: context.colors.fillStrong),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.s1),
        Text(
          limitBytes > 0
              ? '${formatBytes(used)} of ${formatBytes(limitBytes)} used'
              : '${formatBytes(used)} total used',
          style: context.type.caption.copyWith(
            color: context.colors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
