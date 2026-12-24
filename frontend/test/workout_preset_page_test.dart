import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/widgets/workout_preset_sheet.dart';
import 'package:shot_stance_sprawl/features/drill/workout_presets.dart';

void main() {
  testWidgets('full-screen workout browser exposes at least 3.5 browse cards',
      (tester) async {
    const size = Size(390, 640);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final dailyMission = allWorkoutPresets.firstWhere(
      (preset) => preset.category != WorkoutPresetCategory.quick,
    );
    final quickPresets = workoutPresetsForCategory(WorkoutPresetCategory.quick);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: WorkoutPresetSheet(
            isEs: false,
            dailyMission: dailyMission,
            onPresetSelected: (_, {required startNow}) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('workout-browse-list')), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('Featured'), findsNothing);

    final thirdCard = find.text(quickPresets[2].titleEn);
    final fourthCard = find.text(quickPresets[3].titleEn);
    expect(thirdCard, findsOneWidget);
    expect(fourthCard, findsOneWidget);

    final thirdRect = tester.getRect(thirdCard);
    final fourthRect = tester.getRect(fourthCard);
    expect(thirdRect.bottom, lessThanOrEqualTo(size.height));
    expect(fourthRect.top, lessThan(size.height));
    expect(fourthRect.bottom, lessThanOrEqualTo(size.height));
    expect(tester.takeException(), isNull);
  });
}
