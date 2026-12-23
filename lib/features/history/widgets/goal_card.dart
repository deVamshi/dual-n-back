import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../settings/app_settings.dart';
import '../domain/stats.dart';

/// Today's progress ring, the streak counter and the last seven days.
class GoalCard extends ConsumerWidget {
  const GoalCard({super.key});

  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final history = ref.watch(historyProvider);
    final now = DateTime.now();
    final done = dailyProgress(history, now, s.goalType);
    final streak = currentStreak(history, now, s.goalType, s.goalTarget);
    final unit = s.goalType == GoalType.sessions ? 'sessions' : 'minutes';
    final complete = done >= s.goalTarget;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                ProgressRing(
                  value: done / s.goalTarget,
                  size: 68,
                  stroke: 8,
                  color: complete ? GameColors.correct : scheme.primary,
                  animate: s.animations,
                  child: Icon(
                    complete ? Icons.check_rounded : Icons.flag_rounded,
                    color: complete ? GameColors.correct : scheme.primary,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today: $done of ${s.goalTarget} $unit',
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 20,
                            color:
                                streak > 0 ? GameColors.streak : scheme.outline,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Streak: $streak ${streak == 1 ? 'day' : 'days'}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var back = 6; back >= 0; back--)
                  _day(
                    context,
                    DateTime(now.year, now.month, now.day - back),
                    dailyProgress(
                      history,
                      DateTime(now.year, now.month, now.day - back),
                      s.goalType,
                    ),
                    s.goalTarget,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Filled when the goal was met, outlined when only partly done.
  Widget _day(BuildContext context, DateTime day, int done, int target) {
    final scheme = Theme.of(context).colorScheme;
    final met = done >= target;
    return Semantics(
      label:
          '${day.day}/${day.month}: ${met ? 'goal met' : '$done of $target'}',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: met ? GameColors.streak : scheme.surfaceContainerHighest,
              border: !met && done > 0
                  ? Border.all(color: GameColors.streak, width: 2)
                  : null,
            ),
            child: met
                ? const Icon(Icons.check_rounded, size: 18, color: Colors.black)
                : null,
          ),
          const SizedBox(height: 4),
          Text(
            _weekdays[day.weekday - 1],
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
