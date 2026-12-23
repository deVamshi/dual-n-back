import 'dart:async';

typedef TimerFactory = Timer Function(Duration, void Function());

/// Drives the trial clock: stimulus on, stimulus off, trial end.
class TrialTimer {
  TrialTimer({
    required this.trialCount,
    required this.trialDuration,
    required this.stimulusDuration,
    required this.onStimulusOn,
    required this.onStimulusOff,
    required this.onTrialEnd,
    required this.onFinished,
    this.leadIn = const Duration(seconds: 2),
    TimerFactory? createTimer,
  }) : _createTimer = createTimer ?? Timer.new;

  final int trialCount;
  final Duration trialDuration;
  final Duration stimulusDuration;
  final Duration leadIn;
  final void Function(int index) onStimulusOn;
  final void Function(int index) onStimulusOff;
  final void Function(int index) onTrialEnd;
  final void Function() onFinished;
  final TimerFactory _createTimer;

  final List<Timer> _timers = [];
  int _index = 0;
  bool _running = false;

  int get index => _index;
  bool get isRunning => _running;

  void start() {
    _cancel();
    _index = 0;
    _resumeAfter(leadIn);
  }

  void pause() {
    _running = false;
    _cancel();
  }

  /// Replays the interrupted trial from its beginning.
  void resume() {
    if (_running || _index >= trialCount) return;
    _resumeAfter(leadIn);
  }

  void dispose() => pause();

  void _resumeAfter(Duration delay) {
    _running = true;
    _timers.add(_createTimer(delay, _runTrial));
  }

  void _runTrial() {
    _cancel();
    final current = _index;
    onStimulusOn(current);
    _timers.add(_createTimer(stimulusDuration, () => onStimulusOff(current)));
    _timers.add(
      _createTimer(trialDuration, () {
        onTrialEnd(current);
        if (!_running) return;
        _index++;
        if (_index >= trialCount) {
          _running = false;
          _cancel();
          onFinished();
        } else {
          _runTrial();
        }
      }),
    );
  }

  void _cancel() {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
  }
}
