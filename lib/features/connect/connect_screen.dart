import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/abs_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/server_probe.dart';
import '../../core/session.dart';
import '../../design/theme.dart';

/// First the address, then the sign-in. Checking the server first means the
/// password is only typed once we know where it is going.
class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({this.initialAddress, super.key});

  /// Filled in when signing in again.
  final String? initialAddress;

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  late final _address = TextEditingController(text: widget.initialAddress);
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _apiKey = TextEditingController();
  ServerInfo? _server;
  bool _useKey = false, _busy = false, _showPassword = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_address, _username, _password, _apiKey]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await work();
    } on ApiException catch (e) {
      error = _server != null && e.error == ApiError.unauthorized
          ? _useKey
                ? "That API key wasn't accepted."
                : 'Wrong username or password.'
          : e.message;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  Future<void> _findServer() async {
    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'Enter your server address.');
      return;
    }
    await _run(_probe);
  }

  Future<void> _probe() async {
    final server = await probeServer(_address.text);
    if (!mounted) return;
    setState(() {
      _server = server;
      _useKey = !server.passwordLogin;
    });
  }

  Future<void> _signIn() => _run(() async {
    final server = _server!;
    final result = _useKey
        ? await signInWithApiKey(server.baseUrl, _apiKey.text)
        : await signInWithPassword(
            server.baseUrl,
            _username.text.trim(),
            _password.text,
          );
    if (!mounted) return;
    final navigator = Navigator.of(context);
    await ref.read(sessionProvider.notifier).signedIn(server, result);
    if (navigator.canPop()) navigator.popUntil((r) => r.isFirst);
  });

  @override
  Widget build(BuildContext context) {
    final server = _server;
    return Scaffold(
      backgroundColor: context.colors.grouped,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.s5),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (Navigator.of(context).canPop())
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Symbols.arrow_back_rounded),
                      ),
                    ),
                  Text(
                    server == null ? 'Connect to your library' : 'Sign in',
                    style: context.type.display,
                  ),
                  const SizedBox(height: Space.s2),
                  Text(
                    server == null
                        ? 'Enter the address you use to open Audiobookshelf.'
                        : '${server.baseUrl}',
                    style: context.type.body.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: Space.s6),
                  if (server == null)
                    ..._addressStep()
                  else
                    ..._signInStep(server),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _addressStep() => [
    TextField(
      key: const Key('address'),
      controller: _address,
      autofocus: true,
      autocorrect: false,
      keyboardType: TextInputType.url,
      decoration: const InputDecoration(
        labelText: 'Server address',
        hintText: 'books.example.com or 192.168.1.20:13378',
      ),
      onSubmitted: (_) => _findServer(),
    ),
    ..._errorNotice(),
    const SizedBox(height: Space.s4),
    _submit('Continue', _findServer),
  ];

  List<Widget> _signInStep(ServerInfo server) => [
    if (!server.isEncrypted)
      Padding(
        padding: const EdgeInsets.only(bottom: Space.s4),
        child: _Notice(
          icon: Symbols.lock_open_rounded,
          color: context.colors.warning,
          text:
              'This connection is not encrypted. Others on the same network '
              'could read your sign-in. Use it only on a network you trust.',
        ),
      ),
    if (!server.isSupported)
      _Notice(
        icon: Symbols.update_rounded,
        color: context.colors.danger,
        text:
            'This server runs version ${server.version}. Update it to '
            '$minimumServerVersion or later to use this app.',
      )
    else ...[
      if (_useKey)
        TextField(
          key: const Key('apiKey'),
          controller: _apiKey,
          autofocus: true,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'API key'),
          onSubmitted: (_) => _signIn(),
        )
      else
        AutofillGroup(
          child: Column(
            children: [
              TextField(
                key: const Key('username'),
                controller: _username,
                autofocus: true,
                autocorrect: false,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: Space.s3),
              TextField(
                key: const Key('password'),
                controller: _password,
                obscureText: !_showPassword,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                    icon: Icon(
                      _showPassword
                          ? Symbols.visibility_off_rounded
                          : Symbols.visibility_rounded,
                    ),
                  ),
                ),
                onSubmitted: (_) => _signIn(),
              ),
            ],
          ),
        ),
      ..._errorNotice(),
      const SizedBox(height: Space.s4),
      _submit('Sign in', _signIn),
      const SizedBox(height: Space.s2),
      if (server.passwordLogin)
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                  _useKey = !_useKey;
                  _error = null;
                }),
          child: Text(
            _useKey ? 'Use username and password' : 'Use an API key instead',
          ),
        ),
    ],
    TextButton(
      onPressed: _busy
          ? null
          : () => setState(() {
              _server = null;
              _error = null;
            }),
      child: const Text('Change server'),
    ),
  ];

  List<Widget> _errorNotice() => [
    if (_error != null)
      Padding(
        padding: const EdgeInsets.only(top: Space.s3),
        child: Semantics(
          liveRegion: true,
          child: _Notice(
            icon: Symbols.error_rounded,
            color: context.colors.danger,
            text: _error!,
          ),
        ),
      ),
  ];

  Widget _submit(String label, VoidCallback action) => FilledButton(
    onPressed: _busy ? null : action,
    child: _busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'Working',
            ),
          )
        : Text(label),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: Space.s2),
      Expanded(
        child: Text(text, style: context.type.callout.copyWith(color: color)),
      ),
    ],
  );
}
