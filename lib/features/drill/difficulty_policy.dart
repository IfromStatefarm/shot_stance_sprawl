import 'difficulty.dart';
import 'models.dart';

abstract final class DifficultyPolicy {
  static DrillDifficulty availableDifficulty(
    DrillDifficulty requested, {
    required bool isPro,
  }) =>
      !isPro && requested == DrillDifficulty.danGable
          ? DrillDifficulty.hard
          : requested;

  static DrillConfig effectiveConfig({
    required DrillConfig config,
    required bool isPro,
  }) {
    if (isPro ||
        config.maxIntervalSeconds > DrillDifficulty.danGable.maxSeconds) {
      return config;
    }
    return config.copyWith(
      minIntervalSeconds: DrillDifficulty.hard.minSeconds,
      maxIntervalSeconds: DrillDifficulty.hard.maxSeconds,
    );
  }
}
