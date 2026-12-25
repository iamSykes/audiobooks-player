import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../playback/audio_engine.dart';
import '../../playback/book_player.dart';
import 'storage_section.dart';
import 'update_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const SizedBox.shrink();
    final theme = ref.watch(themeProvider);
    final account = session.account;
    return ListView(
      padding: const EdgeInsets.all(Space.s5),
      children: [
        Text('Settings', style: context.type.display),
        _Group('Server', [
          _Line('Address', '${account.baseUrl}'),
          _Line('Signed in as', account.username),
          _Line('Server version', account.serverVersion),
          ValueListenableBuilder(
            valueListenable: session.live.connected,
            builder: (_, on, _) =>
                _Line('Live updates', on ? 'Connected' : 'Not connected'),
          ),
        ]),
        _Group('Library', [
          ValueListenableBuilder(
            valueListenable: session.sync.status,
            builder: (context, s, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(
                  'Sync',
                  s.running
                      ? s.message!
                      : s.error ??
                            (s.lastSuccess == null
                                ? 'Not synced since opening'
                                : 'Up to date'),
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
          ),
        ]),
        _Group('Listening', [_ListeningSync(session)]),
        const _Group('App update', [UpdateSection()]),
        _Group('Storage', [StorageSection(session)]),
        _Group('Appearance', [
          Wrap(
            spacing: Space.s2,
            children: [
              for (final (value, label) in const [
                ('system', 'Same as system'),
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
          const SizedBox(height: Space.s4),
          Text('Accent color', style: context.type.callout),
          const SizedBox(height: Space.s2),
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            children: [
              for (final preset in AccentPreset.values)
                IntrinsicWidth(
                  child: AppChip(
                    label: preset.label,
                    selected: ref.watch(accentProvider) == preset,
                    onPressed: () =>
                        ref.read(accentProvider.notifier).set(preset),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.s2),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Dynamic cover accent in player',
              style: context.type.callout,
            ),
            subtitle: Text(
              'Tints Now Playing controls with the current book cover hue.',
              style: context.type.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            value: ref.watch(dynamicAccentProvider),
            onChanged: (on) =>
                ref.read(dynamicAccentProvider.notifier).set(on),
          ),
        ]),
        _Group('Playback', [_PlaybackPrefs(session)]),
        _Group('Goals & Notes Backup', [_GoalsAndBackup(session)]),
        _Group('Account', [
          _SavedAccounts(session),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.colors.danger,
              ),
              onPressed: () => _signOut(context, ref),
              child: const Text('Sign out'),
            ),
          ),
        ]),
      ],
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Line('Progress', switch (w?.sessions) {
            null || 0 => 'Up to date',
            1 => '1 session waiting to sync',
            final n => '$n sessions waiting to sync',
          }),
          if (w != null && w.refused > 0)
            _Line(
              'Not accepted',
              '${w.refused} because the book is gone from the server or no '
                  'longer shared with you. They are kept here. "Sync now" '
                  'tries again.',
            ),
        ],
      );
    },
  );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.s8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.type.title2),
          const SizedBox(height: Space.s2),
          ...children,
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
    padding: const EdgeInsets.symmetric(vertical: Space.s2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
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

class _PlaybackPrefs extends StatelessWidget {
  const _PlaybackPrefs(this.session);
  final Session session;

  @override
  Widget build(BuildContext context) {
    final player = session.player;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) => Column(
        children: [
          _toggle(
            context,
            'Smart rewind on resume',
            'Rewinds 5–30 seconds after pausing for 2+ minutes.',
            player.smartRewind,
            (on) => unawaited(player.setSmartRewind(on)),
          ),
          _toggle(
            context,
            'Voice boost & loudness leveling',
            'Evens out quiet and loud narration.',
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
            'Combines stereo into one channel for single-earbud listening.',
            player.monoAudio,
            (on) => unawaited(player.setMonoAudio(on)),
          ),
          _toggle(
            context,
            'Shake phone to extend sleep',
            'Adds +15 min to an active sleep timer when shaken (Android).',
            player.shakeToExtend,
            (on) => unawaited(player.setShakeToExtend(on)),
          ),
          _toggle(
            context,
            'Chime before sleep timer stops',
            'Plays a subtle sound right before auto-pausing.',
            player.sleepChime,
            (on) => unawaited(player.setSleepChime(on)),
          ),
          const SizedBox(height: Space.s2),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Default speed (all books)', style: context.type.callout),
                const SizedBox(height: Space.s2),
                Wrap(
                  spacing: Space.s2,
                  runSpacing: Space.s2,
                  children: [
                    for (final s in player.speedPresets)
                      IntrinsicWidth(
                        child: AppChip(
                          label: formatSpeed(s),
                          selected: (player.defaultSpeed - s).abs() < 0.01,
                          onPressed: () => unawaited(player.setDefaultSpeed(s)),
                        ),
                      ),
                    TextButton(
                      onPressed: () => unawaited(_editPresets(context, player)),
                      child: const Text('Edit presets…'),
                    ),
                  ],
                ),
                const SizedBox(height: Space.s3),
                Text('Skip back interval', style: context.type.callout),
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
                const SizedBox(height: Space.s3),
                Text('Skip forward interval', style: context.type.callout),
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
                const SizedBox(height: Space.s3),
                Text(
                  'Headset & car Next/Prev buttons',
                  style: context.type.callout,
                ),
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
                const SizedBox(height: Space.s3),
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
                const SizedBox(height: Space.s3),
                Text(
                  'Auto-sleep on inactivity',
                  style: context.type.callout,
                ),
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
  ) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s2),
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
    ),
  );
}

class _GoalsAndBackup extends StatefulWidget {
  const _GoalsAndBackup(this.session);
  final Session session;

  @override
  State<_GoalsAndBackup> createState() => _GoalsAndBackupState();
}

class _GoalsAndBackupState extends State<_GoalsAndBackup> {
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
        const SnackBar(content: Text('Clipboard did not contain valid backup JSON')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _daily,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Daily goal (min)'),
            ),
          ),
          const SizedBox(width: Space.s4),
          Expanded(
            child: TextField(
              controller: _yearly,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Yearly goal (books)'),
            ),
          ),
          const SizedBox(width: Space.s2),
          TextButton(onPressed: _saveGoals, child: const Text('Save')),
        ],
      ),
      const SizedBox(height: Space.s3),
      Wrap(
        spacing: Space.s2,
        children: [
          TextButton(
            onPressed: _exportNotes,
            child: const Text('Copy notes backup'),
          ),
          TextButton(
            onPressed: _importNotes,
            child: const Text('Restore from clipboard'),
          ),
          TextButton(
            onPressed: () {
              unawaited(widget.session.notesSync.sync());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Syncing notes across devices…')),
              );
            },
            child: const Text('Sync notes now'),
          ),
        ],
      ),
    ],
  );
}

class _SavedAccounts extends ConsumerWidget {
  const _SavedAccounts(this.session);
  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(savedAccountsProvider);
    final controller = ref.read(sessionProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in accounts)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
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
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => unawaited(controller.addServer()),
            child: const Text('Add another server'),
          ),
        ),
      ],
    );
  }
}
