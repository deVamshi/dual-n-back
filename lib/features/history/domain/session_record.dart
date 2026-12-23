import '../../game/engine/models.dart';
import '../../game/engine/scoring.dart';
import '../../game/engine/session_engine.dart';

/// One trial as stored for the timeline review.
class TimelineEntry {
  const TimelineEntry({
    required this.cell,
    required this.letter,
    required this.position,
    required this.audio,
    this.positionLure = false,
    this.audioLure = false,
  });

  final int cell;
  final int letter;

  /// Null for the first N warm-up trials.
  final Outcome? position;
  final Outcome? audio;
  final bool positionLure;
  final bool audioLure;

  bool get hasError => [
        position,
        audio,
      ].any((o) => o == Outcome.miss || o == Outcome.falseAlarm);

  List<int> toList() => [
        cell,
        letter,
        position?.index ?? -1,
        audio?.index ?? -1,
        positionLure ? 1 : 0,
        audioLure ? 1 : 0,
      ];

  static TimelineEntry fromList(List<dynamic> v) {
    Outcome? outcome(dynamic i) => (i as int) < 0 ? null : Outcome.values[i];
    return TimelineEntry(
      cell: v[0] as int,
      letter: v[1] as int,
      position: outcome(v[2]),
      audio: outcome(v[3]),
      positionLure: v[4] == 1,
      audioLure: v[5] == 1,
    );
  }
}

class SessionRecord {
  const SessionRecord({
    required this.timestamp,
    required this.n,
    required this.nextN,
    required this.visual,
    required this.audio,
    required this.trialCount,
    required this.trialMs,
    required this.stimulusMs,
    required this.lureLevel,
    required this.nineCells,
    required this.durationSeconds,
    this.timeline = const [],
  });

  factory SessionRecord.fromEngine(
    SessionEngine engine, {
    required DateTime timestamp,
    required int trialMs,
    required int stimulusMs,
    int? nextN,
  }) {
    final config = engine.config;
    return SessionRecord(
      timestamp: timestamp,
      n: config.n,
      nextN: nextN ?? config.n,
      visual: engine.score(StimulusStream.position),
      audio: engine.score(StimulusStream.audio),
      trialCount: config.totalTrials,
      trialMs: trialMs,
      stimulusMs: stimulusMs,
      lureLevel: config.lureLevel,
      nineCells: config.nineCells,
      durationSeconds: (config.totalTrials * trialMs / 1000).round(),
      timeline: [
        for (var i = 0; i < engine.trials.length; i++)
          TimelineEntry(
            cell: engine.trials[i].cell,
            letter: engine.trials[i].letter,
            position: engine.isScoreable(i)
                ? engine.outcome(i, StimulusStream.position)
                : null,
            audio: engine.isScoreable(i)
                ? engine.outcome(i, StimulusStream.audio)
                : null,
            positionLure: engine.trials[i].positionLure,
            audioLure: engine.trials[i].audioLure,
          ),
      ],
    );
  }

  final DateTime timestamp;
  final int n;

  /// Level chosen after this session.
  final int nextN;
  final StreamScore visual;
  final StreamScore audio;
  final int trialCount;
  final int trialMs;
  final int stimulusMs;
  final LureLevel lureLevel;
  final bool nineCells;
  final int durationSeconds;
  final List<TimelineEntry> timeline;

  String get id => timestamp.microsecondsSinceEpoch.toString();
  double get visualAccuracy => visual.accuracy;
  double get audioAccuracy => audio.accuracy;
  double get accuracy => (visual + audio).accuracy;

  /// Mean of the two streams' d'.
  double get dPrime => (visual.dPrime + audio.dPrime) / 2;

  SessionRecord withNextN(int value) =>
      SessionRecord.fromMap(toMap()..['nextN'] = value);

  Map<String, dynamic> toMap() => {
        'timestamp': timestamp.toIso8601String(),
        'n': n,
        'nextN': nextN,
        'visual': visual.toList(),
        'audio': audio.toList(),
        // Derived values, included so that exports are self-contained.
        'visualAccuracy': visualAccuracy,
        'audioAccuracy': audioAccuracy,
        'accuracy': accuracy,
        'dPrime': dPrime,
        'trialCount': trialCount,
        'trialMs': trialMs,
        'stimulusMs': stimulusMs,
        'lureLevel': lureLevel.name,
        'lureRate': lureLevel.rate,
        'nineCells': nineCells,
        'durationSeconds': durationSeconds,
        'timeline': [for (final t in timeline) t.toList()],
      };

  factory SessionRecord.fromMap(Map<dynamic, dynamic> m) => SessionRecord(
        timestamp: DateTime.parse(m['timestamp'] as String),
        n: m['n'] as int,
        nextN: m['nextN'] as int,
        visual: StreamScore.fromList(m['visual'] as List),
        audio: StreamScore.fromList(m['audio'] as List),
        trialCount: m['trialCount'] as int,
        trialMs: m['trialMs'] as int,
        stimulusMs: m['stimulusMs'] as int,
        lureLevel: LureLevel.values.byName(m['lureLevel'] as String),
        nineCells: m['nineCells'] as bool,
        durationSeconds: m['durationSeconds'] as int,
        timeline: [
          for (final t in (m['timeline'] as List? ?? const []))
            TimelineEntry.fromList(t as List),
        ],
      );
}
