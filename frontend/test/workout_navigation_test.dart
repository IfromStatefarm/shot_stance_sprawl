// Release behavior requires disabling Riverpod's debug-only frame request.
// ignore_for_file: invalid_use_of_internal_member

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// This debug-only hook schedules a frame that masks the release navigation bug.
// ignore: implementation_imports, depend_on_referenced_packages
import 'package:riverpod/src/framework.dart' as riverpod;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/drill_summary_screen.dart';
import 'package:shot_stance_sprawl/features/compliance/compliance.dart';
import 'package:shot_stance_sprawl/features/drill/drill.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/drill_runner_screen.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/training_dashboard.dart';
import 'package:shot_stance_sprawl/features/reviews/app_review_prompt.dart';
import 'package:shot_stance_sprawl/home_screen.dart';

class _DelayedFinishEngine extends DrillEngineNotifier {
  final finish = Completer<void>();
  bool started = false;

  @override
  DrillState build() => DrillState.idle(const Duration(minutes: 1));

  @override
  Future<void> warmUpForStart({
    required DrillConfig config,
    required List<Callout> allCallouts,
    required bool isPro,
  }) async {}

  @override
  Future<void> start({
    required DrillConfig config,
    required List<Callout> allCallouts,
    required bool isPro,
    double weightLbs = 150,
    bool playStartWhistle = true,
  }) async {
    started = true;
    state = state.copyWith(running: true, elapsed: const Duration(seconds: 5));
  }

  @override
  Future<void> stop() async {
    state = state.copyWith(running: false);
    await finish.future;
    state = state.copyWith(finished: true);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      AgeEligibilityStorage.preferenceKey: AgeEligibility.under13.name,
      AppReviewPromptSchedule.reviewRequestedKey: true,
    });
  });

  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget disableAnimations(BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      );

  testWidgets('Stop opens the summary when cleanup finishes after frames stop',
      (tester) async {
    usePhoneSize(tester);
    final engine = _DelayedFinishEngine();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          drillEngineProvider.overrideWith(() => engine),
          calloutsForActivePackProvider.overrideWith((ref) async => []),
          isProProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          builder: disableAnimations,
          home: const DrillRunnerScreen(),
        ),
      ),
    );
    for (var tick = 0; tick < 5; tick++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(engine.started, isTrue);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);

    final debugHook = riverpod.debugCanModifyProviders;
    riverpod.debugCanModifyProviders = null;

    // Camera/audio cleanup can finish with no timer or animation requesting
    // another frame. Flush microtasks without artificially pumping one.
    try {
      engine.finish.complete();
      await tester.idle();
      expect(tester.binding.hasScheduledFrame, isTrue);
    } finally {
      riverpod.debugCanModifyProviders = debugHook;
    }
    await tester.pumpAndSettle();
    expect(find.byType(DrillSummaryScreen), findsOneWidget);
    expect(find.byType(DrillRunnerScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back to Home opens the dashboard after starting from Train',
      (tester) async {
    usePhoneSize(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          builder: disableAnimations,
          navigatorKey: navigator,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Train'),
    ));
    await tester.pumpAndSettle();
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1);

    unawaited(navigator.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const DrillSummaryScreen(
        totalTime: Duration(seconds: 5),
        calloutsCompleted: 1,
        configSnapshot: DrillConfig(),
        sessionId: 'home-navigation-test',
      ),
    )));
    await tester.pumpAndSettle();
    final home = find.byKey(const Key('back-home-button'));
    await tester.ensureVisible(home);
    await tester.tap(home);
    await tester.pumpAndSettle();

    expect(find.byType(DrillSummaryScreen), findsNothing);
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2);
    expect(find.byType(TrainingDashboard), findsOneWidget);
    expect(navigator.currentState!.canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });
}
