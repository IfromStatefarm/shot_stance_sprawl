import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class AppReviewRequester {
  Future<bool> isAvailable();

  Future<void> requestReview();
}

class NativeAppReviewRequester implements AppReviewRequester {
  NativeAppReviewRequester({InAppReview? inAppReview})
      : _inAppReview = inAppReview ?? InAppReview.instance;

  final InAppReview _inAppReview;

  @override
  Future<bool> isAvailable() => _inAppReview.isAvailable();

  @override
  Future<void> requestReview() => _inAppReview.requestReview();
}

final appReviewRequesterProvider = Provider<AppReviewRequester>((ref) {
  return NativeAppReviewRequester();
});

class AppReviewPromptSchedule {
  AppReviewPromptSchedule(this._preferences);

  static const completedWorkoutsKey = 'app_review_completed_workouts_v1';
  static const nextPromptWorkoutKey = 'app_review_next_prompt_workout_v1';
  static const reviewRequestedKey = 'app_review_requested_v1';
  static const lastCountedSessionKey = 'app_review_last_session_v1';

  static const int firstPromptWorkout = 1;
  static const int workoutsBetweenPrompts = 9;

  final SharedPreferences _preferences;

  Future<bool> recordCompletedWorkout(String sessionId) async {
    if (_preferences.getBool(reviewRequestedKey) ?? false) return false;

    var completedWorkouts = _preferences.getInt(completedWorkoutsKey) ?? 0;
    if (_preferences.getString(lastCountedSessionKey) != sessionId) {
      completedWorkouts += 1;
      await Future.wait([
        _preferences.setInt(completedWorkoutsKey, completedWorkouts),
        _preferences.setString(lastCountedSessionKey, sessionId),
      ]);
    }

    final nextPromptWorkout =
        _preferences.getInt(nextPromptWorkoutKey) ?? firstPromptWorkout;
    return completedWorkouts >= nextPromptWorkout;
  }

  Future<void> postpone() async {
    final completedWorkouts = _preferences.getInt(completedWorkoutsKey) ?? 0;
    await _preferences.setInt(
      nextPromptWorkoutKey,
      completedWorkouts + workoutsBetweenPrompts,
    );
  }

  Future<void> markReviewRequested() async {
    await _preferences.setBool(reviewRequestedKey, true);
  }
}
