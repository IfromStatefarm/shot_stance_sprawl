import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/app_text.dart';
import '../../../app_theme.dart';
import '../../../core/local_file_storage.dart';
import '../../account/account.dart';
import '../../badges/badges.dart';
import '../../compliance/compliance.dart';
import '../../onboarding/onboarding.dart';
import '../../onboarding/season_schedule.dart';
import '../../recordings/recordings.dart';
import '../../social/social.dart';
import '../models.dart';
import '../workout_presets.dart';

part 'dashboard/training_dashboard_widgets.dart';

const int _dailyRepGoal = 50;

const _streakStarterPhrasesEn = [
  'START YOUR JOURNEY',
  'BUILD YOUR FIRST STREAK',
  'TAKE THE FIRST STEP',
  'BEGIN THE GRIND',
];

const _streakStarterPhrasesEs = [
  'COMIENZA TU CAMINO',
  'CREA TU PRIMERA RACHA',
  'DA EL PRIMER PASO',
  'COMIENZA LA LUCHA',
];

const _extraWorkoutPhrasesEn = [
  'ANOTHER ROUND?',
  'RUN IT BACK',
  'STACK ANOTHER WORKOUT',
  'KEEP THE MOMENTUM GOING',
];

const _extraWorkoutPhrasesEs = [
  '¿OTRA RONDA?',
  'VAMOS DE NUEVO',
  'SUMA OTRO WORKOUT',
  'MANTÉN EL IMPULSO',
];

String progressTrainingCtaLabel({
  required int streak,
  required bool completedWorkoutToday,
  required bool isEs,
  String languageCode = 'en',
  DateTime? now,
}) {
  if (!completedWorkoutToday && streak > 0) {
    return isEs
        ? 'MANTENER LA RACHA'
        : translateAppText('KEEP THE STREAK ALIVE', languageCode: languageCode);
  }

  final date = now ?? DateTime.now();
  final dayIndex = DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(2024))
          .inDays
          .abs() %
      4;
  if (completedWorkoutToday) {
    return isEs
        ? _extraWorkoutPhrasesEs[dayIndex]
        : translateAppText(_extraWorkoutPhrasesEn[dayIndex],
            languageCode: languageCode);
  }
  return isEs
      ? _streakStarterPhrasesEs[dayIndex]
      : translateAppText(_streakStarterPhrasesEn[dayIndex],
          languageCode: languageCode);
}

class TrainingDashboard extends ConsumerWidget {
  final TrainingProgress progress;
  final bool isEs;
  final bool missionLoading;
  final WorkoutPreset dailyMission;
  final VoidCallback? onStartMission;
  final VoidCallback onBrowseWorkouts;
  final VoidCallback onCustomizeDrill;

  const TrainingDashboard({
    super.key,
    required this.progress,
    required this.isEs,
    required this.missionLoading,
    required this.dailyMission,
    required this.onStartMission,
    required this.onBrowseWorkouts,
    required this.onCustomizeDrill,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadSharedWorkoutCount = ref
            .watch(socialProfileProvider)
            .asData
            ?.value
            ?.unreadSharedWorkoutCount ??
        0;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _DashboardHeader(progress: progress, isEs: isEs),
          const SizedBox(height: 16),
          _MissionCard(
            isEs: isEs,
            loading: missionLoading,
            preset: dailyMission,
            onStartMission: onStartMission,
            onBrowseWorkouts: onBrowseWorkouts,
            onSendWorkout: () => unawaited(
              _sendTodayMission(context, ref, dailyMission, isEs: isEs),
            ),
            onOpenSharedWorkouts: () => unawaited(
              _openSharedWorkouts(context, ref),
            ),
            unreadSharedWorkoutCount: unreadSharedWorkoutCount,
            onCustomizeDrill: onCustomizeDrill,
          ),
          const SizedBox(height: 20),
          _SectionTitle(
              text: isEs
                  ? 'Lo que persigues'
                  : context.tr("What you are chasing")),
          const SizedBox(height: 10),
          const HomeBadgeChases(),
          const SizedBox(height: 20),
          _ProgressGrid(metrics: _coreProgressMetrics(progress)),
        ],
      ),
    );
  }
}

Future<void> _sendTodayMission(
  BuildContext context,
  WidgetRef ref,
  WorkoutPreset preset, {
  required bool isEs,
}) async {
  if (!await requireSocialAccount(context, ref) || !context.mounted) return;
  final snapshot = workoutSnapshotForDailyMission(preset);
  await showWorkoutShareSheet(
    context: context,
    ref: ref,
    workoutSnapshot: snapshot,
    workoutSourceKey: workoutSourceKeyForDailyMission(preset, DateTime.now()),
    isEs: isEs,
  );
}

Future<void> _openSharedWorkouts(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!await requireSocialAccount(context, ref) || !context.mounted) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => const SharedWorkoutInboxScreen()),
  );
}

class TrainingProgressView extends ConsumerWidget {
  final TrainingProgress progress;
  final bool isEs;
  final VoidCallback onStartTraining;

  const TrainingProgressView({
    super.key,
    required this.progress,
    required this.isEs,
    required this.onStartTraining,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badgeState = ref.watch(badgeProgressProvider);
    final badges = ref.watch(badgeViewsProvider);
    final todayReps = progress.repsForDate(DateTime.now());
    final streak =
        math.max(progress.currentStreak(), badgeState.stats.currentStreak);
    final weekly = _weeklyStats(progress);
    final masteryMetrics = _masteryMetrics(progress, badgeState.stats);
    final spotlightMetrics = _spotlightMasteryMetrics(masteryMetrics);
    final nextBadge = _nextProgressBadge(badges);
    final nextStreakBadge = _nextBadgeInCategory(badges, BadgeCategory.streak);
    final activeWorkoutDateKeys = <String>{
      for (final entry in progress.sessionsByDate.entries)
        if (entry.value > 0) entry.key,
      for (final entry in progress.repsByDate.entries)
        if (entry.value > 0) entry.key,
      for (final entry in badgeState.stats.workoutsByDate.entries)
        if (entry.value > 0) entry.key,
    };

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _ProgressReveal(
            key: const Key('progress-command-center-reveal'),
            child: _ProgressCommandCenter(
              todayReps: todayReps,
              streak: streak,
              activeWorkoutDateKeys: activeWorkoutDateKeys,
              nextBadge: nextBadge,
              onStartTraining: onStartTraining,
              isEs: isEs,
            ),
          ),
          const SizedBox(height: 16),
          _MomentumStrip(
            streak: streak,
            totalCallouts: progress.totalCallouts,
            totalTrainingMinutes: badgeState.stats.totalTrainingSeconds ~/ 60,
            earnedBadges: badges.where((badge) => badge.isUnlocked).length,
            isEs: isEs,
          ),
          const SizedBox(height: 20),
          _ProgressReveal(
            delay: const Duration(milliseconds: 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  text: isEs
                      ? 'Tableros de dominio 1,000'
                      : context.tr("1,000 Mastery Boards"),
                ),
                const SizedBox(height: 10),
                _ProgressGrid(metrics: spotlightMetrics),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _ProgressReveal(
            delay: const Duration(milliseconds: 140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                  text: isEs
                      ? 'Progreso por movimiento'
                      : context.tr("Move-specific progress"),
                ),
                const SizedBox(height: 10),
                _MoveProgressList(metrics: masteryMetrics),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _ProgressReveal(
            delay: const Duration(milliseconds: 160),
            child: _StreakSeasonGrid(
              progress: progress,
              badgeState: badgeState,
              nextStreakBadge: nextStreakBadge,
              weekly: weekly,
              isEs: isEs,
            ),
          ),
          const SizedBox(height: 20),
          _ProgressReveal(
            delay: const Duration(milliseconds: 180),
            child: _WeeklyStatsPanel(weekly: weekly, isEs: isEs),
          ),
          const SizedBox(height: 22),
          _ProgressReveal(
            delay: const Duration(milliseconds: 200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionTitle(
                    text: isEs ? context.tr("Badges") : context.tr("Badges")),
                const SizedBox(height: 10),
                BadgeProgressSection(isEs: isEs),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RecordingsView extends ConsumerWidget {
  final bool isEs;
  final VoidCallback onStartRecordedDrill;

  const RecordingsView({
    super.key,
    required this.isEs,
    required this.onStartRecordedDrill,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordingsAsync = ref.watch(savedRecordingsProvider);
    final recentlyEarned = ref.watch(recentlyEarnedBadgesProvider);
    final latestBadge = recentlyEarned.isEmpty ? null : recentlyEarned.first;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          recordingsAsync.when(
            data: (recordings) => _RecordingsHero(
              recordings: recordings,
              latestBadge: latestBadge,
              isEs: isEs,
              onStartRecordedDrill: onStartRecordedDrill,
            ),
            loading: () => _RecordingsHero(
              recordings: const [],
              latestBadge: latestBadge,
              isEs: isEs,
              onStartRecordedDrill: onStartRecordedDrill,
              loading: true,
            ),
            error: (_, __) => _RecordingsHero(
              recordings: const [],
              latestBadge: latestBadge,
              isEs: isEs,
              onStartRecordedDrill: onStartRecordedDrill,
              error: true,
            ),
          ),
          const SizedBox(height: 18),
          _SectionTitle(
            text: isEs ? 'Videos de review' : context.tr("Saved review videos"),
          ),
          const SizedBox(height: 10),
          recordingsAsync.when(
            data: (recordings) {
              if (recordings.isEmpty) {
                return _EmptyRecordingLibrary(
                  isEs: isEs,
                  onStartRecordedDrill: onStartRecordedDrill,
                );
              }
              return _SavedRecordingList(
                recordings: recordings,
                isEs: isEs,
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, __) => _RecordingError(
              isEs: isEs,
              onRetry: () {
                ref.read(savedRecordingsProvider.notifier).refreshLibrary();
              },
            ),
          ),
        ],
      ),
    );
  }
}
