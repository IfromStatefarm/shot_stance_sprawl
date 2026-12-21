import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/features/badges/badge_engine.dart';
import 'package:shot_stance_sprawl/features/drill/application/callout_scheduler.dart';
import 'package:shot_stance_sprawl/features/drill/data/drill_settings_repository.dart';
import 'package:shot_stance_sprawl/features/drill/providers.dart';
import 'package:shot_stance_sprawl/features/social/daily_mission_share.dart';
import 'package:shot_stance_sprawl/features/social/workout_snapshot.dart';

void main() {
  test('difficulty ranges and full-pair matching distinguish every level', () {
    expect(DrillDifficulty.easy.intervalRange, (2.0, 5.0));
    expect(DrillDifficulty.medium.intervalRange, (2.0, 4.0));
    expect(DrillDifficulty.hard.intervalRange, (1.5, 3.0));
    expect(DrillDifficulty.danGable.intervalRange, (1.5, 1.5));
    for (final difficulty in DrillDifficulty.values) {
      expect(
          DrillDifficulty.forIntervals(
              difficulty.minSeconds, difficulty.maxSeconds),
          difficulty);
    }
    expect(DrillDifficulty.forIntervals(2, 3.5), isNull);
  });

  test('random gaps stay within each level and Gable always waits 1.5 seconds',
      () {
    final scheduler = CalloutScheduler();
    for (final difficulty in DrillDifficulty.values) {
      final config = DrillConfig(
        minIntervalSeconds: difficulty.minSeconds,
        maxIntervalSeconds: difficulty.maxSeconds,
      );
      final delays =
          List.generate(100, (_) => scheduler.nextCalloutDelay(config));
      expect(
          delays,
          everyElement(
              inInclusiveRange(difficulty.minSeconds, difficulty.maxSeconds)));
      if (difficulty == DrillDifficulty.danGable) {
        expect(delays.toSet(), {1.5});
      } else {
        expect(delays.toSet().length, greaterThan(1));
      }
    }
  });

  test('saved standard difficulties migrate and custom ranges stay intact',
      () async {
    SharedPreferences.setMockInitialValues({});
    final repository =
        DrillConfigRepository(await SharedPreferences.getInstance());
    for (final (oldRange, newRange) in [
      ((3.0, 5.0), (2.0, 5.0)),
      ((2.0, 4.0), (2.0, 4.0)),
      ((1.0, 2.0), (1.5, 3.0)),
      ((0.5, 1.5), (1.5, 1.5)),
      ((2.25, 6.0), (2.25, 6.0)),
    ]) {
      await repository.saveConfig(DrillConfig(
        minIntervalSeconds: oldRange.$1,
        maxIntervalSeconds: oldRange.$2,
        enabledCalloutIds: const {'shot'},
      ));
      final loaded = repository.loadConfig()!;
      expect((loaded.minIntervalSeconds, loaded.maxIntervalSeconds), newRange);
      expect(loaded.enabledCalloutIds, {'shot'});
    }
  });

  test('presets and shared daily missions use the same difficulty ranges', () {
    for (final preset in [...allWorkoutPresets, ...overtimeWorkoutPresets]) {
      final expected = DrillDifficulty.forScore(preset.recommendedDifficulty);
      for (final snapshot in [
        workoutSnapshotForDailyMission(preset),
        WorkoutSnapshot.fromPreset(preset),
      ]) {
        expect((
          snapshot.minIntervalSeconds,
          snapshot.maxIntervalSeconds
        ), expected.intervalRange, reason: preset.id);
      }
    }
  });

  test('badge scores retain the selected difficulty with the new ranges', () {
    for (final (difficulty, score) in [
      (DrillDifficulty.easy, 3),
      (DrillDifficulty.medium, 5),
      (DrillDifficulty.hard, 8),
      (DrillDifficulty.danGable, 10),
    ]) {
      expect(
          BadgeEngine.difficultyScoreFor(
            minIntervalSeconds: difficulty.minSeconds,
            maxIntervalSeconds: difficulty.maxSeconds,
          ),
          score);
    }
  });
}
