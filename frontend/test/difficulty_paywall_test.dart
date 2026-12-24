import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/app_theme.dart';
import 'package:shot_stance_sprawl/features/compliance/compliance.dart';
import 'package:shot_stance_sprawl/features/drill/drill.dart';
import 'package:shot_stance_sprawl/home_screen.dart';

class _PurchaseController extends Notifier<ProPurchaseState>
    implements ProPurchaseController {
  final bool initiallyPro;
  _PurchaseController(this.initiallyPro);

  @override
  ProPurchaseState build() =>
      ProPurchaseState(isPro: initiallyPro, loading: false);

  void setPro(bool enabled) => state = state.copyWith(isPro: enabled);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<ProviderContainer> _openTrain(
  WidgetTester tester, {
  bool isPro = false,
  bool savedGable = false,
}) async {
  SharedPreferences.setMockInitialValues({
    AgeEligibilityStorage.preferenceKey: AgeEligibility.under13.name,
    if (savedGable)
      'drill_config_v1': const DrillConfig(
        minIntervalSeconds: 1.5,
        maxIntervalSeconds: 1.5,
      ).toJson(),
  });
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final container = ProviderContainer(overrides: [
    proPurchaseProvider.overrideWith(() => _PurchaseController(isPro)),
  ]);
  addTearDown(container.dispose);
  await container.read(sharedPrefsProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(home: HomeScreen()),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text('Train'),
  ));
  await tester.pumpAndSettle();
  return container;
}

Finder _difficultySlider() => find.descendant(
      of: find.byKey(const Key('training-difficulty-control')),
      matching: find.byType(Slider),
    );

void main() {
  test('free configs cap Gable and preserve the rest of the workout', () {
    const requested = DrillConfig(
      totalDurationSeconds: 300,
      minIntervalSeconds: 1.5,
      maxIntervalSeconds: 1.5,
      enabledCalloutIds: {'shot', 'stance'},
      calloutOverrideDurations: {'stance': 30},
      videoEnabled: true,
      activeWorkoutPresetId: 'test-preset',
    );
    final effective =
        DifficultyPolicy.effectiveConfig(config: requested, isPro: false);
    expect((effective.minIntervalSeconds, effective.maxIntervalSeconds),
        (1.5, 3.0));
    expect(effective.totalDurationSeconds, 300);
    expect(effective.enabledCalloutIds, requested.enabledCalloutIds);
    expect(
        effective.calloutOverrideDurations, requested.calloutOverrideDurations);
    expect(effective.videoEnabled, isTrue);
    expect(effective.activeWorkoutPresetId, 'test-preset');
    expect(DifficultyPolicy.effectiveConfig(config: requested, isPro: true),
        same(requested));
  });

  test('Easy, Medium, and Hard remain available without Coach Mode', () {
    for (final difficulty in DrillDifficulty.values.take(3)) {
      final config = DrillConfig(
        minIntervalSeconds: difficulty.minSeconds,
        maxIntervalSeconds: difficulty.maxSeconds,
      );
      expect(DifficultyPolicy.effectiveConfig(config: config, isPro: false),
          same(config));
    }
  });

  testWidgets('free slider stops at Hard and shows a gold hint below the slider',
      (tester) async {
    final container = await _openTrain(tester);
    final slider = _difficultySlider();
    final hint = find.text('Coach Mode is needed for the hardest difficulty.');
    expect(hint, findsNothing);
    var rect = tester.getRect(slider);
    await tester.tapAt(Offset(rect.right - 20, rect.center.dy));
    await tester.pumpAndSettle();

    expect(tester.widget<Slider>(slider).value, 2);
    final config = container.read(drillConfigProvider);
    expect((config.minIntervalSeconds, config.maxIntervalSeconds), (1.5, 3.0));
    expect(hint, findsOneWidget);
    expect(tester.widget<Text>(hint).style?.color, AppBrandColors.goldDark);
    expect(tester.getTopLeft(hint).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(slider).dy));
    expect(tester.getBottomLeft(hint).dy,
        lessThan(tester.getTopLeft(find.text('Ad libs')).dy));

    // Repeated attempts do not stack warning messages.
    await tester.tapAt(Offset(rect.right - 20, rect.center.dy));
    await tester.pump();
    expect(find.text('Coach Mode is needed for the hardest difficulty.'),
        findsOneWidget);

    rect = tester.getRect(slider);
    await tester.tapAt(Offset(rect.left + 20, rect.center.dy));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 0);
    expect(container.read(drillConfigProvider).maxIntervalSeconds, 5);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Coach Mode is needed for the hardest difficulty.'),
        findsNothing);
  });

  testWidgets(
      'Coach Mode unlocks Gable and losing access caps the displayed level',
      (tester) async {
    final container = await _openTrain(tester, isPro: true);
    final slider = _difficultySlider();
    final rect = tester.getRect(slider);
    await tester.tapAt(Offset(rect.right - 20, rect.center.dy));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 3);
    expect(container.read(drillConfigProvider).maxIntervalSeconds, 1.5);
    expect(find.text('Coach Mode is needed for the hardest difficulty.'),
        findsNothing);

    (container.read(proPurchaseProvider.notifier) as _PurchaseController)
        .setPro(false);
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, 2);
  });

  testWidgets('a saved Gable selection displays Hard for free users',
      (tester) async {
    await _openTrain(tester, savedGable: true);
    expect(tester.widget<Slider>(_difficultySlider()).value, 2);
    expect(
        find.descendant(
          of: find.byKey(const Key('training-difficulty-control')),
          matching: find.text('Hard'),
        ),
        findsOneWidget);
  });
}
