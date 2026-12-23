/// Pure Dart. Nothing in `engine/` imports Flutter.
library;

const List<String> kLetters = ['C', 'H', 'K', 'L', 'Q', 'R', 'S', 'T'];
const int kMinN = 1;
const int kMaxN = 10;
const int kCentreCell = 4;

enum StimulusStream { position, audio }

enum LureLevel {
  off(0),
  low(0.10),
  medium(0.20),
  high(0.30);

  const LureLevel(this.rate);

  /// Share of non-match trials that are turned into N-1 / N+1 lures.
  final double rate;
}

enum Outcome { hit, miss, falseAlarm, correctRejection }

class Trial {
  const Trial({
    required this.cell,
    required this.letter,
    this.positionMatch = false,
    this.audioMatch = false,
    this.positionLure = false,
    this.audioLure = false,
  });

  /// Index 0..8 in the 3x3 grid, row by row.
  final int cell;

  /// Index into [kLetters].
  final int letter;

  final bool positionMatch;
  final bool audioMatch;
  final bool positionLure;
  final bool audioLure;
}

class SessionConfig {
  const SessionConfig({
    required this.n,
    required this.totalTrials,
    this.lureLevel = LureLevel.medium,
    this.nineCells = false,
  });

  /// The standard block is 20 + N trials.
  factory SessionConfig.standard(
    int n, {
    int? customTrials,
    LureLevel lureLevel = LureLevel.medium,
    bool nineCells = false,
  }) {
    final total = customTrials ?? 20 + n;
    return SessionConfig(
      n: n,
      // Always leave at least 10 scoreable trials.
      totalTrials: total < n + 10 ? n + 10 : total,
      lureLevel: lureLevel,
      nineCells: nineCells,
    );
  }

  final int n;
  final int totalTrials;
  final LureLevel lureLevel;
  final bool nineCells;

  int get scoreableTrials => totalTrials - n;

  List<int> get activeCells => [
        for (var i = 0; i < 9; i++)
          if (nineCells || i != kCentreCell) i,
      ];
}
