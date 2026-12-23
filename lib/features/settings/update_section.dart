import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        const SizedBox(height: Space.s1),
        Text('Updates come from GitHub.', style: quiet),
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
          ],
        ),
      ],
    );
  }
}
