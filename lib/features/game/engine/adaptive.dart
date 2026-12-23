import 'models.dart';

enum AdaptiveMode { auto, confirm, manual }

class LevelDecision {
  const LevelDecision(this.from, this.to, {this.needsConfirmation = false});

  final int from;
  final int to;
  final bool needsConfirmation;

  bool get isUp => to > from;
  bool get isDown => to < from;
}

LevelDecision decideLevel({
  required int n,
  required double accuracy,
  required AdaptiveMode mode,
  required int upPercent,
  required int downPercent,
}) {
  if (mode == AdaptiveMode.manual) return LevelDecision(n, n);
  // Compare with a small tolerance so that exactly 80% counts as 80%.
  final percent = accuracy * 100;
  if (percent >= upPercent - 1e-9 && n < kMaxN) {
    return LevelDecision(
      n,
      n + 1,
      needsConfirmation: mode == AdaptiveMode.confirm,
    );
  }
  if (percent <= downPercent + 1e-9 && n > kMinN) {
    return LevelDecision(n, n - 1);
  }
  return LevelDecision(n, n);
}
