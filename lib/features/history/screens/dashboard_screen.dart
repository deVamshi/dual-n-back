import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../game/screens/summary_screen.dart';
import '../../progress/domain/progression.dart';
import '../../progress/widgets/achievement_tile.dart';
import '../domain/stats.dart';
import '../widgets/goal_card.dart';
import '../widgets/trend_chart.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  /// 0 means all time.
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final animate = ref.watch(settingsProvider).animations;
    final data = dailyAverages(
      history,
      DateTime.now(),
      days: _days == 0 ? null : _days,
    );
    final bests = personalBests(history);
    final achievements = achievementsFor(history);
    final unlocked = achievements.where((a) => a.unlocked).length;
    final rank = Rank.fromXp(totalXp(history));

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const GoalCard(),
          Row(
            children: [
              _stat(context, '${rank.xp}', 'Total XP'),
              _stat(context, '${history.length}', 'Sessions'),
              _stat(context, '${longestDayRun(history)}', 'Best run (days)'),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7D')),
              ButtonSegment(value: 30, label: Text('30D')),
              ButtonSegment(value: 0, label: Text('All')),
            ],
            selected: {_days},
            onSelectionChanged: (v) => setState(() => _days = v.first),
          ),
          TrendChart(
            title: 'Average N level',
            data: data,
            animate: animate,
            minY: 0,
            series: [
              Series('N', Theme.of(context).colorScheme.primary, (d) => d.n),
            ],
          ),
          TrendChart(
            title: 'Accuracy (%) by stream',
            data: data,
            animate: animate,
            minY: 0,
            maxY: 100,
            series: [
              Series('Position', GameColors.visual, (d) => d.visual * 100),
              Series('Sound', GameColors.audio, (d) => d.audio * 100),
            ],
          ),
          TrendChart(
            title: "Sensitivity (d')",
            data: data,
            animate: animate,
            series: [
              Series(
                "d'",
                Theme.of(context).colorScheme.tertiary,
                (d) => d.dPrime,
              ),
            ],
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Best by level',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (bests.isEmpty) const Text('Play a session to set one.'),
                  for (final e in bests.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${e.key}-Back'),
                      subtitle: Text('${e.value.sessions} sessions'),
                      trailing: Text(
                        "${percent(e.value.accuracy)} · "
                        "d' ${e.value.dPrime.toStringAsFixed(2)}",
                      ),
                    ),
                ],
              ),
            ),
          ),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    'Achievements · $unlocked of ${achievements.length}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final a in achievements) AchievementTile(achievement: a),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) => Expanded(
        child: Card(
          margin: const EdgeInsets.all(3),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      );
}
