import 'dart:math';

import 'package:dual_n_back/features/game/engine/models.dart';
import 'package:dual_n_back/features/game/engine/trial_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('standard block is 20 + N trials', () {
    expect(SessionConfig.standard(3).totalTrials, 23);
  });

  test('a very short custom block still leaves 10 scoreable trials', () {
    expect(SessionConfig.standard(9, customTrials: 12).totalTrials, 19);
  });

  test('20 scoreable trials give 6 targets per stream, 2 of them dual', () {
    final config = SessionConfig.standard(2);
    final trials = TrialGenerator(Random(1)).generate(config);
    expect(trials.where((t) => t.positionMatch).length, 6);
    expect(trials.where((t) => t.audioMatch).length, 6);
    expect(trials.where((t) => t.positionMatch && t.audioMatch).length, 2);
  });

  test('flags always agree with the sequence, for every N and lure level', () {
    for (var seed = 0; seed < 100; seed++) {
      for (var n = kMinN; n <= kMaxN; n++) {
        for (final lure in LureLevel.values) {
          final config = SessionConfig.standard(n, lureLevel: lure);
          final trials = TrialGenerator(Random(seed)).generate(config);
          expect(trials.length, config.totalTrials);

          for (final position in [true, false]) {
            int value(int i) => position ? trials[i].cell : trials[i].letter;
            var matches = 0;
            var lures = 0;
            for (var i = 0; i < trials.length; i++) {
              final isMatch = position
                  ? trials[i].positionMatch
                  : trials[i].audioMatch;
              final isLure = position
                  ? trials[i].positionLure
                  : trials[i].audioLure;
              final same = i >= n && value(i) == value(i - n);
              final near =
                  i >= n &&
                  !same &&
                  [
                    n - 1,
                    n + 1,
                  ].any((d) => d > 0 && i - d >= 0 && value(i) == value(i - d));
              expect(isMatch, same, reason: 'n=$n seed=$seed i=$i');
              expect(isLure, near, reason: 'n=$n seed=$seed i=$i');
              if (isMatch) matches++;
              if (isLure) lures++;
            }
            expect(
              matches,
              MatchQuota.forScoreable(config.scoreableTrials).perStream,
            );
            expect(lures, TrialGenerator.lureCount(config));
          }
        }
      }
    }
  });

  test('centre cell is only used in 9-cell mode', () {
    var sawCentre = false;
    for (var seed = 0; seed < 50; seed++) {
      final eight = TrialGenerator(Random(seed))
          .generate(SessionConfig.standard(2));
      expect(eight.any((t) => t.cell == kCentreCell), isFalse);
      final nine = TrialGenerator(Random(seed))
          .generate(SessionConfig.standard(2, nineCells: true));
      sawCentre = sawCentre || nine.any((t) => t.cell == kCentreCell);
    }
    expect(sawCentre, isTrue);
  });
}
