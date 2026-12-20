import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/drill_summary_screen.dart';
import 'package:shot_stance_sprawl/features/badges/badges.dart';
import 'package:shot_stance_sprawl/features/badges/data/badge_progress_repository.dart';
import 'package:shot_stance_sprawl/features/drill/models.dart';
import 'package:shot_stance_sprawl/features/reviews/app_review_prompt.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('share workout and back home actions sit side by side',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AppReviewPromptSchedule.reviewRequestedKey: true,
    });
    const size = Size(320, 700);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              disableAnimations: true,
            ),
            child: DrillSummaryScreen(
              totalTime: Duration(minutes: 3),
              calloutsCompleted: 24,
              configSnapshot: DrillConfig(),
              sessionId: 'summary-layout-test',
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final share = find.byKey(const Key('share-workout-button'));
    final home = find.byKey(const Key('back-home-button'));
    expect(
        find.byKey(const Key('summary-primary-actions-row')), findsOneWidget);
    expect(share, findsOneWidget);
    expect(home, findsOneWidget);
    expect(
      find.text('3 minutes. Difficulty 9. One more period.'),
      findsNothing,
    );

    final shareRect = tester.getRect(share);
    final homeRect = tester.getRect(home);
    expect(shareRect.center.dy, closeTo(homeRect.center.dy, 0.01));
    expect(shareRect.right, lessThan(homeRect.left));
    expect(tester.takeException(), isNull);
  });

  testWidgets('newly unlocked badge tile fits at narrow phone widths',
      (tester) async {
    const size = Size(320, 700);
    final progress = BadgeProgressState(
      progressById: {
        'streak_back_tomorrow': BadgeProgress(
          id: 'streak_back_tomorrow',
          currentProgress: 2,
          unlockedAt: DateTime(2026, 10, 10),
        ),
      },
      lastWorkoutResult: const BadgeWorkoutResult(
        newlyUnlockedBadgeIds: ['streak_back_tomorrow'],
        estimatedRepsEarned: 7,
        currentStreak: 2,
      ),
    );
    SharedPreferences.setMockInitialValues({
      BadgeProgressRepository.keyBadgeProgress: progress.toJson(),
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              disableAnimations: true,
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: WorkoutBadgeSummary(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Back Tomorrow'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
