import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../playback/audio_engine.dart';
import '../../playback/book_player.dart';
import 'storage_section.dart';
import 'update_section.dart';

/// Calm, Apple-inspired Settings hub. Every detailed control lives inside its
/// own focused sub-page so the main screen stays uncluttered.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final theme = ref.watch(themeProvider);
    final accent = ref.watch(accentProvider);
    final background = ref.watch(backgroundThemeProvider);
    final account = session.account;
    final player = session.player;
    final themeLabel = switch (theme) {
      'light' => 'Light',
      'dark' => 'Dark',
      _ => 'System',
    };
    final appearanceSummary = background == BackgroundTheme.standard
        ? '$themeLabel · ${accent.label}'
        : '$themeLabel · ${background.label} · ${accent.label}';

    void open(String title, Widget Function() body) {
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _SettingsSubpage(title: title, child: body()),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.s5,
            Space.s6,
            Space.s5,
            Space.s10,
          ),
          children: [
            Text('Settings', style: context.type.display),
            const SizedBox(height: Space.s6),

            // Active account & server summary
            _SettingsCard([
              _NavRow(
                icon: Symbols.person_rounded,
                iconBg: context.colors.accentSoft,
                iconColor: context.colors.accent,
                title: account.username,
                subtitle: account.baseUrl.toString(),
                onTap: () => open('Accounts', () => _AccountsBody(session)),
              ),
            ]),

            const SizedBox(height: Space.s5),
            _SectionLabel('Preferences'),
            _SettingsCard([
              ListenableBuilder(
                listenable: player,
                builder: (_, _) => _NavRow(
                  icon: Symbols.headphones_rounded,
                  iconBg: const Color(0x263B82F6),
                  iconColor: const Color(0xFF3B82F6),
                  title: 'Playback',
                  value:
                      '${formatSpeed(player.defaultSpeed)} · '
                      '${player.skipBackSeconds}s/${player.skipForwardSeconds}s',
                  onTap: () => open('Playback', () => _PlaybackBody(session)),
                ),
              ),
              _NavRow(
                icon: Symbols.palette_rounded,
                iconBg: const Color(0x26A855F7),
                iconColor: const Color(0xFFA855F7),
                title: 'Appearance',
                value: appearanceSummary,
                onTap: () => open('Appearance', () => const _AppearanceBody()),
              ),
              _NavRow(
                icon: Symbols.hard_drive_rounded,
                iconBg: const Color(0x26F59E0B),
                iconColor: const Color(0xFFF59E0B),
                title: 'Storage',
                value: 'Downloads',
                onTap: () => open('Storage', () => StorageSection(session)),
              ),
              _NavRow(
                icon: Symbols.flag_rounded,
                iconBg: const Color(0x2610B981),
                iconColor: const Color(0xFF10B981),
                title: 'Goals & Backup',
                onTap: () =>
                    open('Goals & Backup', () => _GoalsAndBackupBody(session)),
              ),
            ]),

            const SizedBox(height: Space.s5),
            _SectionLabel('Server & Sync'),
            _SettingsCard([
              ValueListenableBuilder(
                valueListenable: session.sync.status,
                builder: (_, s, _) => _NavRow(
                  icon: Symbols.sync_rounded,
                  iconBg: const Color(0x2606B6D4),
                  iconColor: const Color(0xFF06B6D4),
                  title: 'Server & Sync',
                  value: s.running
                      ? 'Syncing…'
                      : s.error != null
                      ? 'Issue'
                      : s.lastSuccess == null
                      ? 'Idle'
                      : 'Up to date',
                  onTap: () =>
                      open('Server & Sync', () => _ServerSyncBody(session)),
                ),
              ),
            ]),

            const SizedBox(height: Space.s5),
            _SectionLabel('App update'),
            const _SettingsCard([
              Padding(
                padding: EdgeInsets.all(Space.s4),
                child: UpdateSection(),
              ),
            ]),

            const SizedBox(height: Space.s6),
            _SettingsCard([
              InkWell(
                borderRadius: BorderRadius.circular(Corner.card),
                onTap: () => _signOut(context, ref),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s4,
                    vertical: 14,
                  ),
                  child: Center(
                    child: Text(
                      'Sign out',
                      style: context.type.callout.copyWith(
                        color: context.colors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your saved library and downloads stay on this device for when you sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (yes ?? false) await ref.read(sessionProvider.notifier).signOut();
  }
}

class _SettingsSubpage extends StatelessWidget {
  const _SettingsSubpage({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      title: Text(title),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.s5,
            Space.s4,
            Space.s5,
            Space.s10,
          ),
          children: [child],
        ),
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: Space.s3, bottom: Space.s2),
    child: Text(
      text.toUpperCase(),
      style: context.type.caption.copyWith(
        color: context.colors.textSecondary,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
      ),
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corner.card),
      side: BorderSide(color: context.colors.separator.withValues(alpha: 0.7)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              indent: Space.s4,
              endIndent: Space.s4,
              color: context.colors.separator,
            ),
          children[i],
        ],
      ],
    ),
  );
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.value,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s4,
        vertical: 13,
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: Space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: context.type.callout),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.caption.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: Space.s2),
            Text(
              value!,
              style: context.type.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
          const SizedBox(width: Space.s1),
          Icon(
            Symbols.chevron_right_rounded,
            size: 18,
            color: context.colors.textTertiary,
          ),
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Space.s4,
      vertical: Space.s3,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(
            label,
            style: context.type.callout.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Expanded(child: Text(value, style: context.type.callout)),
      ],
    ),
  );
}

class _AppearanceBody extends ConsumerWidget {
  const _AppearanceBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final accent = ref.watch(accentProvider);
    final background = ref.watch(backgroundThemeProvider);
    final ambientGlow = ref.watch(ambientGlowProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AppearancePreviewCard(
          background: background,
          accent: accent,
          ambientGlow: ambientGlow,
        ),
        const SizedBox(height: Space.s5),
        const _SectionLabel('Theme'),
        _SettingsCard([
          Padding(
            padding: const EdgeInsets.all(Space.s4),
            child: Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              children: [
                for (final (value, label) in const [
                  ('system', 'System'),
                  ('light', 'Light'),
                  ('dark', 'Dark'),
                ])
                  IntrinsicWidth(
                    child: AppChip(
                      label: label,
                      selected: theme == value,
                      onPressed: () =>
                          ref.read(themeProvider.notifier).set(value),
                    ),
                  ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: Space.s5),
        const _SectionLabel('Background'),
        _SettingsCard([
          Padding(
            padding: const EdgeInsets.all(Space.s4),
            child: Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              children: [
                for (final preset in BackgroundTheme.values)
                  _BackgroundChip(
                    preset: preset,
                    swatch: preset.swatch(dark),
                    selected: background == preset,
                    onPressed: () =>
                        ref.read(backgroundThemeProvider.notifier).set(preset),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Space.s4,
              vertical: Space.s1,
            ),
            title: Text(
              'Ambient cover glow',
              style: context.type.callout,
            ),
            subtitle: Text(
              'Adds a soft wash from the active book cover on Home and Library.',
              style: context.type.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            value: ambientGlow,
            onChanged: (on) =>
                ref.read(ambientGlowProvider.notifier).set(on),
          ),
        ]),
        const SizedBox(height: Space.s5),
        const _SectionLabel('Accent color'),
        _SettingsCard([
          Padding(
            padding: const EdgeInsets.all(Space.s4),
            child: Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              children: [
                for (final preset in AccentPreset.values)
                  IntrinsicWidth(
                    child: AppChip(
                      label: preset.label,
                      selected: accent == preset,
                      onPressed: () =>
                          ref.read(accentProvider.notifier).set(preset),
                    ),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Space.s4,
              vertical: Space.s1,
            ),
            title: Text(
              'Dynamic cover accent in player',
              style: context.type.callout,
            ),
            subtitle: Text(
              'Tints Now Playing controls with the current cover hue.',
              style: context.type.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            value: ref.watch(dynamicAccentProvider),
            onChanged: (on) =>
                ref.read(dynamicAccentProvider.notifier).set(on),
          ),
        ]),
      ],
    );
  }
}

class _BackgroundChip extends StatelessWidget {
  const _BackgroundChip({
    required this.preset,
    required this.swatch,
    required this.selected,
    required this.onPressed,
  });

  final BackgroundTheme preset;
  final Color swatch;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.accentSoft : c.fill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.pill),
        side: BorderSide(
          color: selected ? c.accent : c.separator.withValues(alpha: 0.7),
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: swatch,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c.textTertiary.withValues(alpha: 0.45),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                preset.label,
                style: context.type.caption.copyWith(
                  color: selected ? c.onAccentSoft : c.text,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearancePreviewCard extends StatelessWidget {
  const _AppearancePreviewCard({
    required this.background,
    required this.accent,
    required this.ambientGlow,
  });

  final BackgroundTheme background;
  final AccentPreset accent;
  final bool ambientGlow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.card),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.canvas,
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(color: c.separator.withValues(alpha: 0.8)),
        ),
        child: Stack(
          children: [
            if (ambientGlow)
              Positioned(
                top: -28,
                left: -24,
                right: 40,
                height: 120,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topLeft,
                      radius: 1.2,
                      colors: [
                        c.accent.withValues(alpha: 0.28),
                        c.canvas.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: c.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Symbols.headphones_rounded,
                      color: c.accent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: Space.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${background.label} · ${accent.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.callout.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ambientGlow
                              ? 'Ambient cover glow enabled'
                              : 'Clean canvas background',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.caption.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: 0.62,
                            minHeight: 4,
                            backgroundColor: c.fillStrong,
                            valueColor: AlwaysStoppedAnimation(c.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.s3),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Symbols.play_arrow_rounded,
                      fill: 1,
                      color: c.onAccent,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServerSyncBody extends StatelessWidget {
  const _ServerSyncBody(this.session);
  final Session session;

  @override
  Widget build(BuildContext context) {
    final account = session.account;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Server'),
        _SettingsCard([
          _Line('Address', '${account.baseUrl}'),
          _Line('Signed in as', account.username),
          _Line('Server version', account.serverVersion),
          ValueListenableBuilder(
            valueListenable: session.live.connected,
            builder: (_, on, _) =>
                _Line('Live updates', on ? 'Connected' : 'Not connected'),
          ),
        ]),
        const SizedBox(height: Space.s5),
        const _SectionLabel('Library & Progress'),
        _SettingsCard([
          ValueListenableBuilder(
            valueListenable: session.sync.status,
            builder: (context, s, _) => Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.running
                              ? s.message!
                              : s.error ??
                                    (s.lastSuccess == null
                                        ? 'Not synced since opening'
                                        : 'Library up to date'),
                          style: context.type.callout,
                        ),
                      ),
                      TextButton(
                        onPressed: s.running
                            ? null
                            : () {
                                unawaited(session.sync.syncAll(full: true));
                                unawaited(session.progress.retryRefused());
                              },
                        child: const Text('Sync now'),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.s2),
                  _ListeningSync(session),
                ],
              ),
            ),
          ),
        ]),
      ],
    );
  }
}

class _ListeningSync extends StatefulWidget {
  const _ListeningSync(this.session);
  final Session session;

  @override
  State<_ListeningSync> createState() => _ListeningSyncState();
}

class _ListeningSyncState extends State<_ListeningSync> {
  late final _waiting = widget.session.queries.waiting();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _waiting,
    builder: (context, snapshot) {
      final w = snapshot.data;
      final quiet = context.type.caption.copyWith(
        color: context.colors.textSecondary,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            switch (w?.sessions) {
              null || 0 => 'Listening progress is synced.',
              1 => '1 session waiting to sync.',
              final n => '$n sessions waiting to sync.',
            },
            style: quiet,
          ),
          if (w != null && w.refused > 0) ...[
            const SizedBox(height: Space.s1),
            Text(
              '${w.refused} could not be accepted (removed or unshared on the server). Tap Sync now to retry.',
              style: quiet.copyWith(color: context.colors.warning),
            ),
          ],
        ],
      );
    },
  );
}

class _PlaybackBody extends StatelessWidget {
  const _PlaybackBody(this.session);
  final Session session;

  @override
  Widget build(BuildContext context) {
    final player = session.player;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionLabel('Audio & Voice'),
          _SettingsCard([
            _toggle(
              context,
              'Smart Resume',
              'Auto-rewinds 5s after 30s, 10s after 5m, 15s after 30m, or 30s after 2h paused.',
              player.smartRewind,
              (on) => unawaited(player.setSmartRewind(on)),
            ),
            _toggle(
              context,
              'Voice boost',
              'Levels out quiet and loud narration.',
              player.voiceBoost,
              (on) => unawaited(player.setVoiceBoost(on)),
            ),
            _toggle(
              context,
              'Skip silence',
              'Trims long pauses between sentences.',
              player.skipSilence,
              (on) => unawaited(player.setSkipSilence(on)),
            ),
            _toggle(
              context,
              'Mono audio',
              'Combines stereo for single-earbud listening.',
              player.monoAudio,
              (on) => unawaited(player.setMonoAudio(on)),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EQ preset', style: context.type.callout),
                  const SizedBox(height: Space.s2),
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [
                      for (final preset in EqPreset.values)
                        IntrinsicWidth(
                          child: AppChip(
                            label: preset.label,
                            selected: player.eqPreset == preset,
                            onPressed: () =>
                                unawaited(player.setEqPreset(preset)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: Space.s5),
          const _SectionLabel('Speed & Skipping'),
          _SettingsCard([
            Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Default speed',
                          style: context.type.callout,
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            unawaited(_editPresets(context, player)),
                        child: const Text('Edit presets…'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [
                      for (final s in player.speedPresets)
                        IntrinsicWidth(
                          child: AppChip(
                            label: formatSpeed(s),
                            selected: (player.defaultSpeed - s).abs() < 0.01,
                            onPressed: () =>
                                unawaited(player.setDefaultSpeed(s)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Skip back', style: context.type.callout),
                  const SizedBox(height: Space.s2),
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [
                      for (final sec in const [10, 15, 30, 45, 60, 90])
                        IntrinsicWidth(
                          child: AppChip(
                            label: '${sec}s',
                            selected: player.skipBackSeconds == sec,
                            onPressed: () =>
                                unawaited(player.setSkipBackSeconds(sec)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.s4),
                  Text('Skip forward', style: context.type.callout),
                  const SizedBox(height: Space.s2),
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [
                      for (final sec in const [10, 15, 30, 45, 60, 90])
                        IntrinsicWidth(
                          child: AppChip(
                            label: '${sec}s',
                            selected: player.skipForwardSeconds == sec,
                            onPressed: () =>
                                unawaited(player.setSkipForwardSeconds(sec)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: Space.s5),
          const _SectionLabel('Sleep Timer'),
          _SettingsCard([
            _toggle(
              context,
              'Shake to extend',
              'Adds +15m when shaken (Android).',
              player.shakeToExtend,
              (on) => unawaited(player.setShakeToExtend(on)),
            ),
            _toggle(
              context,
              'Chime before stopping',
              'Soft sound right before auto-pausing.',
              player.sleepChime,
              (on) => unawaited(player.setSleepChime(on)),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Auto-sleep on inactivity', style: context.type.callout),
                  const SizedBox(height: Space.s2),
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [
                      for (final mins in const [0, 15, 30, 60, 90])
                        IntrinsicWidth(
                          child: AppChip(
                            label: mins == 0 ? 'Off' : '${mins}m',
                            selected: player.autoSleepMinutes == mins,
                            onPressed: () =>
                                unawaited(player.setAutoSleepMinutes(mins)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: Space.s5),
          const _SectionLabel('Headset & Car'),
          _SettingsCard([
            Padding(
              padding: const EdgeInsets.all(Space.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Next / Previous buttons', style: context.type.callout),
                  const SizedBox(height: Space.s2),
                  Wrap(
                    spacing: Space.s2,
                    runSpacing: Space.s2,
                    children: [
                      for (final mode in MediaButtonMode.values)
                        IntrinsicWidth(
                          child: AppChip(
                            label: mode.label,
                            selected: player.mediaButtonMode == mode,
                            onPressed: () =>
                                unawaited(player.setMediaButtonMode(mode)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Future<void> _editPresets(BuildContext context, BookPlayer player) async {
    final controller = TextEditingController(
      text: player.speedPresets.map((s) => s.toString()).join(', '),
    );
    final saved = await showDialog<List<double>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Speed presets'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Comma-separated speeds (0.5–3.0)',
            hintText: '0.75, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final list = controller.text
                  .split(',')
                  .map((p) => double.tryParse(p.trim()))
                  .whereType<double>()
                  .toList();
              Navigator.of(context).pop(list);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null && saved.isNotEmpty) {
      await player.setSpeedPresets(saved);
    }
  }

  Widget _toggle(
    BuildContext context,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) => SwitchListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: Space.s4,
      vertical: 2,
    ),
    title: Text(title, style: context.type.callout),
    subtitle: Text(
      subtitle,
      style: context.type.caption.copyWith(color: context.colors.textSecondary),
    ),
    value: value,
    onChanged: onChanged,
  );
}

class _GoalsAndBackupBody extends StatefulWidget {
  const _GoalsAndBackupBody(this.session);
  final Session session;

  @override
  State<_GoalsAndBackupBody> createState() => _GoalsAndBackupBodyState();
}

class _GoalsAndBackupBodyState extends State<_GoalsAndBackupBody> {
  final _daily = TextEditingController();
  final _yearly = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final store = widget.session.progress.store;
    final d = await store.setting(Session.dailyGoalMinutesKey) ?? '30';
    final y = await store.setting(Session.yearlyGoalBooksKey) ?? '12';
    if (!mounted) return;
    _daily.text = d;
    _yearly.text = y;
  }

  @override
  void dispose() {
    _daily.dispose();
    _yearly.dispose();
    super.dispose();
  }

  Future<void> _saveGoals() async {
    final store = widget.session.progress.store;
    final daily = (int.tryParse(_daily.text.trim()) ?? 30).clamp(5, 480);
    final yearly = (int.tryParse(_yearly.text.trim()) ?? 12).clamp(1, 500);
    await store.saveSetting(Session.dailyGoalMinutesKey, '$daily');
    await store.saveSetting(Session.yearlyGoalBooksKey, '$yearly');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Goals saved ($daily min/day · $yearly books/yr)')),
    );
  }

  Future<void> _exportNotes() async {
    final json = await widget.session.notesSync.exportJson();
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ratings & notes JSON copied to clipboard')),
    );
  }

  Future<void> _importNotes() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text?.trim() ?? '';
    if (raw.isEmpty) return;
    try {
      final count = await widget.session.notesSync.importJson(raw);
      unawaited(widget.session.notesSync.sync());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $count rating/note entries')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clipboard did not contain valid backup JSON'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SectionLabel('Listening Goals'),
      _SettingsCard([
        Padding(
          padding: const EdgeInsets.all(Space.s4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _daily,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Daily goal (min)',
                  ),
                ),
              ),
              const SizedBox(width: Space.s4),
              Expanded(
                child: TextField(
                  controller: _yearly,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Yearly goal (books)',
                  ),
                ),
              ),
              const SizedBox(width: Space.s2),
              FilledButton(onPressed: _saveGoals, child: const Text('Save')),
            ],
          ),
        ),
      ]),
      const SizedBox(height: Space.s5),
      const _SectionLabel('Ratings & Notes Backup'),
      _SettingsCard([
        ListTile(
          leading: const Icon(Symbols.content_copy_rounded, size: 20),
          title: Text('Copy notes backup', style: context.type.callout),
          onTap: _exportNotes,
        ),
        ListTile(
          leading: const Icon(Symbols.restore_rounded, size: 20),
          title: Text('Restore from clipboard', style: context.type.callout),
          onTap: _importNotes,
        ),
        ListTile(
          leading: const Icon(Symbols.sync_rounded, size: 20),
          title: Text('Sync notes now', style: context.type.callout),
          onTap: () {
            unawaited(widget.session.notesSync.sync());
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Syncing notes across devices…')),
            );
          },
        ),
      ]),
    ],
  );
}

class _AccountsBody extends ConsumerWidget {
  const _AccountsBody(this.session);
  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(savedAccountsProvider);
    final controller = ref.read(sessionProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Saved accounts'),
        _SettingsCard([
          for (final a in accounts)
            ListTile(
              title: Text(a.username, style: context.type.callout),
              subtitle: Text(
                '${a.baseUrl}',
                style: context.type.caption.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
              trailing: a.id == session.account.id
                  ? Text(
                      'Active',
                      style: context.type.caption.copyWith(
                        color: context.colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : TextButton(
                      onPressed: () => unawaited(controller.switchAccount(a)),
                      child: const Text('Switch'),
                    ),
            ),
          ListTile(
            leading: Icon(Symbols.add_rounded, color: context.colors.accent),
            title: Text(
              'Add another server',
              style: context.type.callout.copyWith(
                color: context.colors.accent,
              ),
            ),
            onTap: () => unawaited(controller.addServer()),
          ),
        ]),
      ],
    );
  }
}
