import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/features/account/account.dart';
import 'package:shot_stance_sprawl/features/compliance/compliance.dart';
import 'package:shot_stance_sprawl/features/drill/drill.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/training_dashboard.dart';
import 'package:shot_stance_sprawl/features/social/presentation/social_activity_view.dart';
import 'package:shot_stance_sprawl/features/social/social_models.dart';
import 'package:shot_stance_sprawl/features/social/social_providers.dart';
import 'package:shot_stance_sprawl/features/social/workout_snapshot.dart';
import 'package:shot_stance_sprawl/home_screen.dart';
import 'package:shot_stance_sprawl/settings_screen.dart';

void main() {
  const snapshot = WorkoutSnapshot(
    titleEn: 'Chain Wrestling',
    titleEs: 'Lucha encadenada',
    sourceType: WorkoutSnapshotSourceType.preset,
    durationSeconds: 180,
    difficulty: 6,
    minIntervalSeconds: 2,
    maxIntervalSeconds: 4,
    enabledCalloutIds: ['shot', 'sprawl'],
    timedCalloutDurations: {},
  );

  WorkoutShare share({
    required String id,
    required String sender,
    required String recipient,
    required WorkoutShareStatus status,
  }) {
    return WorkoutShare(
      id: id,
      senderUid: sender,
      recipientUid: recipient,
      workoutSourceKey: 'preset:chain',
      workoutSnapshot: snapshot,
      status: status,
      sentAt: DateTime(2026, 10, 9, 12),
      completedAt: status == WorkoutShareStatus.completed
          ? DateTime(2026, 10, 9, 13)
          : null,
    );
  }

  testWidgets('bottom navigation uses Social and settings opens from the gear',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AgeEligibilityStorage.preferenceKey: AgeEligibility.under13.name,
    });
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final navigation = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigation.selectedIndex, 2);
    expect(
      navigation.destinations
          .cast<NavigationDestination>()
          .map((destination) => destination.label),
      ['Progress', 'Train', 'Home', 'Review', 'Social'],
    );
    expect(find.byType(TrainingDashboard), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Progress'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TrainingProgressView), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TrainingDashboard), findsOneWidget);

    expect(find.text('Social'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets(
      'train mission button applies the preset and disables free recording',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AgeEligibilityStorage.preferenceKey: AgeEligibility.under13.name,
    });
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Train'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start Mission'), findsOneWidget);
    expect(find.text('40 presets'), findsNothing);
    expect(find.text('Move toggles'), findsNothing);
    expect(find.text('Options'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    final mission = container.read(dailyMissionProvider);
    container.read(drillConfigProvider.notifier).setVideoEnabled(true);

    await tester.tap(find.byKey(const Key('train-daily-mission-start')));

    final config = container.read(drillConfigProvider);
    expect(config.activeWorkoutPresetId, mission.id);
    expect(config.totalDurationSeconds, mission.recommendedDurationSeconds);
    expect(config.enabledCalloutIds, mission.calloutIds.toSet());
    expect(config.videoEnabled, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('social tab separates all four workout activity states',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      AgeEligibilityStorage.preferenceKey: AgeEligibility.thirteenOrOlder.name,
    });
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final received = [
      share(
        id: 'received',
        sender: 'friend-a',
        recipient: 'me',
        status: WorkoutShareStatus.sent,
      ),
      share(
        id: 'completed-by-me',
        sender: 'friend-a',
        recipient: 'me',
        status: WorkoutShareStatus.completed,
      ),
    ];
    final sent = [
      share(
        id: 'sent',
        sender: 'me',
        recipient: 'friend-b',
        status: WorkoutShareStatus.accepted,
      ),
      share(
        id: 'completed-by-friend',
        sender: 'me',
        recipient: 'friend-b',
        status: WorkoutShareStatus.completed,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountIdentityProvider.overrideWith(
            (ref) => Stream.value(
              const AccountIdentity(uid: 'me', isAnonymous: false),
            ),
          ),
          workoutInboxProvider.overrideWith((ref) => Stream.value(received)),
          sentWorkoutSharesProvider.overrideWith(
            (ref) => Stream.value(sent),
          ),
          socialStatsProvider.overrideWith(
            (ref) => Stream.value(
              const SocialStats(
                uid: 'me',
                friendWorkoutStreak: 4,
                socialProgressPoints: 65,
                totalCompletedFriendWorkouts: 9,
              ),
            ),
          ),
          socialActivityProfilesProvider.overrideWith(
            (ref) async => const {
              'friend-a': SocialUserProfile(
                uid: 'friend-a',
                displayName: 'Alex',
              ),
              'friend-b': SocialUserProfile(
                uid: 'friend-b',
                displayName: 'Jordan',
              ),
            },
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SocialActivityView(isEs: false)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Received'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Friend done'), findsOneWidget);
    expect(find.text('Your crew needs you'), findsOneWidget);
    expect(find.text('DAILY CREW QUEST'), findsNothing);
    expect(find.text('LEVEL 1'), findsNothing);
    expect(find.text('GO!'), findsNothing);
    expect(find.text('OPEN CHALLENGE'), findsOneWidget);
    expect(find.byKey(const Key('social-momentum-progress')), findsOneWidget);
    expect(find.byKey(const Key('social-hero-primary-action')), findsOneWidget);
    expect(find.text('65'), findsOneWidget);
    expect(find.byKey(const Key('social-card-received')), findsOneWidget);

    await tester.tap(find.text('Sent'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('social-card-sent')), findsOneWidget);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('social-card-completed-by-me')), findsOneWidget);

    await tester.tap(find.text('Friend done'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('social-card-completed-by-friend')),
      findsOneWidget,
    );
  });
}
