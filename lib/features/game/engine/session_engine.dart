import 'models.dart';
import 'scoring.dart';

/// Holds one block of trials and what the player pressed.
class SessionEngine {
  SessionEngine(this.config, this.trials)
      : positionPresses = List<bool>.filled(trials.length, false),
        audioPresses = List<bool>.filled(trials.length, false);

  final SessionConfig config;
  final List<Trial> trials;
  final List<bool> positionPresses;
  final List<bool> audioPresses;

  bool isScoreable(int index) => index >= config.n;

  bool pressed(int index, StimulusStream stream) =>
      stream == StimulusStream.position
          ? positionPresses[index]
          : audioPresses[index];

  bool isMatch(int index, StimulusStream stream) =>
      stream == StimulusStream.position
          ? trials[index].positionMatch
          : trials[index].audioMatch;

  /// Records a press. Returns whether it was correct, or null if it was
  /// ignored (warm-up trial or already pressed).
  bool? press(int index, StimulusStream stream) {
    if (!isScoreable(index) || pressed(index, stream)) return null;
    (stream == StimulusStream.position
        ? positionPresses
        : audioPresses)[index] = true;
    return isMatch(index, stream);
  }

  void clearTrial(int index) {
    positionPresses[index] = false;
    audioPresses[index] = false;
  }

  Outcome outcome(int index, StimulusStream stream) => classify(
        isMatch: isMatch(index, stream),
        pressed: pressed(index, stream),
      );

  StreamScore score(StimulusStream stream) => StreamScore.fromOutcomes([
        for (var i = config.n; i < trials.length; i++) outcome(i, stream),
      ]);
}
