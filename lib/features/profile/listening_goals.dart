import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../library/library_queries.dart';
import 'profile_queries.dart';

final _dailyGoalProvider = StreamProvider.autoDispose<int>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.dailyGoalMinutesKey)
          .map((v) => int.tryParse(v ?? '') ?? 30) ??
      const Stream.empty(),
);

final _yearlyGoalProvider = StreamProvider.autoDispose<int>(
  (ref) =>
      ref
          .watch(queriesProvider)
          ?.setting(Session.yearlyGoalBooksKey)
          .map((v) => int.tryParse(v ?? '') ?? 12) ??
      const Stream.empty(),
);

/// Daily listening goal ring, yearly book goal, 12-week heatmap, badges, and
/// Year-in-Listening recap.
class ListeningGoalsCard extends ConsumerWidget {
  const ListeningGoalsCard({required this.completedCount, super.key});

  final int completedCount;

  int _currentStreak(Map<String, double> days, DateTime today) {
    var streak = 0;
    var cursor = DateTime(today.year, today.month, today.day);
    while ((days[dayKey(cursor)] ?? 0) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> _showRecap(
    BuildContext context,
    Map<String, double> days,
    int completed,
    int streak,
  ) async {
    final yearPrefix = '${DateTime.now().year}-';
    final yearDays = days.entries.where((e) => e.key.startsWith(yearPrefix));
    final totalSec = yearDays.fold<double>(0, (s, e) => s + e.value);
    final totalHours = totalSec / 3600;
    final activeDays = yearDays.where((e) => e.value > 0).length;
    final bestSec = yearDays.fold<double>(0, (m, e) => math.max(m, e.value));
    final summary =
        'Year in Listening (${DateTime.now().year})\n'
        '• Books finished: $completed\n'
        '• Time listened: ${totalHours.toStringAsFixed(1)} hours\n'
        '• Active days: $activeDays\n'
        '• Current streak: $streak days\n'
        '• Best single day: ${(bestSec / 60).round()} min';
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Year in Listening · ${DateTime.now().year}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Books finished: $completed'),
            Text('Time listened: ${totalHours.toStringAsFixed(1)} hours'),
            Text('Active days: $activeDays'),
            Text('Current streak: $streak days'),
            Text('Longest day: ${(bestSec / 60).round()} min'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              unawaited(Clipboard.setData(ClipboardData(text: summary)));
              Navigator.of(context).pop();
            },
            child: const Text('Copy summary'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(listeningDaysProvider).value ?? const {};
    final dailyGoalMin = (ref.watch(_dailyGoalProvider).value ?? 30).clamp(
      5,
      480,
    );
    final yearlyGoalBooks = (ref.watch(_yearlyGoalProvider).value ?? 12).clamp(
      1,
      500,
    );
    final today = DateTime.now();
    final todaySec = days[dayKey(today)] ?? 0;
    final todayMin = todaySec / 60;
    final totalHours = days.values.fold<double>(0, (s, v) => s + v) / 3600;
    final streak = _currentStreak(days, today);
    final dailyFrac = (todayMin / dailyGoalMin).clamp(0.0, 1.0);
    final yearlyFrac = (completedCount / yearlyGoalBooks).clamp(0.0, 1.0);

    final badges = <(String, bool)>[
      ('First listen', totalHours > 0),
      ('7-day streak', streak >= 7),
      ('30-day streak', streak >= 30),
      ('10+ hours', totalHours >= 10),
      ('100+ hours', totalHours >= 100),
      ('First finish', completedCount >= 1),
      ('5 books', completedCount >= 5),
      ('10 books', completedCount >= 10),
    ];

    return Container(
      padding: const EdgeInsets.all(Space.s4),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Corner.card),
        border: Border.all(color: context.colors.separator),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: dailyFrac,
                      strokeWidth: 6,
                      backgroundColor: context.colors.fill,
                      color: context.colors.accent,
                      semanticsLabel: 'Daily listening goal',
                    ),
                    Text(
                      '${(dailyFrac * 100).round()}%',
                      style: context.type.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Listening Goals',
                            style: context.type.headline,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => unawaited(
                            _showRecap(context, days, completedCount, streak),
                          ),
                          icon: const Icon(Symbols.auto_awesome_rounded, size: 16),
                          label: const Text('Recap'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Today: ${todayMin.round()} / $dailyGoalMin min'
                      '${streak > 0 ? ' · $streak-day streak' : ''}',
                      style: context.type.callout.copyWith(
                        color: context.colors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: Space.s2),
                    LinearProgressIndicator(
                      value: yearlyFrac,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(Corner.pill),
                      backgroundColor: context.colors.fill,
                      color: context.colors.success,
                      semanticsLabel: 'Yearly reading goal',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Books finished: $completedCount / $yearlyGoalBooks',
                      style: context.type.caption.copyWith(
                        color: context.colors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s4),
          Text(
            'Last 12 weeks',
            style: context.type.caption.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: Space.s2),
          _Heatmap(days: days, today: today),
          const SizedBox(height: Space.s4),
          Text(
            'Badges',
            style: context.type.caption.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: Space.s2),
          Wrap(
            spacing: Space.s2,
            runSpacing: Space.s2,
            children: [
              for (final (label, unlocked) in badges)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: unlocked
                        ? context.colors.accentSoft
                        : context.colors.fill,
                    borderRadius: BorderRadius.circular(Corner.pill),
                  ),
                  child: Text(
                    unlocked ? '★ $label' : label,
                    style: context.type.caption.copyWith(
                      color: unlocked
                          ? context.colors.onAccentSoft
                          : context.colors.textSecondary,
                      fontWeight: unlocked ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days, required this.today});
  final Map<String, double> days;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    const weeks = 12;
    final end = DateTime(today.year, today.month, today.day);
    final start = end.subtract(const Duration(days: weeks * 7 - 1));
    final maxSec = days.values.fold<double>(1800, math.max);

    Color cellColor(double sec) {
      if (sec <= 0) return context.colors.fill;
      final level = (sec / maxSec).clamp(0.0, 1.0);
      if (level < 0.25) return context.colors.accent.withValues(alpha: 0.28);
      if (level < 0.5) return context.colors.accent.withValues(alpha: 0.50);
      if (level < 0.75) return context.colors.accent.withValues(alpha: 0.75);
      return context.colors.accent;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var w = 0; w < weeks; w++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Column(
                children: [
                  for (var d = 0; d < 7; d++)
                    Builder(
                      builder: (_) {
                        final date = start.add(Duration(days: w * 7 + d));
                        final sec = days[dayKey(date)] ?? 0;
                        return Tooltip(
                          message:
                              '${dayKey(date)}: ${(sec / 60).round()} min',
                          child: Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.only(bottom: 4),
                            decoration: BoxDecoration(
                              color: cellColor(sec),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
