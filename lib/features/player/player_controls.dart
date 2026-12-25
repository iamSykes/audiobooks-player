import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/theme.dart';
import '../../design/widgets.dart';
import '../../playback/audio_engine.dart';
import '../../playback/book_player.dart';
import 'mini_player.dart' show playerProvider;

const _digits = [FontFeature.tabularFigures()];

class PlayButton extends StatelessWidget {
  const PlayButton(
    this.player, {
    required this.size,
    this.onDark = false,
    super.key,
  });
  final BookPlayer player;
  final double size;

  /// White, for the colored backdrop.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final back = onDark ? Colors.white : context.colors.accent;
    final front = onDark ? const Color(0xFF16181C) : context.colors.onAccent;
    return Pressable(
      label: player.playing ? 'Pause' : 'Play',
      radius: Corner.pill,
      color: back,
      onPressed: player.toggle,
      child: SizedBox.square(
        dimension: size,
        child: player.waiting
            ? Padding(
                padding: EdgeInsets.all(size * 0.3),
                child: CircularProgressIndicator(strokeWidth: 3, color: front),
              )
            : Icon(
                player.playing
                    ? Symbols.pause_rounded
                    : Symbols.play_arrow_rounded,
                fill: 1,
                size: size * 0.55,
                color: front,
              ),
      ),
    );
  }
}

/// Plays or pauses one book in a list, whatever else is loaded.
class BookPlayButton extends ConsumerWidget {
  const BookPlayButton(this.itemId, this.title, {this.size = 44, super.key});
  final String itemId, title;

  /// The visible circle. What can be pressed is never smaller than 44.
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    if (player == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final here = player.book?.item.id == itemId;
        final playing = here && player.playing;
        final front = context.colors.onAccent;
        return Tooltip(
          message: playing ? 'Pause' : 'Play',
          excludeFromSemantics: true,
          child: Pressable(
            label: '${playing ? 'Pause' : 'Play'} $title',
            radius: Corner.pill,
            color: Colors.transparent,
            onPressed: () =>
                unawaited(playing ? player.pause() : player.open(itemId)),
            child: SizedBox.square(
              dimension: math.max(44, size),
              child: Center(
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.colors.accent,
                  ),
                  child: here && player.waiting
                      ? Padding(
                          padding: EdgeInsets.all(size * 0.28),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: front,
                          ),
                        )
                      : Icon(
                          playing
                              ? Symbols.pause_rounded
                              : Symbols.play_arrow_rounded,
                          fill: 1,
                          size: size * 0.6,
                          color: front,
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SkipButton extends StatelessWidget {
  const SkipButton(this.player, this.seconds, {this.size = 26, super.key});
  final BookPlayer player;
  final int seconds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final back = seconds < 0;
    return IconButton(
      tooltip: back ? 'Back ${-seconds} seconds' : 'Forward $seconds seconds',
      iconSize: size,
      onPressed: () => player.skip(seconds.toDouble()),
      icon: Stack(
        alignment: Alignment.center,
        children: [
          Transform.flip(
            flipX: !back,
            child: Icon(Symbols.replay_rounded, size: size * 1.35),
          ),
          Padding(
            padding: EdgeInsets.only(top: size * 0.14),
            child: ExcludeSemantics(
              child: Text(
                '${seconds.abs()}',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SpeedButton extends StatelessWidget {
  const SpeedButton(this.player, {super.key});
  final BookPlayer player;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Speed',
    child: TextButton(
      style: TextButton.styleFrom(
        foregroundColor: IconTheme.of(context).color,
        minimumSize: const Size(56, 40),
      ),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => _SpeedDialog(player),
      ),
      child: Text(formatSpeed(player.speed)),
    ),
  );
}

class _SpeedDialog extends StatelessWidget {
  const _SpeedDialog(this.player);
  final BookPlayer player;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) => AlertDialog(
      title: const Text('Speed'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Slower',
                  onPressed: () => _set(player.speed - 0.05),
                  icon: const Icon(Symbols.remove_rounded),
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    formatSpeed(player.speed),
                    textAlign: TextAlign.center,
                    style: context.type.title1.copyWith(fontFeatures: _digits),
                  ),
                ),
                IconButton(
                  tooltip: 'Faster',
                  onPressed: () => _set(player.speed + 0.05),
                  icon: const Icon(Symbols.add_rounded),
                ),
              ],
            ),
            Slider(
              value: player.speed,
              min: BookPlayer.minSpeed,
              max: BookPlayer.maxSpeed,
              divisions: 50,
              label: formatSpeed(player.speed),
              onChanged: _set,
            ),
            Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              children: [
                for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0])
                  IntrinsicWidth(
                    child: AppChip(
                      label: formatSpeed(s),
                      selected: player.speed == s,
                      onPressed: () => _set(s),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.s4),
            Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              alignment: WrapAlignment.center,
              children: [
                IntrinsicWidth(
                  child: AppChip(
                    label: 'Voice boost',
                    selected: player.voiceBoost,
                    onPressed: () =>
                        unawaited(player.setVoiceBoost(!player.voiceBoost)),
                  ),
                ),
                IntrinsicWidth(
                  child: AppChip(
                    label: 'Skip silence',
                    selected: player.skipSilence,
                    onPressed: () =>
                        unawaited(player.setSkipSilence(!player.skipSilence)),
                  ),
                ),
                IntrinsicWidth(
                  child: AppChip(
                    label: 'Mono audio',
                    selected: player.monoAudio,
                    onPressed: () =>
                        unawaited(player.setMonoAudio(!player.monoAudio)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s3),
            Text(
              'EQ preset',
              style: context.type.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: Space.s2),
            Wrap(
              spacing: Space.s2,
              runSpacing: Space.s2,
              alignment: WrapAlignment.center,
              children: [
                for (final preset in EqPreset.values)
                  IntrinsicWidth(
                    child: AppChip(
                      label: preset.label,
                      selected: player.eqPreset == preset,
                      onPressed: () => unawaited(player.setEqPreset(preset)),
                    ),
                  ),
              ],
            ),
            if (player.hasCustomSpeed)
              Padding(
                padding: const EdgeInsets.only(top: Space.s3),
                child: TextButton(
                  onPressed: () => unawaited(player.resetBookSpeed()),
                  child: const Text('Use default speed for this book'),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  void _set(double speed) {
    final before = player.speed;
    unawaited(player.setSpeed(speed));
    if (player.speed != before) unawaited(HapticFeedback.selectionClick());
  }
}

class SleepButton extends StatefulWidget {
  const SleepButton(this.player, {super.key});
  final BookPlayer player;

  @override
  State<SleepButton> createState() => _SleepButtonState();
}

class _SleepButtonState extends State<SleepButton> {
  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    return PopupMenuButton<Object>(
      tooltip: 'Sleep timer',
      color: context.colors.raised,
      onSelected: (choice) => switch (choice) {
        final int minutes => player.setSleep(
          SleepTimer.after(DateTime.now().add(Duration(minutes: minutes))),
        ),
        'extend15' => player.extendSleep(const Duration(minutes: 15)),
        'chapter' => player.setSleep(SleepTimer.chapter(player.chapter)),
        _ => player.setSleep(null),
      },
      itemBuilder: (_) => [
        for (final m in const [5, 15, 30, 45, 60])
          PopupMenuItem(value: m, child: Text('$m minutes')),
        const PopupMenuItem(value: 'chapter', child: Text('End of chapter')),
        if (player.sleep != null) ...[
          const PopupMenuDivider(),
          const PopupMenuItem(
            value: 'extend15',
            child: Text('Extend +15 minutes'),
          ),
          const PopupMenuItem(value: 'off', child: Text('Turn off')),
        ],
      ],
      child: Padding(
        padding: const EdgeInsets.all(Space.s2),
        child: player.sleep == null
            ? const Icon(Symbols.bedtime_rounded, semanticLabel: 'Sleep timer')
            : ValueListenableBuilder(
                valueListenable: player.position,
                builder: (context, _, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Symbols.bedtime_rounded, fill: 1),
                    const SizedBox(width: Space.s1),
                    Text(
                      formatClock(
                        (player.sleepLeft ?? Duration.zero).inSeconds
                            .toDouble(),
                      ),
                      style: context.type.caption.copyWith(
                        fontFeatures: _digits,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class BookmarkButton extends StatelessWidget {
  const BookmarkButton(this.player, {super.key});
  final BookPlayer player;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPress: () => unawaited(_showNoteDialog(context)),
    child: IconButton(
      tooltip: 'Add bookmark (hold for note/clip)',
      icon: const Icon(Symbols.bookmark_add_rounded),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final time = await player.addBookmark();
        if (time == null) return;
        unawaited(HapticFeedback.mediumImpact());
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Bookmark saved at ${formatClock(time.toDouble())}',
              ),
              action: SnackBarAction(
                label: 'Add note',
                onPressed: () {
                  if (context.mounted) unawaited(_showNoteDialog(context));
                },
              ),
              duration: const Duration(seconds: 5),
            ),
          );
      },
    ),
  );

  Future<void> _showNoteDialog(BuildContext context) async {
    final controller = TextEditingController();
    final choice = await showDialog<(String, int?)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bookmark note or clip'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Quote or note (optional)',
                hintText: 'Save a thought for this timestamp…',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop((controller.text, 30)),
            child: const Text('Save 30s clip'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop((controller.text, null)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (choice == null) return;
    final (note, snippet) = choice;
    await player.addBookmark(note: note, snippetSeconds: snippet);
  }
}

/// "Picked up from another device. You were at 1:02:10 here."
class OfferBar extends StatelessWidget {
  const OfferBar(this.player, {super.key});
  final BookPlayer player;

  @override
  Widget build(BuildContext context) {
    final other = player.otherPosition;
    if (other == null) return const SizedBox.shrink();
    final at = formatClock(other.position);
    final text = other.finished
        ? other.fromHere
              ? 'Picked up from another device. This book was finished here.'
              : 'This book was marked finished on another device.'
        : other.fromHere
        ? 'Picked up from another device. You were at $at here.'
        : 'Another device was at $at.';
    return Padding(
      padding: const EdgeInsets.only(left: Space.s4),
      child: Row(
        children: [
          Expanded(child: Text(text, style: context.type.callout)),
          TextButton(
            onPressed: player.goToOther,
            child: Text(
              other.finished
                  ? 'Mark finished'
                  : other.fromHere
                  ? 'Go back'
                  : 'Go there',
            ),
          ),
          IconButton(
            tooltip: 'Dismiss',
            onPressed: player.dismissOther,
            icon: const Icon(Symbols.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

/// Moves within the current chapter. Nothing plays until it is let go.
/// Dragging away downwards makes it finer: half, then a quarter of the speed.
class ChapterScrubber extends StatefulWidget {
  const ChapterScrubber(this.player, {super.key});
  final BookPlayer player;

  @override
  State<ChapterScrubber> createState() => _ChapterScrubberState();
}

class _ChapterScrubberState extends State<ChapterScrubber> {
  double? _dragging;
  int _chapter = 0;

  @override
  Widget build(BuildContext context) {
    final player = widget.player, book = player.book!;
    return ValueListenableBuilder(
      valueListenable: player.position,
      builder: (context, position, _) {
        // A drag stays in the chapter it began in.
        final index = _dragging == null ? player.chapter : _chapter;
        final chapter = book.chapters[index];
        final length = math.max(0.1, chapter.endS - chapter.startS);
        final at = ((_dragging ?? position) - chapter.startS).clamp(
          0.0,
          length,
        );
        void step(double seconds) => unawaited(player.skip(seconds));
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              slider: true,
              label: 'Chapter ${index + 1}',
              value: '${formatDuration(at)} of ${formatDuration(length)}',
              increasedValue: formatDuration(math.min(at + 15, length)),
              decreasedValue: formatDuration(math.max(at - 15, 0)),
              onIncrease: () => step(15),
              onDecrease: () => step(-15),
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = box.maxWidth;
                  double from(double x) =>
                      chapter.startS + (x / width).clamp(0.0, 1.0) * length;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) =>
                        player.seek(from(d.localPosition.dx), undoable: true),
                    onHorizontalDragStart: (d) => setState(() {
                      _chapter = player.chapter;
                      _dragging = from(d.localPosition.dx);
                    }),
                    onHorizontalDragUpdate: (d) => setState(() {
                      final away = d.localPosition.dy;
                      final rate = away > 160
                          ? 0.25
                          : away > 80
                          ? 0.5
                          : 1.0;
                      _dragging =
                          (_dragging! + d.delta.dx / width * length * rate)
                              .clamp(chapter.startS, chapter.endS);
                    }),
                    onHorizontalDragEnd: (_) {
                      final to = _dragging!;
                      setState(() => _dragging = null);
                      unawaited(player.seek(to, undoable: true));
                    },
                    onHorizontalDragCancel: () =>
                        setState(() => _dragging = null),
                    child: SizedBox(
                      height: 36,
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: _dragging == null ? 6 : 10,
                          width: double.infinity,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: const Color(0x40FFFFFF),
                            borderRadius: BorderRadius.circular(Corner.pill),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: at / length,
                                child: const ColoredBox(color: Colors.white),
                              ),
                              StreamBuilder(
                                stream: player.sync.store.watchBookmarks(
                                  book.item.id,
                                ),
                                builder: (context, snapshot) {
                                  final marks = snapshot.data ?? const [];
                                  return Stack(
                                    children: [
                                      for (final bm in marks)
                                        if (bm.timeS >= chapter.startS &&
                                            bm.timeS <= chapter.endS)
                                          Positioned(
                                            left:
                                                (((bm.timeS - chapter.startS) /
                                                            length) *
                                                        width)
                                                    .clamp(0.0, width - 3),
                                            top: 0,
                                            bottom: 0,
                                            child: Container(
                                              width: 3,
                                              color: const Color(0xFFFFD166),
                                            ),
                                          ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            DefaultTextStyle.merge(
              style: context.type.caption.copyWith(
                color: const Color(0xCCFFFFFF),
                fontFeatures: _digits,
              ),
              child: Row(
                children: [
                  Text(formatClock(at)),
                  Expanded(
                    child: Text(
                      '${formatDuration((book.duration - (_dragging ?? position)) / player.speed)}'
                      ' left in book'
                      '${player.speed == 1 ? '' : ' at ${formatSpeed(player.speed)}'}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Text('-${formatClock(length - at)}'),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
