import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/badges/presentation/badge_widgets.dart';

void main() {
  testWidgets('workout progress bar fills from zero to its current value',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WorkoutProgressBar(
            value: 0.64,
            minHeight: 6,
            color: Colors.red,
            backgroundColor: Colors.black12,
          ),
        ),
      ),
    );

    LinearProgressIndicator progress() =>
        tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );

    expect(progress().value, 0);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(progress().value, greaterThan(0));
    expect(progress().value, lessThan(0.64));

    await tester.pumpAndSettle();
    expect(progress().value, closeTo(0.64, 0.001));
  });

  testWidgets('workout progress bar honors reduced motion', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: WorkoutProgressBar(
              value: 0.42,
              minHeight: 6,
              color: Colors.red,
              backgroundColor: Colors.black12,
            ),
          ),
        ),
      ),
    );

    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, closeTo(0.42, 0.001));
  });
}
