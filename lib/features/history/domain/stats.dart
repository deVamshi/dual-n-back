import 'dart:convert';
import 'dart:math';

import '../../settings/app_settings.dart';
import 'session_record.dart';

DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

// Calendar arithmetic, so daylight-saving changes cannot skip a day.
DateTime _previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

/// Sessions completed, or whole minutes trained, on [day].
int dailyProgress(List<SessionRecord> all, DateTime day, GoalType type) {
  final today = all.where((r) => dayOf(r.timestamp) == dayOf(day));
  if (type == GoalType.sessions) return today.length;
  return today.fold<int>(0, (sum, r) => sum + r.durationSeconds) ~/ 60;
}

/// Consecutive days on which the goal was met. An unfinished today does not
/// break a streak that ran up to yesterday.
int currentStreak(
  List<SessionRecord> all,
  DateTime now,
  GoalType type,
  int target,
) {
  bool met(DateTime d) => dailyProgress(all, d, type) >= target;
  var day = dayOf(now);
  if (!met(day)) day = _previousDay(day);
  var streak = 0;
  while (met(day)) {
    streak++;
    day = _previousDay(day);
  }
  return streak;
}

class DayStats {
  const DayStats(this.day, this.n, this.visual, this.audio, this.dPrime);

  final DateTime day;
  final double n;
  final double visual;
  final double audio;
  final double dPrime;
}

/// Per-day averages, oldest first. [days] null means all time.
List<DayStats> dailyAverages(
  List<SessionRecord> all,
  DateTime now, {
  int? days,
}) {
  final from =
      days == null ? null : DateTime(now.year, now.month, now.day - days + 1);
  final grouped = <DateTime, List<SessionRecord>>{};
  for (final r in all) {
    final d = dayOf(r.timestamp);
    if (from != null && d.isBefore(from)) continue;
    grouped.putIfAbsent(d, () => []).add(r);
  }
  double mean(List<SessionRecord> l, double Function(SessionRecord) f) =>
      l.map(f).reduce((a, b) => a + b) / l.length;
  return [
    for (final d in grouped.keys.toList()..sort())
      DayStats(
        d,
        mean(grouped[d]!, (r) => r.n.toDouble()),
        mean(grouped[d]!, (r) => r.visualAccuracy),
        mean(grouped[d]!, (r) => r.audioAccuracy),
        mean(grouped[d]!, (r) => r.dPrime),
      ),
  ];
}

class PersonalBest {
  const PersonalBest(this.accuracy, this.dPrime, this.sessions);

  final double accuracy;
  final double dPrime;
  final int sessions;
}

/// Best accuracy and best d' per N level (they may come from different
/// sessions), ordered by N.
Map<int, PersonalBest> personalBests(List<SessionRecord> all) {
  final result = <int, PersonalBest>{};
  for (final r in all) {
    final old = result[r.n];
    result[r.n] = old == null
        ? PersonalBest(r.accuracy, r.dPrime, 1)
        : PersonalBest(
            max(old.accuracy, r.accuracy),
            max(old.dPrime, r.dPrime),
            old.sessions + 1,
          );
  }
  return {for (final n in result.keys.toList()..sort()) n: result[n]!};
}

String toJsonExport(List<SessionRecord> all) =>
    const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'sessions': [for (final r in all) r.toMap()],
    });

String toCsvExport(List<SessionRecord> all) {
  final rows = <String>[
    'timestamp,n,next_n,accuracy,visual_accuracy,audio_accuracy,d_prime,'
        'v_hits,v_misses,v_false_alarms,v_correct_rejections,'
        'a_hits,a_misses,a_false_alarms,a_correct_rejections,'
        'trials,trial_ms,stimulus_ms,lure_rate,grid_cells,duration_s',
    for (final r in all)
      [
        r.timestamp.toIso8601String(),
        r.n,
        r.nextN,
        r.accuracy.toStringAsFixed(4),
        r.visualAccuracy.toStringAsFixed(4),
        r.audioAccuracy.toStringAsFixed(4),
        r.dPrime.toStringAsFixed(3),
        ...r.visual.toList(),
        ...r.audio.toList(),
        r.trialCount,
        r.trialMs,
        r.stimulusMs,
        r.lureLevel.rate,
        r.nineCells ? 9 : 8,
        r.durationSeconds,
      ].join(','),
  ];
  return '${rows.join('\n')}\n';
}
