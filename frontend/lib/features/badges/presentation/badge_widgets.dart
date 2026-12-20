import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_text.dart';
import '../../../app_theme.dart';
import '../badge_models.dart';
import '../badge_progressions.dart';
import '../badge_progress_provider.dart';
import 'badge_artwork.dart';

class HomeBadgeChases extends ConsumerWidget {
  const HomeBadgeChases({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chases = ref.watch(homeBadgeChasesProvider);
    if (chases.isEmpty) return const SizedBox.shrink();

    return Container(
      key: const Key('home-badge-chases'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppBrandColors.black,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: AppBrandColors.gold.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final badge in chases) ...[
            _HomeChaseRow(badge: badge),
            if (badge != chases.last) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class BadgeProgressSection extends ConsumerWidget {
  final bool isEs;

  const BadgeProgressSection({
    super.key,
    this.isEs = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(visibleBadgeViewsProvider);
    final almostThere = ref.watch(almostThereBadgesProvider);
    final recentlyEarned = ref.watch(recentlyEarnedBadgesProvider);
    final moveMastery = badges.where((badge) {
      return badge.category == BadgeCategory.moveMastery ||
          badge.category == BadgeCategory.timedMastery;
    }).toList();
    final streaks = badges
        .where((badge) => badge.category == BadgeCategory.streak)
        .toList();
    final social = badges
        .where((badge) => badge.category == BadgeCategory.social)
        .toList();
    final grindAndCombos = badges.where((badge) {
      return badge.category == BadgeCategory.grind ||
          badge.category == BadgeCategory.combo ||
          badge.category == BadgeCategory.season;
    }).toList();
    final bonus =
        badges.where((badge) => badge.category == BadgeCategory.flex).toList();
    final secrets = badges
        .where((badge) => badge.category == BadgeCategory.secret)
        .toList();
    final premium = badges
        .where((badge) => badge.category == BadgeCategory.premium)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BadgeSection(
          title: isEs ? 'Casi listo' : context.tr("Almost There"),
          badges: almostThere,
          isEs: isEs,
          emptyText: isEs
              ? 'Completa mas reps para activar una persecucion.'
              : context.tr("Stack more reps to light up a chase."),
        ),
        _BadgeSection(
          title: isEs ? 'Ganadas recientemente' : context.tr("Recently Earned"),
          badges: recentlyEarned,
          isEs: isEs,
          emptyText: isEs
              ? 'Tu primer badge aparecera aqui.'
              : context.tr("Your first unlocked badge will land here."),
        ),
        _BadgeSection(
          title: isEs ? 'Dominio de movimientos' : context.tr("Move Mastery"),
          badges: moveMastery,
          isEs: isEs,
        ),
        _BadgeSection(
          title: isEs ? 'Rachas' : context.tr("Streaks"),
          badges: streaks,
          isEs: isEs,
        ),
        _BadgeSection(
          title: isEs ? 'Relevos sociales' : context.tr("Social Relays"),
          badges: social,
          isEs: isEs,
        ),
        _BadgeSection(
          title: isEs ? 'Trabajo y combos' : context.tr("Grind + Combos"),
          badges: grindAndCombos,
          isEs: isEs,
        ),
        _BadgeSection(
          title: isEs ? 'Badges bonus' : context.tr("Bonus Badges"),
          badges: bonus,
          isEs: isEs,
        ),
        _BadgeSection(
          title: isEs ? 'Badges secretos' : context.tr("Secret Badges"),
          badges: secrets,
          isEs: isEs,
        ),
        _BadgeSection(
          title: isEs ? 'Badges Coach Mode' : context.tr("Coach Mode Badges"),
          badges: premium,
          isEs: isEs,
        ),
      ],
    );
  }
}

class WorkoutBadgeSummary extends ConsumerWidget {
  final bool isEs;

  const WorkoutBadgeSummary({
    super.key,
    this.isEs = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(badgeProgressProvider);
    final result = state.lastWorkoutResult;
    if (result == null) return const SizedBox.shrink();

    final badgesById = {
      for (final badge in ref.watch(badgeViewsProvider)) badge.id: badge,
    };
    final unlocked = collapseBadgeProgressions(result.newlyUnlockedBadgeIds
        .map((id) => badgesById[id])
        .whereType<Badge>()
        .toList());
    final updates = collapseBadgeProgressions(result.updatedBadgeIds
            .where((id) => !result.newlyUnlockedBadgeIds.contains(id))
            .map((id) => badgesById[id])
            .whereType<Badge>()
            .where((badge) => badge.currentProgress > 0)
            .toList())
        .take(3)
        .toList();
    final almostThere = result.almostThereBadgeId == null
        ? null
        : badgesById[result.almostThereBadgeId!];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppBrandColors.gold.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppBrandColors.gold.withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium, color: AppBrandColors.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isEs
                      ? 'Recompensas del drill'
                      : context.tr("Workout Rewards"),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _RewardStat(
                  label: isEs ? 'Reps estimadas' : context.tr("Estimated reps"),
                  value: _formatNumber(result.estimatedRepsEarned),
                  color: AppBrandColors.red,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RewardStat(
                  label: isEs ? 'Racha actual' : context.tr("Current streak"),
                  value: '${result.currentStreak}',
                  suffix: isEs ? ' dias' : context.tr(" days"),
                  color: AppBrandColors.blue,
                ),
              ),
            ],
          ),
          if (unlocked.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              isEs ? 'Recien desbloqueados' : context.tr("Newly Unlocked"),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: _badgeTileHeight(context, compact: true),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  return _BadgeTile(
                    badge: unlocked[index],
                    compact: true,
                    highlight: true,
                    isEs: isEs,
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemCount: unlocked.length,
              ),
            ),
          ],
          if (updates.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (var index = 0; index < updates.length; index++)
              _ProgressUpdateRow(
                badge: updates[index],
                animationDelay: Duration(milliseconds: 120 * index),
              ),
          ],
          if (almostThere != null) ...[
            const SizedBox(height: 12),
            _AlmostThereNudge(badge: almostThere),
          ],
        ],
      ),
    );
  }
}

class _HomeChaseRow extends StatelessWidget {
  final Badge badge;

  const _HomeChaseRow({required this.badge});

  @override
  Widget build(BuildContext context) {
    final color = _tierColor(badge.tier);

    return Row(
      children: [
        BadgeArtwork(badge: badge, width: 56, height: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _chaseText(context, badge),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppBrandColors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: badge.completionRatio,
                  minHeight: 6,
                  backgroundColor: AppBrandColors.white.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BadgeSection extends StatelessWidget {
  final String title;
  final List<Badge> badges;
  final bool isEs;
  final String? emptyText;

  const _BadgeSection({
    required this.title,
    required this.badges,
    required this.isEs,
    this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    final visibleBadges = badges.take(24).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 8),
          if (visibleBadges.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                emptyText ?? context.tr("No badges here yet."),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            SizedBox(
              height: _badgeTileHeight(context),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  return _BadgeTile(
                    badge: visibleBadges[index],
                    isEs: isEs,
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemCount: visibleBadges.length,
              ),
            ),
        ],
      ),
    );
  }
}

double _badgeTileHeight(BuildContext context, {bool compact = false}) {
  final extraTextHeight =
      math.max(0, MediaQuery.textScalerOf(context).scale(14) - 14);
  // Leave room for the full 4:3 artwork and two lines each for the title
  // and achievement label, including larger accessibility text sizes.
  return (compact ? 204 : 216) + extraTextHeight * 4;
}

class _BadgeTile extends StatelessWidget {
  final Badge badge;
  final bool compact;
  final bool highlight;
  final bool isEs;

  const _BadgeTile({
    required this.badge,
    this.compact = false,
    this.highlight = false,
    this.isEs = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = badge.isUnlocked ? _tierColor(badge.tier) : Colors.grey;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _showBadgeDetails(context, badge, isEs: isEs),
      child: Container(
        width: compact ? 142 : 156,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: badge.isUnlocked
              ? color.withValues(alpha: 0.12)
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: highlight
                ? AppBrandColors.gold
                : color.withValues(alpha: badge.isUnlocked ? 0.45 : 0.18),
          ),
          boxShadow: badge.isUnlocked
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 7),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                BadgeArtwork(
                  badge: badge,
                  width: compact ? 122 : 136,
                  height: compact ? 91.5 : 102,
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: badge.isProgression
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                context.tr("{0} of {1}", args: [
                                  badge.progressionLevel,
                                  badge.progressionLevelCount
                                ]),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: color,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                            ),
                          )
                        : badge.isPremium
                            ? const Icon(
                                Icons.workspace_premium,
                                size: 17,
                                color: AppBrandColors.gold,
                              )
                            : badge.isUnlocked
                                ? const Icon(
                                    Icons.check_circle,
                                    size: 17,
                                    color: Colors.green,
                                  )
                                : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(badge.displayTitle),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
            ),
            const Spacer(),
            Text(
              badge.isUnlocked
                  ? badge.earnedByPercent == null
                      ? (isEs
                          ? 'Porcentaje no disponible'
                          : context.tr("Achievement rate unavailable"))
                      : '${_formatAchievementPercent(badge.earnedByPercent!)} '
                          '${isEs ? 'de luchadores' : context.tr("of wrestlers")}'
                  : '${_formatNumber(badge.currentProgress)} / '
                      '${_formatNumber(badge.targetProgress)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardStat extends StatelessWidget {
  final String label;
  final String value;
  final String suffix;
  final Color color;

  const _RewardStat({
    required this.label,
    required this.value,
    required this.color,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$value$suffix',
              maxLines: 1,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressUpdateRow extends StatelessWidget {
  final Badge badge;
  final Duration animationDelay;

  const _ProgressUpdateRow({
    required this.badge,
    required this.animationDelay,
  });

  @override
  Widget build(BuildContext context) {
    final color = _tierColor(badge.tier);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          BadgeArtwork(badge: badge, width: 40, height: 30),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(badge.displayTitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 3),
                WorkoutProgressBar(
                  value: badge.completionRatio,
                  minHeight: 5,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.12),
                  animationDelay: animationDelay,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${(badge.completionRatio * 100).round()}%',
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class WorkoutProgressBar extends StatefulWidget {
  final double value;
  final double minHeight;
  final Color color;
  final Color backgroundColor;
  final Duration animationDelay;

  const WorkoutProgressBar({
    super.key,
    required this.value,
    required this.minHeight,
    required this.color,
    required this.backgroundColor,
    this.animationDelay = Duration.zero,
  });

  @override
  State<WorkoutProgressBar> createState() => _WorkoutProgressBarState();
}

class _WorkoutProgressBarState extends State<WorkoutProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fillAnimation;
  late final Animation<double> _pulseAnimation;
  Timer? _startTimer;
  bool _hasConfiguredAnimation = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1350),
      vsync: this,
    );
    _fillAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.72, curve: Curves.easeOutCubic),
    );
    _pulseAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1),
        weight: 74,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 1.18).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.18, end: 0.98).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 9,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.98, end: 1).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 7,
      ),
    ]).animate(_controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasConfiguredAnimation) return;
    _hasConfiguredAnimation = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }

    _startTimer = Timer(widget.animationDelay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targetValue = widget.value.clamp(0.0, 1.0);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final pulseScale = _pulseAnimation.value;
        final glowStrength = ((pulseScale - 1) / 0.18).clamp(0.0, 1.0);

        return Transform.scale(
          alignment: Alignment.center,
          scaleY: pulseScale,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.minHeight),
              boxShadow: glowStrength == 0
                  ? null
                  : [
                      BoxShadow(
                        color: widget.color.withValues(
                          alpha: 0.28 * glowStrength,
                        ),
                        blurRadius: 8 * glowStrength,
                        spreadRadius: glowStrength,
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.minHeight),
              child: LinearProgressIndicator(
                value: targetValue * _fillAnimation.value,
                minHeight: widget.minHeight,
                backgroundColor: widget.backgroundColor,
                valueColor: AlwaysStoppedAnimation<Color>(widget.color),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AlmostThereNudge extends StatelessWidget {
  final Badge badge;

  const _AlmostThereNudge({required this.badge});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppBrandColors.gold.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.flag, color: AppBrandColors.goldDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              context.tr("Only {0} until {1}.", args: [
                _remainingText(context, badge),
                context.tr(badge.displayTitle)
              ]),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

void _showBadgeDetails(
  BuildContext context,
  Badge badge, {
  required bool isEs,
}) {
  final color = badge.isUnlocked ? _tierColor(badge.tier) : Colors.grey;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: BadgeArtwork(badge: badge, width: 240, height: 180)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(badge.displayTitle),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        Text(
                          badge.isProgression
                              ? '${isEs ? 'Nivel' : context.tr("Level")} '
                                  '${badge.progressionLevel} '
                                  '${isEs ? 'de' : context.tr("of")} '
                                  '${badge.progressionLevelCount} • '
                                  '${context.tr(badge.tier.label)} • ${context.tr(badge.category.id)}'
                              : '${context.tr(badge.tier.label)} • ${context.tr(badge.category.id)}',
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                context.tr(badge.displayDescription),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: badge.completionRatio,
                  minHeight: 9,
                  backgroundColor: color.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr("Progress: {0} / {1}", args: [
                  _formatNumber(badge.currentProgress),
                  _formatNumber(badge.targetProgress)
                ]),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              if (badge.unlockedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr("Unlocked: {0}",
                      args: [_formatDate(badge.unlockedAt!)]),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.groups_rounded, size: 18, color: color),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        badge.earnedByPercent == null
                            ? (isEs
                                ? 'Porcentaje de logro no disponible'
                                : context.tr("Achievement rate unavailable"))
                            : '${_formatAchievementPercent(badge.earnedByPercent!)} '
                                '${isEs ? 'de luchadores ganaron este badge' : context.tr("of wrestlers earned this badge")}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (badge.isSecret && badge.hint != null) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr("Hint: {0}", args: [context.tr(badge.hint!)]),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

String _formatAchievementPercent(double value) {
  final percent = value.clamp(0, 100).toDouble();
  if (percent > 0 && percent < 0.1) return '<0.1%';
  if (percent == percent.roundToDouble()) return '${percent.toInt()}%';
  return percent < 10
      ? '${percent.toStringAsFixed(2)}%'
      : '${percent.toStringAsFixed(1)}%';
}

String _chaseText(BuildContext context, Badge badge) {
  if (badge.category == BadgeCategory.combo) {
    return context.tr("Complete {0}", args: [context.tr(badge.displayTitle)]);
  }
  return context.tr("{0} away from {1}",
      args: [_remainingText(context, badge), context.tr(badge.displayTitle)]);
}

String _remainingText(BuildContext context, Badge badge) {
  final remaining =
      (badge.targetProgress - badge.currentProgress).clamp(0, 1 << 30);
  final unit = _unitFor(context, badge, remaining);
  return '${_formatNumber(remaining)} $unit';
}

String _unitFor(BuildContext context, Badge badge, int value) {
  final plural = value == 1 ? '' : 's';
  if (badge.category == BadgeCategory.streak) {
    return context.tr("day{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.social) {
    if (badge.iconName == 'partner' || badge.iconName == 'crew') {
      return context.tr("week{0}", args: [plural]);
    }
    if (badge.iconName == 'relay' || badge.iconName == 'friend_workout') {
      return context.tr("day{0}", args: [plural]);
    }
    if (badge.id == 'social_first_share') return context.tr("workout");
    if (badge.id == 'social_first_relay') return context.tr("relay");
    return context.tr("point{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.timedMastery || badge.metricLooksTimed) {
    return context.tr("minute{0}", args: [plural]);
  }
  if (badge.iconName == 'sprawl') {
    return context.tr("sprawl{0}", args: [plural]);
  }
  if (badge.iconName == 'overtime') {
    return context.tr("overtime workout{0}", args: [plural]);
  }
  if (badge.iconName == 'fake') return context.tr("fake{0}", args: [plural]);
  if (badge.iconName == 'down_block') {
    return context.tr("down block{0}", args: [plural]);
  }
  if (badge.iconName == 'circle') {
    return context.tr("circle callout{0}", args: [plural]);
  }
  if (badge.iconName == 'snap_down') {
    return context.tr("snap down{0}", args: [plural]);
  }
  if (badge.iconName == 'level_change') {
    return context.tr("level change{0}", args: [plural]);
  }
  if (badge.iconName == 'calories') {
    return context.tr("calorie{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.grind) {
    return context.tr("workout{0}", args: [plural]);
  }
  return context.tr("rep{0}", args: [plural]);
}

extension on Badge {
  bool get metricLooksTimed =>
      iconName == 'timer' ||
      iconName == 'stance' ||
      iconName == 'hand_fight' ||
      iconName == 'high_knees' ||
      iconName == 'foot_fire';
}

Color _tierColor(BadgeTier tier) {
  switch (tier) {
    case BadgeTier.bronze:
      return const Color(0xFFB66A32);
    case BadgeTier.silver:
      return const Color(0xFF87909A);
    case BadgeTier.gold:
      return AppBrandColors.gold;
    case BadgeTier.platinum:
      return AppBrandColors.blue;
    case BadgeTier.blackBelt:
      return AppBrandColors.black;
    case BadgeTier.legend:
      return AppBrandColors.red;
  }
}

String _formatNumber(int value) {
  final raw = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final remaining = raw.length - i;
    buffer.write(raw[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}

String _formatDate(DateTime date) {
  return '${date.month}/${date.day}/${date.year}';
}
