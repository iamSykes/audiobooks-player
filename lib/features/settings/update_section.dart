import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/update/update_source.dart';
import '../../core/update/updater.dart';
import '../../design/theme.dart';

/// Updating the app from this PC instead of downloading it again.
class UpdateSection extends ConsumerWidget {
  const UpdateSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final platform = ref.watch(updatePlatformProvider);
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    final version = appBuild == 0
        ? 'Development copy'
        : 'Version $appVersion (build $appBuild)';
    if (platform == null) {
      return Text(
        '$version. Only installed copies can update themselves.',
        style: quiet,
      );
    }
    final s = ref.watch(updaterProvider);
    final updater = ref.read(updaterProvider.notifier);
    final info = s.info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(version, style: context.type.callout),
        const SizedBox(height: Space.s1),
        Text(
          s.source.isEmpty
              ? platform.isAndroid
                    ? 'On your PC, open Settings in this app and turn on '
                          '"Share with my phone". Then enter the address it '
                          'shows.'
                    : 'Choose the folder that updates are built into.'
              : platform.open(s.source) is DriveSource
              ? 'Updates come from Google Drive'
              : 'Updates come from ${s.source}',
          style: quiet,
        ),
        const SizedBox(height: Space.s2),
        Semantics(
          liveRegion: true,
          child: Text(
            s.error ??
                switch (s.step) {
                  UpdateStep.idle => 'Not checked yet.',
                  UpdateStep.checking => 'Checking…',
                  UpdateStep.upToDate => 'You have the latest version.',
                  UpdateStep.available =>
                    'Version ${info!.version} (build ${info.build}) is ready.',
                  UpdateStep.copying =>
                    'Copying the update, ${(s.progress * 100).round()}%',
                  UpdateStep.installing => 'Installing…',
                },
            style: context.type.callout.copyWith(
              color: s.error == null
                  ? context.colors.text
                  : context.colors.danger,
            ),
          ),
        ),
        const SizedBox(height: Space.s2),
        Wrap(
          spacing: Space.s2,
          children: [
            if (info != null)
              FilledButton(
                onPressed: s.busy ? null : updater.install,
                child: Text(
                  platform.isAndroid ? 'Update' : 'Update and restart',
                ),
              ),
            if (s.source.isNotEmpty)
              TextButton(
                onPressed: s.busy ? null : updater.check,
                child: const Text('Check for updates'),
              ),
            TextButton(
              onPressed: s.busy
                  ? null
                  : () async {
                      final value = await _askSource(
                        context,
                        s.source,
                        android: platform.isAndroid,
                      );
                      if (value != null) await updater.setSource(value);
                    },
              child: Text(
                s.source.isEmpty ? 'Set update source' : 'Change source',
              ),
            ),
          ],
        ),
        if (!platform.isAndroid && s.source.isNotEmpty) const _Share(),
      ],
    );
  }
}

Future<String?> _askSource(
  BuildContext context,
  String current, {
  required bool android,
}) => showDialog<String>(
  context: context,
  builder: (_) => _SourceDialog(current, android: android),
);

class _SourceDialog extends StatefulWidget {
  const _SourceDialog(this.current, {required this.android});
  final String current;
  final bool android;

  @override
  State<_SourceDialog> createState() => _SourceDialogState();
}

class _SourceDialogState extends State<_SourceDialog> {
  late final _text = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Update source'),
    content: TextField(
      key: const Key('updateSource'),
      controller: _text,
      autofocus: true,
      autocorrect: false,
      decoration: InputDecoration(
        labelText: widget.android
            ? 'Google Drive link, or address of your PC'
            : 'Folder',
        hintText: widget.android ? '192.168.1.20:${UpdateShare.port}' : null,
      ),
      onSubmitted: (v) => Navigator.of(context).pop(v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_text.text),
        child: const Text('Save'),
      ),
    ],
  );
}

class _Share extends ConsumerStatefulWidget {
  const _Share();

  @override
  ConsumerState<_Share> createState() => _ShareState();
}

class _ShareState extends ConsumerState<_Share> {
  String? _problem;

  @override
  Widget build(BuildContext context) {
    final share = ref.watch(updateShareProvider);
    return Padding(
      padding: const EdgeInsets.only(top: Space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Share with my phone',
                    style: context.type.callout,
                  ),
                ),
                Switch(
                  value: share.on,
                  onChanged: (_) async {
                    final problem = await ref
                        .read(updateShareProvider.notifier)
                        .toggle();
                    if (mounted) setState(() => _problem = problem);
                  },
                ),
              ],
            ),
          ),
          Text(
            _problem ??
                (!share.on
                    ? 'Lets the Android app on the same network update from '
                          'this PC. Turns off when you close the app.'
                    : share.addresses.isEmpty
                    ? 'This PC is not connected to a network.'
                    : 'On your phone, enter ${share.addresses.join(' or ')}'),
            style: context.type.caption.copyWith(
              color: _problem == null
                  ? context.colors.textSecondary
                  : context.colors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
