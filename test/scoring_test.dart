import 'dart:math';

import 'package:dual_n_back/features/game/engine/adaptive.dart';
import 'package:dual_n_back/features/game/engine/models.dart';
import 'package:dual_n_back/features/game/engine/scoring.dart';
import 'package:dual_n_back/features/game/engine/session_engine.dart';
import 'package:dual_n_back/features/game/engine/trial_generator.dart';
import 'package:dual_n_back/features/history/domain/session_record.dart';
import 'package:dual_n_back/features/history/domain/stats.dart';
import 'package:dual_n_back/features/settings/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

SessionRecord record(DateTime when, {int n = 2, int hits = 6}) => SessionRecord(
  timestamp: when,
  n: n,
  nextN: n,
  visual: StreamScore(hits: hits, misses: 6 - hits, correctRejections: 14),
  audio: const StreamScore(hits: 6, correctRejections: 14),
  trialCount: 22,
  trialMs: 3000,
  stimulusMs: 500,
  lureLevel: LureLevel.medium,
  nineCells: false,
  durationSeconds: 66,
);

void main() {
  group('d prime', () {
    test('inverse normal CDF matches reference values', () {
      expect(inverseNormalCdf(0.5), closeTo(0, 1e-8));
      expect(inverseNormalCdf(0.975), closeTo(1.959964, 1e-5));
      expect(inverseNormalCdf(0.01), closeTo(-2.326348, 1e-5));
    });

    test('matches a hand calculation', () {
      // H = 5.5/7 = 0.785714, F = 2.5/15 = 0.166667
      // z(H) = 0.791639, z(F) = -0.967422
      const s = StreamScore(
        hits: 5,
        misses: 1,
        falseAlarms: 2,
        correctRejections: 12,
      );
      expect(s.dPrime, closeTo(1.759061, 1e-4));
    });

    test('pressing every time or never carries no sensitivity', () {
      const always = StreamScore(hits: 10, falseAlarms: 10);
      const never = StreamScore(misses: 10, correctRejections: 10);
      expect(always.dPrime, closeTo(0, 1e-8));
      expect(never.dPrime, closeTo(0, 1e-8));
    });

    test('a perfect score is finite', () {
      const s = StreamScore(hits: 6, correctRejections: 14);
      expect(s.dPrime.isFinite, isTrue);
      expect(s.dPrime, greaterThan(3));
    });
  });

  group('accuracy', () {
    test('ignores correct rejections', () {
      const s = StreamScore(
        hits: 4,
        misses: 2,
        falseAlarms: 2,
        correctRejections: 12,
      );
      expect(s.accuracy, 0.5);
    });

    test('never pressing scores zero', () {
      const s = StreamScore(misses: 6, correctRejections: 14);
      expect(s.accuracy, 0);
    });
  });

  group('session engine', () {
    SessionEngine engine() {
      final config = SessionConfig.standard(2);
      return SessionEngine(config, TrialGenerator(Random(7)).generate(config));
    }

    test('ignores warm-up and repeated presses', () {
      final e = engine();
      expect(e.press(0, StimulusStream.position), isNull);
      expect(e.press(2, StimulusStream.audio), isNotNull);
      expect(e.press(2, StimulusStream.audio), isNull);
    });

    test('perfect play scores 100% and round-trips through a map', () {
      final e = engine();
      for (var i = 2; i < e.trials.length; i++) {
        for (final s in StimulusStream.values) {
          if (e.isMatch(i, s)) e.press(i, s);
        }
      }
      final r = SessionRecord.fromEngine(
        e,
        timestamp: DateTime(2026, 12, 23, 7),
        trialMs: 3000,
        stimulusMs: 500,
      );
      expect(r.accuracy, 1);
      final copy = SessionRecord.fromMap(r.toMap());
      expect(copy.toMap().toString(), r.toMap().toString());
    });
  });

  group('adaptive level', () {
    LevelDecision decide(
      double accuracy, {
      int n = 3,
      AdaptiveMode mode = AdaptiveMode.auto,
    }) => decideLevel(
      n: n,
      accuracy: accuracy,
      mode: mode,
      upPercent: 80,
      downPercent: 50,
    );

    test('thresholds are inclusive', () {
      expect(decide(0.8).to, 4);
      expect(decide(0.5).to, 2);
      expect(decide(0.65).to, 3);
    });

    test('respects limits and modes', () {
      expect(decide(1, n: kMaxN).to, kMaxN);
      expect(decide(0, n: kMinN).to, kMinN);
      expect(decide(1, mode: AdaptiveMode.manual).to, 3);
      expect(decide(1, mode: AdaptiveMode.confirm).needsConfirmation, isTrue);
      expect(decide(0, mode: AdaptiveMode.confirm).needsConfirmation, isFalse);
    });
  });

  group('history stats', () {
    final now = DateTime(2026, 12, 23, 12);

    test('streak survives an unfinished today', () {
      final all = [
        record(DateTime(2026, 12, 21, 9)),
        record(DateTime(2026, 12, 22, 9)),
      ];
      expect(currentStreak(all, now, GoalType.sessions, 1), 2);
    });

    test('a missed day breaks the streak', () {
      final all = [record(DateTime(2026, 12, 20, 9))];
      expect(currentStreak(all, now, GoalType.sessions, 1), 0);
    });

    test('daily averages respect the range', () {
      final all = [
        record(DateTime(2026, 12, 1)),
        record(DateTime(2026, 12, 23), n: 3),
        record(DateTime(2026, 12, 23), n: 4),
      ];
      expect(dailyAverages(all, now, days: 7).single.n, 3.5);
      expect(dailyAverages(all, now).length, 2);
    });

    test('CSV has matching column counts', () {
      final lines = toCsvExport([record(now)]).trim().split('\n');
      expect(lines[0].split(',').length, lines[1].split(',').length);
    });
  });

  test('settings round-trip and bad values fall back', () {
    const s = AppSettings(level: 5, theme: ThemeChoice.light);
    expect(AppSettings.fromMap(s.toMap()).toMap(), s.toMap());
    final bad = AppSettings.fromMap({'level': 'x', 'trialMs': 99999});
    expect(bad.level, 2);
    expect(bad.trialMs, 4000);
  });
}
