import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/update/update_source.dart';
import '../../core/update/updater.dart';
import '../../design/theme.dart';

/// Which version this is, and updating it.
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
                    'Downloading the update, ${(s.progress * 100).round()}%',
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
            TextButton(
              onPressed: s.busy ? null : updater.check,
              child: const Text('Check for updates'),
            ),
            IconButton(
              tooltip: ref.watch(githubUpdateTokenProvider).value == null
                  ? 'Update settings'
                  : 'Update token',
              onPressed: () => _editToken(context, ref),
              icon: Icon(
                Symbols.key_rounded,
                size: 18,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _editToken(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('GitHub token (optional)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Only needed while your GitHub repository is private. Create a '
              'fine-grained Personal Access Token with Contents: Read access '
              'to audiobooks-player. Leave blank to clear it.',
            ),
            const SizedBox(height: Space.s3),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Read-only GitHub token',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    await saveGitHubUpdateToken(ref, saved);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved.trim().isEmpty
                ? 'GitHub token cleared'
                : 'GitHub token saved securely. Checking for updates…',
          ),
        ),
      );
      if (saved.trim().isNotEmpty) {
        await ref.read(updaterProvider.notifier).check();
      }
    }
  }
}
