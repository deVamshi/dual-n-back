import 'dart:math';

import 'models.dart';

/// Number of match trials of each kind in one block.
///
/// For 20 scoreable trials this gives the familiar 4 position-only,
/// 4 audio-only and 2 dual matches (6 targets per stream).
class MatchQuota {
  const MatchQuota(this.positionOnly, this.audioOnly, this.dual);

  factory MatchQuota.forScoreable(int scoreable) {
    final single = max(1, (scoreable * 0.2).round());
    final dual = max(1, (scoreable * 0.1).round());
    return MatchQuota(single, single, dual);
  }

  final int positionOnly;
  final int audioOnly;
  final int dual;

  int get perStream => positionOnly + dual;
}

class TrialGenerator {
  TrialGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  static int lureCount(SessionConfig config) {
    final quota = MatchQuota.forScoreable(config.scoreableTrials);
    final nonMatches = config.scoreableTrials - quota.perStream;
    return (nonMatches * config.lureLevel.rate).round();
  }

  List<Trial> generate(SessionConfig config) {
    final n = config.n;
    final quota = MatchQuota.forScoreable(config.scoreableTrials);
    final scoreable = [for (var i = n; i < config.totalTrials; i++) i]
      ..shuffle(_random);

    final dual = scoreable.take(quota.dual).toSet();
    final positionOnly =
        scoreable.skip(quota.dual).take(quota.positionOnly).toSet();
    final audioOnly = scoreable
        .skip(quota.dual + quota.positionOnly)
        .take(quota.audioOnly)
        .toSet();

    final position = _buildStream(
        config,
        {
          ...dual,
          ...positionOnly,
        },
        config.activeCells);
    final audio = _buildStream(
      config,
      {...dual, ...audioOnly},
      [for (var i = 0; i < kLetters.length; i++) i],
    );

    return [
      for (var i = 0; i < config.totalTrials; i++)
        Trial(
          cell: position.values[i],
          letter: audio.values[i],
          positionMatch: position.matches.contains(i),
          audioMatch: audio.matches.contains(i),
          positionLure: position.lures.contains(i),
          audioLure: audio.lures.contains(i),
        ),
    ];
  }

  _Stream _buildStream(
    SessionConfig config,
    Set<int> matches,
    List<int> alphabet,
  ) {
    final n = config.n;
    final wanted = lureCount(config);
    final distances = [if (n > 1) n - 1, n + 1];

    // A randomly chosen lure slot can be impossible (the item N-1 back may
    // equal the item N back), so retry with fresh positions until it fits.
    for (var attempt = 0; attempt < 1000; attempt++) {
      final candidates = [
        for (var i = n; i < config.totalTrials; i++)
          if (!matches.contains(i) && distances.any((d) => i - d >= 0)) i,
      ]..shuffle(_random);
      final lures = candidates.take(wanted).toSet();

      final values = <int>[];
      var ok = true;
      for (var i = 0; i < config.totalTrials && ok; i++) {
        if (matches.contains(i)) {
          values.add(values[i - n]);
          continue;
        }
        final target = i >= n ? values[i - n] : null;
        final near = <int>{
          for (final d in distances)
            if (i >= n && i - d >= 0) values[i - d],
        };
        final List<int> pool;
        if (lures.contains(i)) {
          pool = near.where((v) => v != target).toList();
        } else {
          pool =
              alphabet.where((v) => v != target && !near.contains(v)).toList();
        }
        if (pool.isEmpty) {
          ok = false;
        } else {
          values.add(pool[_random.nextInt(pool.length)]);
        }
      }
      if (ok) return _Stream(values, matches, lures);
    }
    throw StateError('Could not build a sequence for n=$n');
  }
}

class _Stream {
  _Stream(this.values, this.matches, this.lures);

  final List<int> values;
  final Set<int> matches;
  final Set<int> lures;
}
