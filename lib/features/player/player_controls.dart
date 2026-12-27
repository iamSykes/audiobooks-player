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
            : Center(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    player.playing
                        ? Symbols.pause_rounded
                        : Symbols.play_arrow_rounded,
                    key: ValueKey(player.playing),
                    fill: 1,
                    size: size * 0.55,
                    color: front,
                  ),
                ),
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
              alignment: WrapAlignment.center,
              children: [
                for (final s in player.speedPresets)
                  IntrinsicWidth(
                    child: AppChip(
                      label: formatSpeed(s),
                      selected: (player.speed - s).abs() < 0.01,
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
            Padding(
              padding: const EdgeInsets.only(top: Space.s3),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: Space.s2,
                children: [
                  if (player.hasCustomSpeed)
                    TextButton(
                      onPressed: () => unawaited(player.resetBookSpeed()),
                      child: Text(
                        'Use default (${formatSpeed(player.defaultSpeed)})',
                      ),
                    ),
                  TextButton(
                    onPressed: () => unawaited(
                      player.setSpeed(player.speed, saveAsDefault: true),
                    ),
                    child: Text(
                      'Set ${formatSpeed(player.speed)} as default',
                    ),
                  ),
                ],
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
  Future<void> _customMinutes() async {
    final controller = TextEditingController(text: '20');
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom sleep timer'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Minutes (1–360)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(controller.text.trim());
              Navigator.of(context).pop(n?.clamp(1, 360));
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (minutes != null) {
      widget.player.setSleep(
        SleepTimer.after(DateTime.now().add(Duration(minutes: minutes))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    final lastChapter = math.max(0, (player.book?.chapters.length ?? 1) - 1);
    return PopupMenuButton<Object>(
      tooltip: 'Sleep timer',
      color: context.colors.raised,
      onSelected: (choice) => switch (choice) {
        final int minutes => player.setSleep(
          SleepTimer.after(DateTime.now().add(Duration(minutes: minutes))),
        ),
        'custom' => unawaited(_customMinutes()),
        'extend15' => player.extendSleep(const Duration(minutes: 15)),
        'chapter1' => player.setSleep(SleepTimer.chapter(player.chapter)),
        'chapter2' => player.setSleep(
          SleepTimer.chapter(math.min(lastChapter, player.chapter + 1)),
        ),
        'chapter3' => player.setSleep(
          SleepTimer.chapter(math.min(lastChapter, player.chapter + 2)),
        ),
        'chime' => unawaited(player.setSleepChime(!player.sleepChime)),
        _ => player.setSleep(null),
      },
      itemBuilder: (_) => [
        for (final m in const [5, 15, 30, 45, 60])
          PopupMenuItem(value: m, child: Text('$m minutes')),
        const PopupMenuItem(value: 'custom', child: Text('Custom minutes…')),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'chapter1', child: Text('End of chapter')),
        if (player.chapter + 1 <= lastChapter)
          const PopupMenuItem(
            value: 'chapter2',
            child: Text('End of next 2 chapters'),
          ),
        if (player.chapter + 2 <= lastChapter)
          const PopupMenuItem(
            value: 'chapter3',
            child: Text('End of next 3 chapters'),
          ),
        const PopupMenuDivider(),
        CheckedPopupMenuItem(
          value: 'chime',
          checked: player.sleepChime,
          child: const Text('Chime before stopping'),
        ),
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
                  if (context.mounted) {
                    unawaited(_showNoteDialog(context, existingTime: time));
                  }
                },
              ),
              duration: const Duration(seconds: 5),
            ),
          );
      },
    ),
  );

  Future<void> _showNoteDialog(
    BuildContext context, {
    int? existingTime,
  }) async {
    final controller = TextEditingController();
    const tags = ['Quote', 'Character', 'Plot twist', 'Favorite'];
    String? chosenTag;
    final choice = await showDialog<(String, int?)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            existingTime == null
                ? 'Bookmark note or clip'
                : 'Edit bookmark at ${formatClock(existingTime.toDouble())}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: Space.s1,
                runSpacing: Space.s1,
                children: [
                  for (final tag in tags)
                    ChoiceChip(
                      label: Text(tag),
                      selected: chosenTag == tag,
                      onSelected: (on) =>
                          setState(() => chosenTag = on ? tag : null),
                    ),
                ],
              ),
              const SizedBox(height: Space.s3),
              TextField(
                controller: controller,
                maxLines: 3,
                autofocus: true,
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
            if (existingTime == null)
              TextButton(
                onPressed: () {
                  final raw = controller.text.trim();
                  final text = chosenTag == null
                      ? raw
                      : raw.isEmpty
                      ? '[$chosenTag]'
                      : '[$chosenTag] $raw';
                  Navigator.of(context).pop((text, 30));
                },
                child: const Text('Save 30s clip'),
              ),
            FilledButton(
              onPressed: () {
                final raw = controller.text.trim();
                final text = chosenTag == null
                    ? raw
                    : raw.isEmpty
                    ? '[$chosenTag]'
                    : '[$chosenTag] $raw';
                Navigator.of(context).pop((text, null));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (choice == null) return;
    final (note, snippet) = choice;
    if (existingTime != null) {
      await player.updateBookmark(existingTime, note);
    } else {
      await player.addBookmark(note: note, snippetSeconds: snippet);
    }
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
        : 'Another device is at $at — jump there?';
    return Padding(
      padding: const EdgeInsets.only(left: Space.s3),
      child: Row(
        children: [
          Icon(
            Symbols.devices_rounded,
            size: 18,
            color: context.colors.accent,
          ),
          const SizedBox(width: Space.s2),
          Expanded(child: Text(text, style: context.type.callout)),
          TextButton(
            onPressed: player.goToOther,
            child: Text(
              other.finished
                  ? 'Mark finished'
                  : other.fromHere
                  ? 'Go back'
                  : 'Jump there',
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
  double _rate = 1.0;
  int _chapter = 0;
  // 0 = book left, 1 = chapter left, 2 = elapsed in book.
  int _displayMode = 0;
  List<int> _bookmarkTimes = const [];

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
        final pos = _dragging ?? position;
        final at = (pos - chapter.startS).clamp(0.0, length);
        final fraction = (at / length).clamp(0.0, 1.0);
        void step(double seconds) => unawaited(player.skip(seconds));
        final centerLabel = switch (_displayMode) {
          1 => '${formatDurationLeft(length - at, player.speed)} in ch.',
          2 => '${formatDuration(pos)} of ${formatDuration(book.duration)}',
          _ => '${formatDurationLeft(book.duration - pos, player.speed)} in book',
        };
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              slider: true,
              label: 'Chapter ${index + 1}',
              value: '${formatDuration(at)} of ${formatDuration(length)}',
              increasedValue: formatDuration(
                math.min(at + player.skipForwardSeconds, length),
              ),
              decreasedValue: formatDuration(
                math.max(at - player.skipBackSeconds, 0),
              ),
              onIncrease: () => step(player.skipForwardSeconds.toDouble()),
              onDecrease: () => step(-player.skipBackSeconds.toDouble()),
              child: LayoutBuilder(
                builder: (context, box) {
                  final width = box.maxWidth;
                  double from(double x) =>
                      chapter.startS + (x / width).clamp(0.0, 1.0) * length;
                  final thumbSize = _dragging == null ? 12.0 : 18.0;
                  final thumbX = (fraction * width).clamp(
                    thumbSize / 2,
                    math.max(thumbSize / 2, width - thumbSize / 2),
                  );
                  final bubbleWidth = _rate < 1 ? 104.0 : 68.0;
                  final bubbleLeft = (thumbX - bubbleWidth / 2).clamp(
                    0.0,
                    math.max(0.0, width - bubbleWidth),
                  );
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) =>
                        player.seek(from(d.localPosition.dx), undoable: true),
                    onHorizontalDragStart: (d) => setState(() {
                      _chapter = player.chapter;
                      _rate = 1.0;
                      _dragging = from(d.localPosition.dx);
                    }),
                    onHorizontalDragUpdate: (d) => setState(() {
                      final away = d.localPosition.dy;
                      final rate = away > 160
                          ? 0.25
                          : away > 80
                          ? 0.5
                          : 1.0;
                      final prev = _dragging!;
                      final next = (prev + d.delta.dx / width * length * rate)
                          .clamp(chapter.startS, chapter.endS);
                      final crossed = _bookmarkTimes.any(
                        (t) =>
                            (prev < t && next >= t) || (prev > t && next <= t),
                      );
                      if (crossed) unawaited(HapticFeedback.selectionClick());
                      _rate = rate;
                      _dragging = next;
                    }),
                    onHorizontalDragEnd: (_) {
                      final to = _dragging!;
                      setState(() {
                        _dragging = null;
                        _rate = 1.0;
                      });
                      unawaited(player.seek(to, undoable: true));
                    },
                    onHorizontalDragCancel: () => setState(() {
                      _dragging = null;
                      _rate = 1.0;
                    }),
                    child: SizedBox(
                      height: _dragging == null ? 36 : 56,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          if (_dragging != null)
                            Positioned(
                              top: -4,
                              left: bubbleLeft.toDouble(),
                              width: bubbleWidth,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xE6141820),
                                  borderRadius: BorderRadius.circular(
                                    Corner.pill,
                                  ),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Text(
                                  _rate < 1
                                      ? '${formatClock(at)} · ${_rate == 0.25 ? '¼×' : '½×'}'
                                      : formatClock(at),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: _digits,
                                  ),
                                ),
                              ),
                            ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: _dragging == null ? 6 : 9,
                            width: double.infinity,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: const Color(0x40FFFFFF),
                              borderRadius: BorderRadius.circular(Corner.pill),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (player.waiting)
                                  const LinearProgressIndicator(
                                    backgroundColor: Colors.transparent,
                                    color: Color(0x33FFFFFF),
                                  ),
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: fraction,
                                  child: const ColoredBox(color: Colors.white),
                                ),
                                StreamBuilder(
                                  stream: player.sync.store.watchBookmarks(
                                    book.item.id,
                                  ),
                                  builder: (context, snapshot) {
                                    final marks = snapshot.data ?? const [];
                                    _bookmarkTimes = [
                                      for (final bm in marks)
                                        if (bm.timeS >= chapter.startS &&
                                            bm.timeS <= chapter.endS)
                                          bm.timeS,
                                    ];
                                    return Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        for (final bm in marks)
                                          if (bm.timeS >= chapter.startS &&
                                              bm.timeS <= chapter.endS)
                                            Positioned(
                                              left:
                                                  ((((bm.timeS -
                                                                      chapter
                                                                          .startS) /
                                                                  length) *
                                                              width) -
                                                          6)
                                                      .clamp(0.0, width - 12),
                                              top: -6,
                                              bottom: -6,
                                              child: Tooltip(
                                                message:
                                                    '${bm.title} · ${formatClock(bm.timeS.toDouble())}',
                                                child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap: () {
                                                    unawaited(
                                                      HapticFeedback.selectionClick(),
                                                    );
                                                    unawaited(
                                                      player.seek(
                                                        bm.timeS.toDouble(),
                                                        undoable: true,
                                                      ),
                                                    );
                                                  },
                                                  child: Center(
                                                    child: Container(
                                                      width: 7,
                                                      height: 7,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: _bookmarkDotColor(
                                                          bm.title,
                                                        ),
                                                        border: Border.all(
                                                          color: const Color(
                                                            0x99000000,
                                                          ),
                                                          width: 1,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: thumbX - thumbSize / 2,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: thumbSize,
                              height: thumbSize,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withValues(
                                      alpha: _dragging == null ? 0.35 : 0.65,
                                    ),
                                    blurRadius: _dragging == null ? 6 : 12,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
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
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _displayMode = (_displayMode + 1) % 3),
                      child: Tooltip(
                        message: 'Tap to switch time display',
                        child: Text(centerLabel, textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                  Text('-${formatClock(length - at)}'),
                ],
              ),
            ),
            const SizedBox(height: Space.s2),
            ClipRRect(
              borderRadius: BorderRadius.circular(Corner.pill),
              child: LinearProgressIndicator(
                value: book.duration > 0 ? (pos / book.duration).clamp(0.0, 1.0) : 0,
                minHeight: 2.5,
                backgroundColor: const Color(0x26FFFFFF),
                color: const Color(0xB3FFFFFF),
                semanticsLabel: 'Whole book progress',
              ),
            ),
          ],
        );
      },
    );
  }
}

Color _bookmarkDotColor(String title) {
  final t = title.toLowerCase();
  if (t.startsWith('quote')) return const Color(0xFF64D2FF);
  if (t.startsWith('character')) return const Color(0xFFBF5AF2);
  if (t.startsWith('plot twist')) return const Color(0xFFFF6B6B);
  if (t.startsWith('favorite')) return const Color(0xFF30D158);
  return const Color(0xFFFFD166);
}
