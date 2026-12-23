/// XP, ranks and achievements. Everything is derived from the saved history,
/// so there is nothing extra to store and past sessions count too.
library;

import 'dart:math';

import '../../history/domain/session_record.dart';

/// Scales with accuracy, N and block length. Doing nothing earns nothing.
int xpFor(SessionRecord r) =>
    (r.accuracy * 50 * r.n * (r.trialCount - r.n) / 20).round();

int totalXp(Iterable<SessionRecord> all) =>
    all.fold(0, (sum, r) => sum + xpFor(r));

/// 0 to 3 stars.
int starsFor(double accuracy) {
  if (accuracy >= 0.85) return 3;
  if (accuracy >= 0.70) return 2;
  if (accuracy >= 0.50) return 1;
  return 0;
}

const _titles = [
  'Novice',
  'Apprentice',
  'Focused',
  'Sharp',
  'Adept',
  'Expert',
  'Master',
  'Grandmaster',
];

/// The player's rank. Rank L starts at 50 * L * (L - 1) XP.
class Rank {
  const Rank(this.level, this.xp);

  factory Rank.fromXp(int xp) {
    var level = 1;
    while (xp >= _floor(level + 1)) {
      level++;
    }
    return Rank(level, xp);
  }

  static int _floor(int level) => 50 * level * (level - 1);

  final int level;
  final int xp;

  String get title => _titles[min((level - 1) ~/ 3, _titles.length - 1)];
  int get into => xp - _floor(level);
  int get span => _floor(level + 1) - _floor(level);
  double get fraction => into / span;
}

/// Longest run of calendar days with at least one session. This ignores the
/// daily goal, so changing the goal never takes an achievement away.
int longestDayRun(Iterable<SessionRecord> all) {
  // UTC dates, so a daylight-saving day still counts as one.
  final days = {
    for (final r in all)
      DateTime.utc(r.timestamp.year, r.timestamp.month, r.timestamp.day),
  }.toList()
    ..sort();
  var best = 0, run = 0;
  DateTime? previous;
  for (final d in days) {
    run = previous != null && d.difference(previous).inDays == 1 ? run + 1 : 1;
    best = max(best, run);
    previous = d;
  }
  return best;
}

class Achievement {
  const Achievement(
    this.id,
    this.title,
    this.description,
    this.target,
    this.progress,
  );

  final String id;
  final String title;
  final String description;
  final int target;
  final int progress;

  bool get unlocked => progress >= target;
  double get fraction => min(1.0, progress / target);
}

List<Achievement> achievementsFor(List<SessionRecord> all) {
  final sessions = all.length;
  // Highest N completed with at least 70% accuracy.
  var bestN = 0;
  var flawless = 0;
  var sharpDual = 0;
  for (final r in all) {
    if (r.accuracy >= 0.70) bestN = max(bestN, r.n);
    if (r.n >= 2 && r.accuracy >= 1) flawless = 1;
    if (r.n >= 2 && r.visualAccuracy >= 0.85 && r.audioAccuracy >= 0.85) {
      sharpDual++;
    }
  }
  final run = longestDayRun(all);
  return [
    Achievement('first', 'First steps', 'Finish a session', 1, sessions),
    Achievement('s10', 'Warming up', 'Finish 10 sessions', 10, sessions),
    Achievement('s50', 'Committed', 'Finish 50 sessions', 50, sessions),
    Achievement('s200', 'Iron mind', 'Finish 200 sessions', 200, sessions),
    Achievement('n3', 'Triple', '70% or better at 3-Back', 3, bestN),
    Achievement('n4', 'Deep memory', '70% or better at 4-Back', 4, bestN),
    Achievement('n5', 'Elite', '70% or better at 5-Back', 5, bestN),
    Achievement('n7', 'Legend', '70% or better at 7-Back', 7, bestN),
    Achievement(
        'flawless', 'Flawless', '100% at 2-Back or higher', 1, flawless),
    Achievement(
      'balance',
      'Two tracks',
      '85% on both streams, 10 times (2-Back+)',
      10,
      sharpDual,
    ),
    Achievement('d3', 'Habit forming', 'Train 3 days in a row', 3, run),
    Achievement('d7', 'Full week', 'Train 7 days in a row', 7, run),
    Achievement('d30', 'Unstoppable', 'Train 30 days in a row', 30, run),
  ];
}

/// What one finished session added.
class SessionRewards {
  const SessionRewards({
    required this.xp,
    required this.before,
    required this.after,
    required this.unlocked,
    required this.personalBest,
  });

  factory SessionRewards.of(SessionRecord record, List<SessionRecord> history) {
    final others = [
      for (final r in history)
        if (r.id != record.id) r,
    ];
    final had = {
      for (final a in achievementsFor(others))
        if (a.unlocked) a.id,
    };
    final sameLevel = others.where((r) => r.n == record.n).toList();
    final xp = xpFor(record);
    final base = totalXp(others);
    return SessionRewards(
      xp: xp,
      before: Rank.fromXp(base),
      after: Rank.fromXp(base + xp),
      unlocked: [
        for (final a in achievementsFor([...others, record]))
          if (a.unlocked && !had.contains(a.id)) a,
      ],
      personalBest: sameLevel.isNotEmpty &&
          sameLevel.every((r) => record.accuracy > r.accuracy),
    );
  }

  final int xp;
  final Rank before;
  final Rank after;
  final List<Achievement> unlocked;
  final bool personalBest;

  bool get rankUp => after.level > before.level;
}
