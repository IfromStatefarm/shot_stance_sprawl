import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/badges/badge_models.dart';
import 'package:shot_stance_sprawl/features/badges/badge_progress_provider.dart';
import 'package:shot_stance_sprawl/features/badges/presentation/badge_widgets.dart';

void main() {
  const earnedBadge = Badge(
    id: 'sprawl_25',
    title: 'Pressure Starter',
    description: 'Complete 25 sprawls.',
    category: BadgeCategory.moveMastery,
    tier: BadgeTier.bronze,
    currentProgress: 25,
    targetProgress: 25,
    iconName: 'sprawl',
    earnedByPercent: 12.3,
    unlockedAt: null,
  );

  test('badge achievement percentage is clamped to the population range', () {
    expect(earnedBadge.withEarnedByPercent(120).earnedByPercent, 100);
    expect(earnedBadge.withEarnedByPercent(-4).earnedByPercent, 0);
  });

  testWidgets('earned badges show wrestler achievement rate', (tester) async {
    final unlockedBadge = Badge(
      id: earnedBadge.id,
      title: earnedBadge.title,
      description: earnedBadge.description,
      category: earnedBadge.category,
      tier: earnedBadge.tier,
      currentProgress: earnedBadge.currentProgress,
      targetProgress: earnedBadge.targetProgress,
      iconName: earnedBadge.iconName,
      earnedByPercent: earnedBadge.earnedByPercent,
      unlockedAt: DateTime(2026, 10, 9),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          badgeViewsProvider.overrideWithValue([unlockedBadge]),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BadgeProgressSection(),
            ),
          ),
        ),
      ),
    );

    expect(find.text('12.3% of wrestlers'), findsOneWidget);
    await tester.tap(find.text('Pressure Starter'));
    await tester.pumpAndSettle();
    expect(
      find.text('12.3% of wrestlers earned this badge'),
      findsOneWidget,
    );
  });
}
