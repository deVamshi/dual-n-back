import 'dart:math';

import 'models.dart';

class StreamScore {
  const StreamScore({
    this.hits = 0,
    this.misses = 0,
    this.falseAlarms = 0,
    this.correctRejections = 0,
  });

  factory StreamScore.fromOutcomes(Iterable<Outcome> outcomes) {
    var h = 0, m = 0, f = 0, c = 0;
    for (final o in outcomes) {
      switch (o) {
        case Outcome.hit:
          h++;
        case Outcome.miss:
          m++;
        case Outcome.falseAlarm:
          f++;
        case Outcome.correctRejection:
          c++;
      }
    }
    return StreamScore(
      hits: h,
      misses: m,
      falseAlarms: f,
      correctRejections: c,
    );
  }

  final int hits;
  final int misses;
  final int falseAlarms;
  final int correctRejections;

  StreamScore operator +(StreamScore other) => StreamScore(
        hits: hits + other.hits,
        misses: misses + other.misses,
        falseAlarms: falseAlarms + other.falseAlarms,
        correctRejections: correctRejections + other.correctRejections,
      );

  /// hits / (hits + misses + false alarms), from 0 to 1.
  ///
  /// Correct rejections are left out on purpose: with about 70% non-matches,
  /// counting them would give roughly 70% for never pressing anything.
  double get accuracy {
    final total = hits + misses + falseAlarms;
    return total == 0 ? 1 : hits / total;
  }

  /// Sensitivity index with the log-linear correction, so that perfect or
  /// empty hit and false-alarm rates stay finite.
  double get dPrime {
    final hitRate = (hits + 0.5) / (hits + misses + 1);
    final faRate = (falseAlarms + 0.5) / (falseAlarms + correctRejections + 1);
    return inverseNormalCdf(hitRate) - inverseNormalCdf(faRate);
  }

  List<int> toList() => [hits, misses, falseAlarms, correctRejections];

  static StreamScore fromList(List<dynamic> v) => StreamScore(
        hits: v[0] as int,
        misses: v[1] as int,
        falseAlarms: v[2] as int,
        correctRejections: v[3] as int,
      );
}

Outcome classify({required bool isMatch, required bool pressed}) {
  if (isMatch) return pressed ? Outcome.hit : Outcome.miss;
  return pressed ? Outcome.falseAlarm : Outcome.correctRejection;
}

/// Quantile function of the standard normal distribution
/// (Acklam's rational approximation, relative error about 1e-9).
double inverseNormalCdf(double p) {
  if (p <= 0 || p >= 1) {
    throw ArgumentError.value(p, 'p', 'must be strictly between 0 and 1');
  }
  const a = [
    -3.969683028665376e+01,
    2.209460984245205e+02,
    -2.759285104469687e+02,
    1.383577518672690e+02,
    -3.066479806614716e+01,
    2.506628277459239e+00,
  ];
  const b = [
    -5.447609879822406e+01,
    1.615858368580409e+02,
    -1.556989798598866e+02,
    6.680131188771972e+01,
    -1.328068155288572e+01,
  ];
  const c = [
    -7.784894002430293e-03,
    -3.223964580411365e-01,
    -2.400758277161838e+00,
    -2.549732539343734e+00,
    4.374664141464968e+00,
    2.938163982698783e+00,
  ];
  const d = [
    7.784695709041462e-03,
    3.224671290700398e-01,
    2.445134137142996e+00,
    3.754408661907416e+00,
  ];
  const low = 0.02425;

  double tail(double q) =>
      (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) /
      ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);

  if (p < low) return tail(sqrt(-2 * log(p)));
  if (p > 1 - low) return -tail(sqrt(-2 * log(1 - p)));
  final q = p - 0.5;
  final r = q * q;
  return (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) *
      q /
      (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1);
}
