import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/features/badges/presentation/badge_widgets.dart';
import 'package:shot_stance_sprawl/features/drill/models.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/training_dashboard.dart';
import 'package:shot_stance_sprawl/features/drill/workout_presets.dart';
import 'package:shot_stance_sprawl/features/recordings/saved_recordings_provider.dart';
import 'package:shot_stance_sprawl/features/social/social_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('progress training CTA reflects streak state and rotates phrases', () {
    final days = List.generate(
      4,
      (index) => DateTime(2026, 1, 1).add(Duration(days: index)),
    );

    expect(
      progressTrainingCtaLabel(
        streak: 3,
        completedWorkoutToday: false,
        isEs: false,
        now: days.first,
      ),
      'KEEP THE STREAK ALIVE',
    );
    expect(
      days
          .map(
            (day) => progressTrainingCtaLabel(
              streak: 0,
              completedWorkoutToday: false,
              isEs: false,
              now: day,
            ),
          )
          .toSet(),
      {
        'START YOUR JOURNEY',
        'BUILD YOUR FIRST STREAK',
        'TAKE THE FIRST STEP',
        'BEGIN THE GRIND',
      },
    );
    expect(
      days
          .map(
            (day) => progressTrainingCtaLabel(
              streak: 1,
              completedWorkoutToday: true,
              isEs: false,
              now: day,
            ),
          )
          .toSet(),
      {
        'ANOTHER ROUND?',
        'RUN IT BACK',
        'STACK ANOTHER WORKOUT',
        'KEEP THE MOMENTUM GOING',
      },
    );
  });

  testWidgets('home season card reveals its content and goal progress',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {TrainingProgress.dateKey(today): 25},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialProfileProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: TrainingDashboard(
              progress: progress,
              isEs: false,
              missionLoading: false,
              onStartMission: () {},
              dailyMission: const WorkoutPreset(
                id: 'season_animation_test',
                titleEn: 'Daily workout',
                titleEs: 'Entrenamiento diario',
                category: WorkoutPresetCategory.quick,
                calloutIds: ['shot'],
                minMinutes: 5,
                maxMinutes: 5,
                minDifficulty: 1,
                maxDifficulty: 1,
                purposeEn: 'Practice your moves',
                purposeEs: 'Practica tus movimientos',
              ),
              onBrowseWorkouts: () {},
              onCustomizeDrill: () {},
            ),
          ),
        ),
      ),
    );

    final card = find.byKey(const Key('home-season-countdown-card'));
    final progressBar = find.byKey(const Key('home-season-goal-progress'));
    final indicator = find.descendant(
      of: progressBar,
      matching: find.byType(LinearProgressIndicator),
    );
    expect(card, findsOneWidget);
    expect(progressBar, findsOneWidget);
    expect(tester.widget<FadeTransition>(card).opacity.value, 0);
    expect(tester.widget<LinearProgressIndicator>(indicator).value, 0);

    await tester.pump(const Duration(milliseconds: 200));
    final revealValue = tester.widget<FadeTransition>(card).opacity.value;
    expect(revealValue, greaterThan(0));
    expect(revealValue, lessThan(1));

    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(card).opacity.value, 1);
    expect(
      tester.widget<LinearProgressIndicator>(indicator).value,
      closeTo(0.5, 0.001),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress screen lays out at narrow widths and larger text',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {TrainingProgress.dateKey(today): 17},
    );

    for (final (size, scale, isEs) in [
      (const Size(390, 844), 1.0, false),
      (const Size(320, 640), 1.0, false),
      (const Size(320, 640), 2.0, false),
      (const Size(320, 640), 2.0, true),
      (const Size(320, 640), 3.0, false),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: TrainingProgressView(
                  progress: progress,
                  isEs: isEs,
                  onStartTraining: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final scrollable =
          tester.state<ScrollableState>(find.byType(Scrollable).first);
      while (scrollable.position.pixels < scrollable.position.maxScrollExtent) {
        scrollable.position.jumpTo(
          (scrollable.position.pixels + 300)
              .clamp(0, scrollable.position.maxScrollExtent),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull,
            reason: 'size: $size, scale: $scale, Spanish: $isEs');
      }
    }
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  testWidgets('weekly streak tracker animates toward seven active days',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final today = DateTime.now();
    final monday = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: today.weekday - 1));
    final progress = TrainingProgress(
      repsByDate: {
        for (var day = 0; day < 3; day++)
          TrainingProgress.dateKey(monday.add(Duration(days: day))): 10,
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: TrainingProgressView(
              progress: progress,
              isEs: false,
              onStartTraining: () {},
            ),
          ),
        ),
      ),
    );

    final tracker = find.byKey(const Key('weekly-streak-progress'));
    expect(tracker, findsOneWidget);
    expect(tester.widget<WorkoutProgressBar>(tracker).value,
        closeTo(3 / 7, 0.001));

    final indicator = find.descendant(
      of: tracker,
      matching: find.byType(LinearProgressIndicator),
    );
    expect(tester.widget<LinearProgressIndicator>(indicator).value, 0);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 500));
    final animatedValue =
        tester.widget<LinearProgressIndicator>(indicator).value ?? 0;
    expect(animatedValue, greaterThan(0));
    expect(animatedValue, lessThan(3 / 7));

    await tester.pumpAndSettle();
    expect(
      tester.widget<LinearProgressIndicator>(indicator).value,
      closeTo(3 / 7, 0.001),
    );
  });

  testWidgets('weekly stats count up and grow the daily bars', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const size = Size(400, 4000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {
        TrainingProgress.dateKey(today): 5,
        TrainingProgress.dateKey(today.subtract(const Duration(days: 1))): 4,
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: TrainingProgressView(
              progress: progress,
              isEs: false,
              onStartTraining: () {},
            ),
          ),
        ),
      ),
    );

    final totalValue = find.byKey(const Key('weekly-total-value'));
    final activeDaysValue = find.byKey(
      const Key('weekly-active-days-value'),
    );
    final todayBar = find.byKey(const ValueKey('weekly-bar-fill-6'));

    expect(find.byKey(const Key('weekly-stats-animation')), findsOneWidget);
    expect(tester.widget<Text>(totalValue).data, '0');
    expect(tester.widget<Text>(activeDaysValue).data, '0/7');
    expect(tester.getSize(todayBar).height, 4);

    await tester.pump(const Duration(milliseconds: 350));
    final midTotal = int.parse(tester.widget<Text>(totalValue).data!);
    expect(midTotal, greaterThan(0));
    expect(midTotal, lessThan(9));

    await tester.pump(const Duration(milliseconds: 650));
    expect(tester.getSize(todayBar).height, greaterThan(4));

    await tester.pumpAndSettle();
    expect(tester.widget<Text>(totalValue).data, '9');
    expect(tester.widget<Text>(activeDaysValue).data, '2/7');
    expect(
      tester
          .widget<Text>(
            find.byKey(const Key('weekly-best-day-value')),
          )
          .data,
      '5',
    );
    expect(tester.getSize(todayBar).height, closeTo(72, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('season stats shows reconciled workouts as the header hero',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'badge_progress_v1': jsonEncode({
        'progressById': <String, dynamic>{},
        'stats': {
          'totalWorkouts': 16,
          'workoutsByDate': {
            '2026-10-09': 10,
            '2026-10-10': 6,
          },
        },
        'recentUnlockedBadgeIds': <String>[],
      }),
    });
    const size = Size(400, 4000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {
        TrainingProgress.dateKey(today): 5,
        TrainingProgress.dateKey(today.subtract(const Duration(days: 1))): 4,
      },
      sessionsByDate: {
        TrainingProgress.dateKey(today): 5,
        TrainingProgress.dateKey(today.subtract(const Duration(days: 1))): 7,
      },
      stateDate: DateTime(2026, 9, 11),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: TrainingProgressView(
              progress: progress,
              isEs: false,
              onStartTraining: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final panel = find.byKey(const Key('season-stats-panel'));
    final title = find.descendant(
      of: panel,
      matching: find.text('Season Stats'),
    );
    final hero = find.byKey(const Key('season-workouts-hero'));

    expect(panel, findsOneWidget);
    expect(title, findsOneWidget);
    expect(hero, findsOneWidget);
    expect(
      find.descendant(of: hero, matching: find.text('Season workouts')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const Key('season-workouts-value')),
          )
          .data,
      '16',
    );
    expect(
      find.descendant(of: panel, matching: find.text('0 days')),
      findsNothing,
    );
    expect(
      find.descendant(of: panel, matching: find.textContaining('Target')),
      findsNothing,
    );
    expect(tester.getCenter(title).dx, lessThan(tester.getCenter(hero).dx));
    expect(
      (tester.getCenter(title).dy - tester.getCenter(hero).dy).abs(),
      lessThan(16),
    );
    expect(
      find.descendant(of: panel, matching: find.text('Week reps')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: panel, matching: find.text('Avg/day')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('weekly stats honor reduced motion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const size = Size(400, 4000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {TrainingProgress.dateKey(today): 5},
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: size,
              disableAnimations: true,
            ),
            child: Scaffold(
              body: TrainingProgressView(
                progress: progress,
                isEs: false,
                onStartTraining: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.byKey(const Key('weekly-total-value'))).data,
      '5',
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('weekly-bar-fill-6'))).height,
      closeTo(72, 0.01),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress rewards reveal and daily goal fills on entry',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {TrainingProgress.dateKey(today): 25},
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: TrainingProgressView(
              progress: progress,
              isEs: false,
              onStartTraining: () {},
            ),
          ),
        ),
      ),
    );

    final reveal = find.byKey(const Key('progress-command-center-reveal'));
    final revealOpacity = find.descendant(
      of: reveal,
      matching: find.byType(Opacity),
    );
    expect(tester.widget<Opacity>(revealOpacity.first).opacity, 0);

    final goal = find.byKey(const Key('daily-goal-progress'));
    final indicator = find.descendant(
      of: goal,
      matching: find.byType(LinearProgressIndicator),
    );
    expect(tester.widget<LinearProgressIndicator>(indicator).value, 0);
    expect(find.textContaining('this week'), findsNothing);
    expect(find.text('NEXT REWARD'), findsOneWidget);
    expect(
      find.text(
        progressTrainingCtaLabel(
          streak: 1,
          completedWorkoutToday: true,
          isEs: false,
          now: DateTime.now(),
        ),
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 320));
    final midOpacity = tester.widget<Opacity>(revealOpacity.first).opacity;
    expect(midOpacity, greaterThan(0));
    expect(midOpacity, lessThan(1));

    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(revealOpacity.first).opacity, 1);
    expect(
      tester.widget<LinearProgressIndicator>(indicator).value,
      closeTo(0.5, 0.001),
    );
  });

  testWidgets('progress rewards honor reduced motion', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final today = DateTime.now();
    final progress = TrainingProgress(
      repsByDate: {TrainingProgress.dateKey(today): 25},
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: TrainingProgressView(
                progress: progress,
                isEs: false,
                onStartTraining: () {},
              ),
            ),
          ),
        ),
      ),
    );

    final reveal = find.byKey(const Key('progress-command-center-reveal'));
    final revealOpacity = find.descendant(
      of: reveal,
      matching: find.byType(Opacity),
    );
    expect(tester.widget<Opacity>(revealOpacity.first).opacity, 1);

    final goal = find.byKey(const Key('daily-goal-progress'));
    final indicator = find.descendant(
      of: goal,
      matching: find.byType(LinearProgressIndicator),
    );
    expect(
      tester.widget<LinearProgressIndicator>(indicator).value,
      closeTo(0.5, 0.001),
    );
  });

  testWidgets('home dashboard lays out with larger text', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const size = Size(320, 640);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final isEs in [false, true]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            socialProfileProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(3),
              ),
              child: Scaffold(
                body: TrainingDashboard(
                  progress: TrainingProgress.initial(),
                  isEs: isEs,
                  missionLoading: false,
                  onStartMission: () {},
                  dailyMission: const WorkoutPreset(
                    id: 'layout_test',
                    titleEn: 'Daily workout',
                    titleEs: 'Entrenamiento diario',
                    category: WorkoutPresetCategory.quick,
                    calloutIds: ['shot', 'sprawl'],
                    minMinutes: 5,
                    maxMinutes: 5,
                    minDifficulty: 1,
                    maxDifficulty: 1,
                    purposeEn: 'Practice your moves',
                    purposeEs: 'Practica tus movimientos',
                  ),
                  onBrowseWorkouts: () {},
                  onCustomizeDrill: () {},
                ),
              ),
            ),
          ),
        ),
      );

      final scrollable =
          tester.state<ScrollableState>(find.byType(Scrollable).first);
      while (scrollable.position.pixels < scrollable.position.maxScrollExtent) {
        scrollable.position.jumpTo(
          (scrollable.position.pixels + 300)
              .clamp(0, scrollable.position.maxScrollExtent),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Spanish: $isEs');
      }
    }
  });

  testWidgets('home chase card follows its section heading', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const size = Size(400, 1000);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialProfileProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: TrainingDashboard(
              progress: TrainingProgress.initial(),
              isEs: false,
              missionLoading: false,
              onStartMission: () {},
              dailyMission: const WorkoutPreset(
                id: 'chase_order_test',
                titleEn: 'Daily workout',
                titleEs: 'Entrenamiento diario',
                category: WorkoutPresetCategory.quick,
                calloutIds: ['shot', 'sprawl'],
                minMinutes: 5,
                maxMinutes: 5,
                minDifficulty: 1,
                maxDifficulty: 1,
                purposeEn: 'Practice your moves',
                purposeEs: 'Practica tus movimientos',
              ),
              onBrowseWorkouts: () {},
              onCustomizeDrill: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final heading = find.text('What you are chasing');
    final chaseCard = find.byKey(const Key('home-badge-chases'));

    expect(find.text('Chasing Now'), findsNothing);
    expect(heading, findsOneWidget);
    expect(chaseCard, findsOneWidget);
    expect(
      tester.getTopLeft(heading).dy,
      lessThan(tester.getTopLeft(chaseCard).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reviews hero highlights the latest badge without local controls',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'badge_progress_v1': jsonEncode({
        'progressById': {
          'streak_first_snap': {
            'id': 'streak_first_snap',
            'currentProgress': 1,
            'unlockedAt': '2026-10-09T12:00:00.000',
          },
        },
        'stats': <String, dynamic>{},
        'recentUnlockedBadgeIds': ['streak_first_snap'],
      }),
    });
    const size = Size(320, 640);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(
              body: RecordingsView(
                isEs: false,
                onStartRecordedDrill: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('First Snap'), findsOneWidget);
    expect(find.text('LAST BADGE EARNED'), findsOneWidget);
    expect(find.text('Local'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved review title follows recording file name changes',
      (tester) async {
    final original = SavedWorkoutVideo(
      id: 'renamable-video',
      path: '/recordings/Original_review.mp4',
      createdAt: DateTime(2026, 10, 10, 20, 25),
      durationSeconds: 17,
      calloutsCompleted: 4,
    );
    final notifier = _TestSavedRecordingsNotifier(original);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          savedRecordingsProvider.overrideWith(() => notifier),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: RecordingsView(
              isEs: false,
              onStartRecordedDrill: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Original_review.mp4'), findsOneWidget);
    expect(find.text('Saved Review'), findsNothing);

    notifier.show(
      SavedWorkoutVideo(
        id: original.id,
        path: '/recordings/Renamed_match_review.mp4',
        createdAt: original.createdAt,
        durationSeconds: original.durationSeconds,
        calloutsCompleted: original.calloutsCompleted,
      ),
    );
    await tester.pump();

    expect(find.text('Original_review.mp4'), findsNothing);
    expect(find.text('Renamed_match_review.mp4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _TestSavedRecordingsNotifier extends SavedRecordingsNotifier {
  _TestSavedRecordingsNotifier(this.initial);

  final SavedWorkoutVideo initial;

  @override
  Future<List<SavedWorkoutVideo>> build() async => [initial];

  void show(SavedWorkoutVideo video) {
    state = AsyncValue.data([video]);
  }
}
