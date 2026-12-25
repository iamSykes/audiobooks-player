import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Daily listening goal ring, yearly book goal, and 12-week activity heatmap.
class ListeningGoalsCard extends ConsumerWidget {
  const ListeningGoalsCard({required this.completedCount, super.key});

  final int completedCount;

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
    final dailyFrac = (todayMin / dailyGoalMin).clamp(0.0, 1.0);
    final yearlyFrac = (completedCount / yearlyGoalBooks).clamp(0.0, 1.0);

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
                    Text('Listening Goals', style: context.type.headline),
                    const SizedBox(height: 2),
                    Text(
                      'Today: ${todayMin.round()} / $dailyGoalMin min',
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
