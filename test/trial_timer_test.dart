import 'dart:async';

import 'package:dual_n_back/features/game/engine/trial_timer.dart';
import 'package:flutter_test/flutter_test.dart';

/// A hand-cranked clock, so the test needs no real waiting.
class FakeClock {
  int now = 0;
  final List<FakeTimer> timers = [];

  Timer create(Duration d, void Function() callback) {
    final t = FakeTimer(now + d.inMilliseconds, callback);
    timers.add(t);
    return t;
  }

  void advance(int ms) {
    final end = now + ms;
    while (true) {
      final due = timers.where((t) => t.isActive && t.at <= end).toList()
        ..sort((a, b) => a.at.compareTo(b.at));
      if (due.isEmpty) break;
      now = due.first.at;
      due.first.fire();
    }
    now = end;
  }
}

class FakeTimer implements Timer {
  FakeTimer(this.at, this.callback);

  final int at;
  final void Function() callback;
  bool _active = true;

  void fire() {
    _active = false;
    callback();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}

void main() {
  TrialTimer build(FakeClock clock, List<String> log) => TrialTimer(
    trialCount: 2,
    trialDuration: const Duration(milliseconds: 3000),
    stimulusDuration: const Duration(milliseconds: 500),
    onStimulusOn: (i) => log.add('on$i'),
    onStimulusOff: (i) => log.add('off$i'),
    onTrialEnd: (i) => log.add('end$i'),
    onFinished: () => log.add('done'),
    createTimer: clock.create,
  );

  test('runs every trial once, in order', () {
    final clock = FakeClock();
    final log = <String>[];
    build(clock, log).start();
    clock.advance(20000);
    expect(log.join(' '), 'on0 off0 end0 on1 off1 end1 done');
  });

  test('pause stops the clock and resume replays the trial', () {
    final clock = FakeClock();
    final log = <String>[];
    final timer = build(clock, log)..start();
    clock.advance(2100);
    timer.pause();
    clock.advance(10000);
    expect(log.join(' '), 'on0');
    timer.resume();
    clock.advance(20000);
    expect(log.join(' '), 'on0 on0 off0 end0 on1 off1 end1 done');
  });
}
