import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/theme.dart';
import '../../design/widgets.dart';
import 'mini_player.dart';

/// Opens the dedicated high-contrast in-app Car Mode.
Future<void> openCarMode(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const CarModeScreen()));

/// Distraction-minimal driving interface with oversized controls and screen
/// keep-awake on Android.
class CarModeScreen extends ConsumerStatefulWidget {
  const CarModeScreen({super.key});

  @override
  ConsumerState<CarModeScreen> createState() => _CarModeScreenState();
}

class _CarModeScreenState extends ConsumerState<CarModeScreen> {
  static const _screenChannel = MethodChannel('audiobooks/screen');

  @override
  void initState() {
    super.initState();
    unawaited(_setKeepOn(true));
  }

  @override
  void dispose() {
    unawaited(_setKeepOn(false));
    super.dispose();
  }

  Future<void> _setKeepOn(bool enabled) async {
    try {
      await _screenChannel.invokeMethod<void>('keepOn', {'enabled': enabled});
    } catch (_) {
      // Desktop and tests do not register audiobooks/screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    if (player == null) return const Scaffold(backgroundColor: Colors.black);
    return Theme(
      data: buildTheme(Brightness.dark),
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0B0D),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: player,
            builder: (context, _) {
              final book = player.book;
              if (book == null) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'No book loaded',
                        style: TextStyle(color: Colors.white, fontSize: 22),
                      ),
                      const SizedBox(height: Space.s6),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Symbols.close_rounded),
                        label: const Text('Exit Car Mode'),
                      ),
                    ],
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.all(Space.s6),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Symbols.directions_car_rounded,
                          color: Colors.white70,
                          size: 28,
                        ),
                        const SizedBox(width: Space.s2),
                        const Text(
                          'CAR MODE',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        FilledButton.tonalIcon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Symbols.close_rounded, size: 22),
                          label: const Text('Exit'),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      book.item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: Space.s3),
                    ValueListenableBuilder<double>(
                      valueListenable: player.position,
                      builder: (_, pos, _) {
                        final ch = book.chapters[player.chapter];
                        final left = math.max(0.0, ch.endS - pos);
                        return Column(
                          children: [
                            Text(
                              ch.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 20,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: Space.s2),
                            Text(
                              '${formatDurationLeft(left, player.speed)} in chapter'
                              ' · ${formatDurationLeft(book.duration - pos, player.speed)} in book',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 16,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _CarSkipButton(
                          seconds: -player.skipBackSeconds,
                          onPressed: () =>
                              player.skip(-player.skipBackSeconds.toDouble()),
                        ),
                        Pressable(
                          label: player.playing ? 'Pause' : 'Play',
                          radius: Corner.pill,
                          color: Colors.white,
                          onPressed: player.toggle,
                          child: SizedBox.square(
                            dimension: 118,
                            child: Icon(
                              player.playing
                                  ? Symbols.pause_rounded
                                  : Symbols.play_arrow_rounded,
                              fill: 1,
                              size: 72,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        _CarSkipButton(
                          seconds: player.skipForwardSeconds,
                          onPressed: () =>
                              player.skip(player.skipForwardSeconds.toDouble()),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _CarActionButton(
                          icon: Symbols.skip_previous_rounded,
                          label: 'Prev ch.',
                          onPressed: player.previousChapter,
                        ),
                        _CarActionButton(
                          icon: Symbols.bookmark_add_rounded,
                          label: 'Bookmark',
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final t = await player.addBookmark();
                            if (t == null) return;
                            unawaited(HapticFeedback.heavyImpact());
                            messenger
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Saved bookmark at ${formatClock(t.toDouble())}',
                                  ),
                                ),
                              );
                          },
                        ),
                        _CarActionButton(
                          icon: Symbols.speed_rounded,
                          label: formatSpeed(player.speed),
                          onPressed: () {
                            final presets = player.speedPresets;
                            final next = presets.firstWhere(
                              (s) => s > player.speed + 0.01,
                              orElse: () => presets.first,
                            );
                            unawaited(player.setSpeed(next));
                          },
                        ),
                        _CarActionButton(
                          icon: Symbols.skip_next_rounded,
                          label: 'Next ch.',
                          onPressed: player.nextChapter,
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.s4),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CarSkipButton extends StatelessWidget {
  const _CarSkipButton({required this.seconds, required this.onPressed});
  final int seconds;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final back = seconds < 0;
    return Pressable(
      label: back ? 'Back ${-seconds} seconds' : 'Forward $seconds seconds',
      radius: Corner.pill,
      color: const Color(0xFF1F2329),
      onPressed: onPressed,
      child: SizedBox.square(
        dimension: 88,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.flip(
              flipX: !back,
              child: const Icon(
                Symbols.replay_rounded,
                color: Colors.white,
                size: 38,
              ),
            ),
            Text(
              '${seconds.abs()}s',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarActionButton extends StatelessWidget {
  const _CarActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    radius: Corner.card,
    color: const Color(0xFF181B20),
    onPressed: onPressed,
    child: SizedBox(
      width: 78,
      height: 76,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 30, fill: 1),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
