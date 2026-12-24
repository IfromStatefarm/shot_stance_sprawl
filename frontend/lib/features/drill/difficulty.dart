/// The pause after a callout finishes playing, before the next callout starts.
enum DrillDifficulty {
  easy('Easy', 2, 5),
  medium('Medium', 2, 4),
  hard('Hard', 1.5, 3),
  danGable('Dan Gable', 1.5, 1.5);

  final String label;
  final double minSeconds;
  final double maxSeconds;

  const DrillDifficulty(this.label, this.minSeconds, this.maxSeconds);

  String get modeLabel => '$label mode';

  (double, double) get intervalRange => (minSeconds, maxSeconds);

  static DrillDifficulty forScore(int score) {
    if (score <= 3) return easy;
    if (score <= 6) return medium;
    if (score <= 8) return hard;
    return danGable;
  }

  static DrillDifficulty? forIntervals(double minSeconds, double maxSeconds) {
    for (final difficulty in values) {
      if ((minSeconds - difficulty.minSeconds).abs() < 0.001 &&
          (maxSeconds - difficulty.maxSeconds).abs() < 0.001) {
        return difficulty;
      }
    }
    return null;
  }
}
