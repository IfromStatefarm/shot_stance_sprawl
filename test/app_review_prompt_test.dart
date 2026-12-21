import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/drill_summary_screen.dart';
import 'package:shot_stance_sprawl/features/drill/models.dart';
import 'package:shot_stance_sprawl/features/reviews/app_review_prompt.dart';

void main() {
  test('prompts after workout 1, then every 9 workouts after postponing',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final schedule = AppReviewPromptSchedule(preferences);

    expect(await schedule.recordCompletedWorkout('session-1'), isTrue);
    await schedule.postpone();

    for (var workout = 2; workout <= 9; workout += 1) {
      expect(
        await schedule.recordCompletedWorkout('session-$workout'),
        isFalse,
      );
    }
    expect(await schedule.recordCompletedWorkout('session-10'), isTrue);

    await schedule.postpone();
    for (var workout = 11; workout <= 18; workout += 1) {
      expect(
        await schedule.recordCompletedWorkout('session-$workout'),
        isFalse,
      );
    }
    expect(await schedule.recordCompletedWorkout('session-19'), isTrue);
  });

  test('does not count the same completed session twice', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final schedule = AppReviewPromptSchedule(preferences);

    expect(await schedule.recordCompletedWorkout('same-session'), isTrue);
    await schedule.postpone();
    expect(await schedule.recordCompletedWorkout('same-session'), isFalse);
    expect(
      preferences.getInt(AppReviewPromptSchedule.completedWorkoutsKey),
      1,
    );
  });

  testWidgets('Rate requests the native review and stops future prompts',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final requester = _FakeAppReviewRequester();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appReviewRequesterProvider.overrideWithValue(requester),
        ],
        child: const MaterialApp(
          home: DrillSummaryScreen(
            totalTime: Duration(minutes: 3),
            calloutsCompleted: 24,
            configSnapshot: DrillConfig(),
            sessionId: 'rating-test-session',
          ),
        ),
      ),
    );
    for (var attempt = 0;
        attempt < 20 && find.text('Enjoying Snap & Go?').evaluate().isEmpty;
        attempt += 1) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('Enjoying Snap & Go?'), findsOneWidget);
    expect(find.text('Rate'), findsOneWidget);
    expect(find.text('Maybe Later'), findsOneWidget);

    await tester.tap(find.text('Rate'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(requester.requestCount, 1);
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(AppReviewPromptSchedule.reviewRequestedKey),
      isTrue,
    );
  });
}

class _FakeAppReviewRequester implements AppReviewRequester {
  int requestCount = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> requestReview() async {
    requestCount += 1;
  }
}
