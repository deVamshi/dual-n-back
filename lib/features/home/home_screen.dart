import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../game/engine/adaptive.dart';
import '../game/engine/models.dart';
import '../game/screens/game_screen.dart';
import '../game/screens/tutorial_screen.dart';
import '../history/screens/dashboard_screen.dart';
import '../history/screens/history_screen.dart';
import '../history/widgets/goal_card.dart';
import '../progress/domain/progression.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (!ref.read(settingsProvider).tutorialSeen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(const TutorialScreen());
      });
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    // Refresh "today" in case the date changed while away.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    final history = ref.watch(historyProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final accent = kAccents[s.accent];
    final rank = Rank.fromXp(totalXp(history));

    // The locked achievement that is closest to done.
    final locked = achievementsFor(history).where((a) => !a.unlocked).toList()
      ..sort((a, b) => b.fraction.compareTo(a.fraction));
    final goal = locked.isEmpty ? null : locked.first;

    void step(int by) =>
        notifier.change((v) => v.copyWith(level: v.level + by));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dual N-Back'),
        actions: [
          IconButton(
            tooltip: 'How to play',
            icon: const Icon(Icons.help_outline),
            onPressed: () => _open(const TutorialScreen()),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _open(const SettingsScreen()),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.military_tech_rounded,
                            color: scheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Rank ${rank.level} · ${rank.title}',
                            style: text.titleMedium,
                          ),
                        ),
                        Text('${rank.into} / ${rank.span} XP'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ProgressBar(
                      value: rank.fraction,
                      color: scheme.primary,
                      animate: s.animations,
                    ),
                  ],
                ),
              ),
            ),
            const GoalCard(),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent.start, accent.end],
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _stepButton(
                        'Lower N',
                        Icons.remove,
                        s.level > kMinN ? () => step(-1) : null,
                      ),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'N = ${s.level}',
                            style: text.displayMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      _stepButton(
                        'Raise N',
                        Icons.add,
                        s.level < kMaxN ? () => step(1) : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    switch (s.adaptiveMode) {
                      AdaptiveMode.auto =>
                        'Adapts automatically after each round',
                      AdaptiveMode.confirm => 'Asks before levelling up',
                      AdaptiveMode.manual => 'Manual level',
                    },
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF16182B),
                    ),
                    onPressed: () => _open(const GameScreen()),
                    icon: const Icon(Icons.play_arrow_rounded, size: 30),
                    label: Text('Start ${s.sessionConfig.totalTrials} trials'),
                  ),
                ],
              ),
            ),
            if (goal != null)
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.emoji_events_outlined,
                    color: GameColors.gold,
                  ),
                  title: Text('Next: ${goal.title}'),
                  subtitle: Text(goal.description),
                  trailing: Text(
                    goal.target == 1 || goal.id.startsWith('n')
                        ? ''
                        : '${goal.progress}/${goal.target}',
                  ),
                  onTap: () => _open(const DashboardScreen()),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _open(const DashboardScreen()),
                    icon: const Icon(Icons.show_chart),
                    label: const Text('Progress'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _open(const HistoryScreen()),
                    icon: const Icon(Icons.history),
                    label: const Text('History'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepButton(String tooltip, IconData icon, VoidCallback? onPressed) =>
      IconButton.filled(
        tooltip: tooltip,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white24,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white10,
          disabledForegroundColor: Colors.white38,
          minimumSize: const Size(52, 52),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
      );
}
