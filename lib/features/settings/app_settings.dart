import '../game/engine/adaptive.dart';
import '../game/engine/models.dart';

enum FeedbackMode { immediate, endOfTrial, hidden }

enum ThemeChoice { dark, light, system }

enum GoalType { sessions, minutes }

/// Every user-configurable value. Pure Dart so it can be unit tested.
class AppSettings {
  const AppSettings({
    this.masterMute = false,
    this.letterVolume = 1.0,
    this.clickSound = true,
    this.feedbackSound = false,
    this.hapticPress = true,
    this.hapticError = false,
    this.feedbackMode = FeedbackMode.immediate,
    this.animations = true,
    this.level = 2,
    this.trialMs = 3000,
    this.stimulusMs = 500,
    this.customTrials = 0,
    this.lureLevel = LureLevel.medium,
    this.adaptiveMode = AdaptiveMode.auto,
    this.upPercent = 80,
    this.downPercent = 50,
    this.swapButtons = false,
    this.nineCells = false,
    this.showFixation = true,
    this.theme = ThemeChoice.dark,
    this.reminderEnabled = false,
    this.reminderMinutes = 19 * 60,
    this.goalType = GoalType.sessions,
    this.goalSessions = 10,
    this.goalMinutes = 20,
    this.tutorialSeen = false,
    this.accent = 0,
    this.showCombo = true,
    this.celebrations = true,
  });

  final bool masterMute;
  final double letterVolume;
  final bool clickSound;
  final bool feedbackSound;
  final bool hapticPress;
  final bool hapticError;
  final FeedbackMode feedbackMode;
  final bool animations;

  /// The N used for the next session.
  final int level;
  final int trialMs;
  final int stimulusMs;

  /// 0 means the standard 20 + N.
  final int customTrials;
  final LureLevel lureLevel;
  final AdaptiveMode adaptiveMode;
  final int upPercent;
  final int downPercent;
  final bool swapButtons;
  final bool nineCells;
  final bool showFixation;
  final ThemeChoice theme;
  final bool reminderEnabled;

  /// Minutes after local midnight.
  final int reminderMinutes;
  final GoalType goalType;
  final int goalSessions;
  final int goalMinutes;
  final bool tutorialSeen;

  /// Index into the accent colour list.
  final int accent;

  /// In-game count of correct matches in a row.
  final bool showCombo;

  /// Confetti and fanfare after a good session.
  final bool celebrations;

  int get goalTarget =>
      goalType == GoalType.sessions ? goalSessions : goalMinutes;

  SessionConfig get sessionConfig => SessionConfig.standard(
        level,
        customTrials: customTrials == 0 ? null : customTrials,
        lureLevel: lureLevel,
        nineCells: nineCells,
      );

  Map<String, dynamic> toMap() => {
        'masterMute': masterMute,
        'letterVolume': letterVolume,
        'clickSound': clickSound,
        'feedbackSound': feedbackSound,
        'hapticPress': hapticPress,
        'hapticError': hapticError,
        'feedbackMode': feedbackMode.name,
        'animations': animations,
        'level': level,
        'trialMs': trialMs,
        'stimulusMs': stimulusMs,
        'customTrials': customTrials,
        'lureLevel': lureLevel.name,
        'adaptiveMode': adaptiveMode.name,
        'upPercent': upPercent,
        'downPercent': downPercent,
        'swapButtons': swapButtons,
        'nineCells': nineCells,
        'showFixation': showFixation,
        'theme': theme.name,
        'reminderEnabled': reminderEnabled,
        'reminderMinutes': reminderMinutes,
        'goalType': goalType.name,
        'goalSessions': goalSessions,
        'goalMinutes': goalMinutes,
        'tutorialSeen': tutorialSeen,
        'accent': accent,
        'showCombo': showCombo,
        'celebrations': celebrations,
      };

  /// Missing or unreadable values fall back to the defaults.
  factory AppSettings.fromMap(Map<dynamic, dynamic> m) {
    const d = AppSettings();
    T read<T>(String key, T fallback) {
      final v = m[key];
      return v is T ? v : fallback;
    }

    E pick<E extends Enum>(List<E> values, String key, E fallback) =>
        values.firstWhere((e) => e.name == m[key], orElse: () => fallback);

    return AppSettings(
      masterMute: read('masterMute', d.masterMute),
      letterVolume: read<num>(
        'letterVolume',
        d.letterVolume,
      ).toDouble().clamp(0.0, 1.0),
      clickSound: read('clickSound', d.clickSound),
      feedbackSound: read('feedbackSound', d.feedbackSound),
      hapticPress: read('hapticPress', d.hapticPress),
      hapticError: read('hapticError', d.hapticError),
      feedbackMode: pick(FeedbackMode.values, 'feedbackMode', d.feedbackMode),
      animations: read('animations', d.animations),
      level: read('level', d.level).clamp(kMinN, kMaxN),
      trialMs: read('trialMs', d.trialMs).clamp(1500, 4000),
      stimulusMs: read('stimulusMs', d.stimulusMs).clamp(300, 1000),
      customTrials: read('customTrials', d.customTrials),
      lureLevel: pick(LureLevel.values, 'lureLevel', d.lureLevel),
      adaptiveMode: pick(AdaptiveMode.values, 'adaptiveMode', d.adaptiveMode),
      upPercent: read('upPercent', d.upPercent),
      downPercent: read('downPercent', d.downPercent),
      swapButtons: read('swapButtons', d.swapButtons),
      nineCells: read('nineCells', d.nineCells),
      showFixation: read('showFixation', d.showFixation),
      theme: pick(ThemeChoice.values, 'theme', d.theme),
      reminderEnabled: read('reminderEnabled', d.reminderEnabled),
      reminderMinutes: read('reminderMinutes', d.reminderMinutes),
      goalType: pick(GoalType.values, 'goalType', d.goalType),
      goalSessions: read('goalSessions', d.goalSessions),
      goalMinutes: read('goalMinutes', d.goalMinutes),
      tutorialSeen: read('tutorialSeen', d.tutorialSeen),
      accent: read('accent', d.accent).clamp(0, 4),
      showCombo: read('showCombo', d.showCombo),
      celebrations: read('celebrations', d.celebrations),
    );
  }

  AppSettings copyWith({
    bool? masterMute,
    double? letterVolume,
    bool? clickSound,
    bool? feedbackSound,
    bool? hapticPress,
    bool? hapticError,
    FeedbackMode? feedbackMode,
    bool? animations,
    int? level,
    int? trialMs,
    int? stimulusMs,
    int? customTrials,
    LureLevel? lureLevel,
    AdaptiveMode? adaptiveMode,
    int? upPercent,
    int? downPercent,
    bool? swapButtons,
    bool? nineCells,
    bool? showFixation,
    ThemeChoice? theme,
    bool? reminderEnabled,
    int? reminderMinutes,
    GoalType? goalType,
    int? goalSessions,
    int? goalMinutes,
    bool? tutorialSeen,
    int? accent,
    bool? showCombo,
    bool? celebrations,
  }) =>
      AppSettings(
        masterMute: masterMute ?? this.masterMute,
        letterVolume: letterVolume ?? this.letterVolume,
        clickSound: clickSound ?? this.clickSound,
        feedbackSound: feedbackSound ?? this.feedbackSound,
        hapticPress: hapticPress ?? this.hapticPress,
        hapticError: hapticError ?? this.hapticError,
        feedbackMode: feedbackMode ?? this.feedbackMode,
        animations: animations ?? this.animations,
        level: level ?? this.level,
        trialMs: trialMs ?? this.trialMs,
        stimulusMs: stimulusMs ?? this.stimulusMs,
        customTrials: customTrials ?? this.customTrials,
        lureLevel: lureLevel ?? this.lureLevel,
        adaptiveMode: adaptiveMode ?? this.adaptiveMode,
        upPercent: upPercent ?? this.upPercent,
        downPercent: downPercent ?? this.downPercent,
        swapButtons: swapButtons ?? this.swapButtons,
        nineCells: nineCells ?? this.nineCells,
        showFixation: showFixation ?? this.showFixation,
        theme: theme ?? this.theme,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderMinutes: reminderMinutes ?? this.reminderMinutes,
        goalType: goalType ?? this.goalType,
        goalSessions: goalSessions ?? this.goalSessions,
        goalMinutes: goalMinutes ?? this.goalMinutes,
        tutorialSeen: tutorialSeen ?? this.tutorialSeen,
        accent: accent ?? this.accent,
        showCombo: showCombo ?? this.showCombo,
        celebrations: celebrations ?? this.celebrations,
      );
}
