import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../history/domain/session_record.dart';
import '../../progress/domain/progression.dart';
import '../../progress/widgets/achievement_tile.dart';
import '../engine/adaptive.dart';
import '../engine/models.dart';
import '../engine/scoring.dart';
import '../widgets/timeline_review.dart';
import 'game_screen.dart';

String percent(double v) => '${(v * 100).round()}%';

/// Shown after a session, and again when a past session is opened
/// (then [decision] is null).
class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key, required this.record, this.decision});

  final SessionRecord record;
  final LevelDecision? decision;

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  bool _answered = false;
  late SessionRecord _record = widget.record;

  /// Only for a session that has just been played.
  SessionRewards? _rewards;
  bool _party = false;

  @override
  void initState() {
    super.initState();
    final decision = widget.decision;
    if (decision == null) return;
    final rewards = SessionRewards.of(widget.record, ref.read(historyProvider));
    _rewards = rewards;
    final levelledUp = decision.isUp && !decision.needsConfirmation;
    if (levelledUp ||
        rewards.rankUp ||
        rewards.personalBest ||
        rewards.unlocked.isNotEmpty ||
        starsFor(widget.record.accuracy) == 3) {
      _party = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(audioProvider).celebrate();
      });
    }
  }

  Future<void> _answer(bool accept) async {
    setState(() => _answered = true);
    if (!accept) return;
    // Show (or keep showing) the celebration for the new level.
    setState(() => _party = true);
    ref.read(audioProvider).celebrate();
    final to = widget.decision!.to;
    ref.read(settingsProvider.notifier).change((s) => s.copyWith(level: to));
    _record = _record.withNextN(to);
    await ref.read(historyProvider.notifier).save(_record);
    if (mounted) setState(() {});
  }

  String get _headline => switch (starsFor(_record.accuracy)) {
        3 => 'Brilliant!',
        2 => 'Great round',
        1 => 'Good effort',
        _ => 'Tough one. Keep at it',
      };

  /// How close the player was to the next level.
  String? _nudge(int upPercent, AdaptiveMode mode) {
    if (mode == AdaptiveMode.manual || _record.n >= kMaxN) return null;
    final gap = (upPercent - _record.accuracy * 100 - 1e-9).ceil();
    if (gap <= 0 || gap > 20) return null;
    return 'Only $gap% more to reach ${_record.n + 1}-Back';
  }

  Widget _hero(BuildContext context) {
    final r = _record;
    final s = ref.read(settingsProvider);
    final text = Theme.of(context).textTheme;
    final stars = starsFor(r.accuracy);
    final live = widget.decision != null;
    final nudge = live ? _nudge(s.upPercent, s.adaptiveMode) : null;
    return Column(
      children: [
        if (live) Text(_headline, style: text.headlineSmall),
        const SizedBox(height: 12),
        ProgressRing(
          value: r.accuracy,
          size: 170,
          stroke: 14,
          color: stars >= 2
              ? GameColors.correct
              : Theme.of(context).colorScheme.primary,
          animate: s.animations,
          child: Text(
            percent(r.accuracy),
            style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: '$stars of 3 stars',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Icon(
                  i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 40,
                  color: GameColors.gold,
                ),
            ],
          ),
        ),
        Text("Overall accuracy · d' ${_d(r.dPrime)}"),
        if (nudge != null) ...[
          const SizedBox(height: 8),
          Text(nudge, style: text.titleSmall),
        ],
      ],
    );
  }

  Widget _rewardCard(BuildContext context, SessionRewards w) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final animate = ref.read(settingsProvider).animations;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        '+${w.xp} XP',
                        style: text.titleLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text('Rank ${w.after.level} · ${w.after.title}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ProgressBar(
                    from: w.rankUp ? 0 : w.before.fraction,
                    value: w.after.fraction,
                    color: scheme.primary,
                    animate: animate,
                  ),
                ],
              ),
            ),
            if (w.rankUp)
              const ListTile(
                leading:
                    Icon(Icons.military_tech_rounded, color: GameColors.gold),
                title: Text('New rank reached'),
              ),
            if (w.personalBest)
              ListTile(
                leading: const Icon(Icons.trending_up_rounded,
                    color: GameColors.correct),
                title: Text('New personal best at ${_record.n}-Back'),
              ),
            for (final a in w.unlocked) AchievementTile(achievement: a),
          ],
        ),
      ),
    );
  }

  String get _levelText {
    final from = _record.n;
    final to = _record.nextN;
    if (to > from) return 'Level up: N is now $to';
    if (to < from) return 'Level down: N is now $to';
    return 'N stays at $from';
  }

  @override
  Widget build(BuildContext context) {
    final r = _record;
    final text = Theme.of(context).textTheme;
    final settings = ref.read(settingsProvider);
    final rewards = _rewards;
    final live = widget.decision != null;
    final asking = (widget.decision?.needsConfirmation ?? false) && !_answered;

    return Scaffold(
      appBar: AppBar(title: Text('${r.n}-Back results')),
      body: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _hero(context),
                const SizedBox(height: 16),
                if (asking)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            'Ready for N = ${widget.decision!.to}?',
                            style: text.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: () => _answer(false),
                                child: const Text('Stay'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: () => _answer(true),
                                child: const Text('Level up'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Center(child: Text(_levelText, style: text.titleMedium)),
                const SizedBox(height: 8),
                if (rewards != null) _rewardCard(context, rewards),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Table(
                      columnWidths: const {0: FlexColumnWidth(1.6)},
                      children: [
                        _row(['', 'Position', 'Sound'], bold: true),
                        _metric('Accuracy', (s) => percent(s.accuracy)),
                        _metric("d'", (s) => _d(s.dPrime)),
                        _metric('Hits', (s) => '${s.hits}'),
                        _metric('Misses', (s) => '${s.misses}'),
                        _metric('False alarms', (s) => '${s.falseAlarms}'),
                        _metric(
                          'Correct rejections',
                          (s) => '${s.correctRejections}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${r.trialCount} trials · ${r.trialMs / 1000}s each · '
                  '${(r.lureLevel.rate * 100).round()}% lures · '
                  '${r.nineCells ? 9 : 8} cells',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 16),
                TimelineReview(timeline: r.timeline),
              ],
            ),
          ),
          if (_party && settings.animations && settings.celebrations)
            const Positioned.fill(child: Confetti()),
        ],
      ),
      bottomNavigationBar: live
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Home'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: asking
                            ? null
                            : () => Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => const GameScreen(),
                                  ),
                                ),
                        child: const Text('Play again'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  String _d(double v) => v.toStringAsFixed(2);

  TableRow _metric(String label, String Function(StreamScore) value) =>
      _row([label, value(_record.visual), value(_record.audio)]);

  TableRow _row(List<String> cells, {bool bold = false}) => TableRow(
        children: [
          for (final c in cells)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                c,
                style:
                    bold ? const TextStyle(fontWeight: FontWeight.bold) : null,
              ),
            ),
        ],
      );
}
