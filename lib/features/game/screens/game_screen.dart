import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../history/domain/session_record.dart';
import '../../settings/app_settings.dart';
import '../engine/adaptive.dart';
import '../engine/models.dart';
import '../engine/session_engine.dart';
import '../engine/trial_generator.dart';
import '../engine/trial_timer.dart';
import '../widgets/match_button.dart';
import '../widgets/stimulus_grid.dart';
import 'summary_screen.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  /// Settings are frozen for the length of a session.
  late final AppSettings _settings;
  late final SessionEngine _engine;
  late final TrialTimer _timer;

  final Map<StimulusStream, Color> _flash = {};
  final Map<StimulusStream, Timer> _flashTimers = {};

  int? _activeCell;
  int? _trial;
  bool _paused = false;

  /// Correct matches in a row. Never updated when feedback is hidden, so it
  /// cannot give answers away.
  int _combo = 0;
  int _comboAtTrialStart = 0;

  @override
  void initState() {
    super.initState();
    _settings = ref.read(settingsProvider);
    final config = _settings.sessionConfig;
    _engine = SessionEngine(config, TrialGenerator().generate(config));
    _timer = TrialTimer(
      trialCount: config.totalTrials,
      trialDuration: Duration(milliseconds: _settings.trialMs),
      stimulusDuration: Duration(milliseconds: _settings.stimulusMs),
      onStimulusOn: _onStimulusOn,
      onStimulusOff: (_) => setState(() => _activeCell = null),
      onTrialEnd: _onTrialEnd,
      onFinished: _finish,
    )..start();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.dispose();
    for (final t in _flashTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  void _onStimulusOn(int index) {
    final trial = _engine.trials[index];
    _comboAtTrialStart = _combo;
    setState(() {
      _trial = index;
      _activeCell = trial.cell;
    });
    ref.read(audioProvider).speakLetter(trial.letter);
  }

  void _onTrialEnd(int index) {
    if (!_engine.isScoreable(index)) return;
    final mode = _settings.feedbackMode;
    if (mode == FeedbackMode.hidden) return;
    for (final stream in StimulusStream.values) {
      final match = _engine.isMatch(index, stream);
      final pressed = _engine.pressed(index, stream);
      if (match && !pressed) {
        _combo = 0;
        _show(stream, GameColors.missed);
        ref.read(audioProvider).feedback(correct: false);
      } else if (pressed && mode == FeedbackMode.endOfTrial) {
        _show(stream, match ? GameColors.correct : GameColors.wrong);
        _combo = match ? _combo + 1 : 0;
        ref.read(audioProvider).feedback(correct: match);
      }
    }
    setState(() {});
  }

  void _show(StimulusStream stream, Color color) {
    _flashTimers[stream]?.cancel();
    setState(() => _flash[stream] = color);
    _flashTimers[stream] = Timer(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _flash.remove(stream));
    });
  }

  void _press(StimulusStream stream) {
    final index = _trial;
    if (index == null || _paused) return;
    final audio = ref.read(audioProvider)..click();
    final correct = _engine.press(index, stream);
    if (correct == null) return;
    if (_settings.feedbackMode == FeedbackMode.immediate) {
      _combo = correct ? _combo + 1 : 0;
      _show(stream, correct ? GameColors.correct : GameColors.wrong);
      audio.feedback(correct: correct);
    } else {
      setState(() {});
    }
  }

  /// "Registered" highlight that does not reveal whether it was right.
  Color? _highlight(StimulusStream stream) {
    final flash = _flash[stream];
    if (flash != null) return flash;
    final index = _trial;
    if (index != null &&
        _settings.feedbackMode != FeedbackMode.immediate &&
        _engine.pressed(index, stream)) {
      return Theme.of(context).colorScheme.primary;
    }
    return null;
  }

  void _pause() {
    if (_paused) return;
    _timer.pause();
    setState(() {
      _paused = true;
      _activeCell = null;
    });
  }

  void _resume() {
    // The interrupted trial is replayed, so discard its presses.
    _engine.clearTrial(_timer.index);
    setState(() {
      _combo = _comboAtTrialStart;
      _paused = false;
      _trial = null;
      _flash.clear();
    });
    _timer.resume();
  }

  Future<void> _finish() async {
    final record = SessionRecord.fromEngine(
      _engine,
      timestamp: DateTime.now(),
      trialMs: _settings.trialMs,
      stimulusMs: _settings.stimulusMs,
    );
    final decision = decideLevel(
      n: record.n,
      accuracy: record.accuracy,
      mode: _settings.adaptiveMode,
      upPercent: _settings.upPercent,
      downPercent: _settings.downPercent,
    );
    var saved = record;
    if (!decision.needsConfirmation && decision.to != decision.from) {
      saved = record.withNextN(decision.to);
      ref
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(level: decision.to));
    }
    await ref.read(historyProvider.notifier).save(saved);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SummaryScreen(record: saved, decision: decision),
      ),
    );
  }

  Future<void> _confirmQuit() async {
    _pause();
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit this session?'),
        content: const Text('An unfinished session is not saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep playing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (quit == true && mounted) Navigator.of(context).pop();
  }

  Widget? _comboBadge() {
    if (!_settings.showCombo ||
        _settings.feedbackMode == FeedbackMode.hidden ||
        _combo < 2) {
      return null;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(_combo),
      tween: Tween(begin: 1.35, end: 1),
      duration: _settings.animations
          ? const Duration(milliseconds: 220)
          : Duration.zero,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Text(
        '$_combo in a row',
        style: const TextStyle(
          color: GameColors.streak,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = _engine.config;
    final trial = _trial;
    final canPress = !_paused && trial != null && _engine.isScoreable(trial);
    final status = trial == null
        ? 'Get ready'
        : _engine.isScoreable(trial)
            ? 'Trial ${trial + 1} of ${config.totalTrials}'
            : 'Memorise: ${trial + 1} of ${config.n}';

    return PopScope(
      // Finishing uses pushReplacement, which PopScope does not block.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Dual ${config.n}-Back'),
          leading: IconButton(
            tooltip: 'Quit',
            icon: const Icon(Icons.close),
            onPressed: _confirmQuit,
          ),
          actions: [
            IconButton(
              tooltip: _paused ? 'Resume' : 'Pause',
              icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              onPressed: _paused ? _resume : _pause,
            ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                ProgressBar(
                  value: trial == null ? 0 : (trial + 1) / config.totalTrials,
                  from: trial == null ? 0 : trial / config.totalTrials,
                  color: Theme.of(context).colorScheme.primary,
                  animate: _settings.animations,
                ),
                const SizedBox(height: 12),
                Text(
                  _paused ? 'Paused' : status,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                // Fixed height, so the grid does not jump.
                SizedBox(height: 40, child: Center(child: _comboBadge())),
                Expanded(
                  child: Center(
                    child: StimulusGrid(
                      activeCell: _activeCell,
                      nineCells: config.nineCells,
                      showFixation: _settings.showFixation,
                      animate: _settings.animations,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                MatchButtons(
                  swap: _settings.swapButtons,
                  animate: _settings.animations,
                  onPosition:
                      canPress ? () => _press(StimulusStream.position) : null,
                  onAudio: canPress ? () => _press(StimulusStream.audio) : null,
                  positionHighlight: _highlight(StimulusStream.position),
                  audioHighlight: _highlight(StimulusStream.audio),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
