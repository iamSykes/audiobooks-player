import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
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
        ]),
        const _Group('App update', [UpdateSection()]),
        _Group('Account', [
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
