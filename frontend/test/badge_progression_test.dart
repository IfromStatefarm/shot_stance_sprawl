import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/badges/badge_catalog.dart';
import 'package:shot_stance_sprawl/features/badges/badge_models.dart';
import 'package:shot_stance_sprawl/features/badges/badge_progress_provider.dart';
import 'package:shot_stance_sprawl/features/badges/badge_progressions.dart';
import 'package:shot_stance_sprawl/features/badges/presentation/badge_widgets.dart';

void main() {
  BadgeProgress unlocked(String id, int progress) {
    return BadgeProgress(
      id: id,
      currentProgress: progress,
      unlockedAt: DateTime(2026, 10, 11),
    );
  }

  test('a badge progression displays only its highest unlocked level', () {
    final state = BadgeProgressState(
      progressById: {
        'shot_25': unlocked('shot_25', 25),
        'shot_100': unlocked('shot_100', 100),
      },
    );
    final annotated = annotateBadgeProgressions(
      state.badgesFor(BadgeCatalog.launchBadges),
    );
    final visible = collapseBadgeProgressions(annotated);
    final shotBadges = visible
        .where((badge) => badge.progressionId == 'callout.shot')
        .toList();

    expect(shotBadges, hasLength(1));
    expect(shotBadges.single.id, 'shot_100');
    expect(shotBadges.single.title, 'Shot Hunter');
    expect(shotBadges.single.progressionLevel, 2);
    expect(shotBadges.single.progressionLevelCount, 6);
  });

  test('an unearned progression starts with its first level', () {
    final annotated = annotateBadgeProgressions(
      const BadgeProgressState().badgesFor(BadgeCatalog.launchBadges),
    );
    final visible = collapseBadgeProgressions(annotated);
    final shot = visible.singleWhere(
      (badge) => badge.progressionId == 'callout.shot',
    );

    expect(shot.id, 'shot_25');
    expect(shot.isUnlocked, isFalse);
    expect(shot.progressionLevel, 1);
    expect(shot.progressionLevelCount, 6);
  });

  test('badges with different metrics remain separate', () {
    final annotated = annotateBadgeProgressions(
      const BadgeProgressState().badgesFor(BadgeCatalog.launchBadges),
    );
    final visible = collapseBadgeProgressions(annotated);

    expect(visible.where((badge) => badge.category == BadgeCategory.combo),
        hasLength(6));
  });

  testWidgets('the visible badge card shows the upgraded level marker',
      (tester) async {
    final shotBadges = annotateBadgeProgressions(
      BadgeProgressState(
        progressById: {
          'shot_25': unlocked('shot_25', 25),
          'shot_100': unlocked('shot_100', 100),
        },
      )
          .badgesFor(BadgeCatalog.launchBadges)
          .where((badge) => badge.progressionId == 'callout.shot')
          .toList(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          badgeViewsProvider.overrideWithValue(shotBadges),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: BadgeProgressSection()),
          ),
        ),
      ),
    );

    expect(find.text('Shot Hunter'), findsOneWidget);
    expect(find.text('2 of 6'), findsOneWidget);
    expect(find.text('Shot Starter'), findsNothing);
  });
}
