import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_text.dart';
import '../../../app_theme.dart';
import '../../account/account.dart';
import '../friend_discovery_screen.dart';
import '../social_models.dart';
import '../social_providers.dart';
import '../team_sheet.dart';
import 'shared_workout_inbox_screen.dart';

class SocialActivityView extends ConsumerWidget {
  const SocialActivityView({
    super.key,
    required this.isEs,
  });

  final bool isEs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(accountIdentityProvider);
    if (identity.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SocialAccountGate(
      signedOut: _SignedOutSocialState(isEs: isEs),
      child: _ConnectedSocialActivity(isEs: isEs),
    );
  }
}

class _SignedOutSocialState extends ConsumerWidget {
  const _SignedOutSocialState({required this.isEs});

  final bool isEs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF111827), Color(0xFF172B4D)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppBrandColors.blue.withValues(alpha: 0.2),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _SocialMark(size: 76),
                const SizedBox(height: 18),
                Text(
                  isEs
                      ? 'Entrena con tu equipo'
                      : context.tr("Train with your crew"),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  isEs
                      ? 'Recibe retos, comparte workouts y crea rachas con otros luchadores.'
                      : context.tr(
                          "Receive challenges, share workouts, and build streaks with other wrestlers."),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => requireSocialAccount(context, ref),
                  icon: const Icon(Icons.bolt_rounded),
                  label: Text(
                      isEs ? 'Conectar cuenta' : context.tr("Connect account")),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: AppBrandColors.gold,
                    foregroundColor: AppBrandColors.black,
                    textStyle: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectedSocialActivity extends ConsumerWidget {
  const _ConnectedSocialActivity({required this.isEs});

  final bool isEs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final receivedValue = ref.watch(workoutInboxProvider);
    final sentValue = ref.watch(sentWorkoutSharesProvider);
    final statsValue = ref.watch(socialStatsProvider);
    final profiles =
        ref.watch(socialActivityProfilesProvider).asData?.value ?? const {};
    final received = receivedValue.asData?.value ?? const <WorkoutShare>[];
    final sent = sentValue.asData?.value ?? const <WorkoutShare>[];
    final stats = statsValue.asData?.value;

    final receivedActive = _sortedShares(received.where((share) {
      return share.status != WorkoutShareStatus.completed &&
          share.status != WorkoutShareStatus.declined;
    }));
    final sentActive = _sortedShares(sent.where(
      (share) => share.status != WorkoutShareStatus.completed,
    ));
    final completedByMe = _sortedShares(
      received.where((share) => share.status == WorkoutShareStatus.completed),
      completed: true,
    );
    final completedByFriends = _sortedShares(
      sent.where((share) => share.status == WorkoutShareStatus.completed),
      completed: true,
    );
    final loading = (receivedValue.isLoading && !receivedValue.hasValue) ||
        (sentValue.isLoading && !sentValue.hasValue);
    final error = receivedValue.hasError
        ? receivedValue.error
        : sentValue.hasError
            ? sentValue.error
            : null;

    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: _SocialMomentumHero(
              stats: stats,
              waitingCount: receivedActive.length,
              isEs: isEs,
              onFindFriends: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const FriendDiscoveryScreen(),
                ),
              ),
              onOpenTeam: () => showTeamSheet(context, ref),
            ),
          ),
          _SocialActivityTabs(
            receivedCount: receivedActive.length,
            sentCount: sentActive.length,
            completedCount: completedByMe.length,
            friendCompletedCount: completedByFriends.length,
            isEs: isEs,
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null && received.isEmpty && sent.isEmpty
                    ? _SocialLoadError(
                        isEs: isEs,
                        onRetry: () => _refresh(ref),
                      )
                    : TabBarView(
                        children: [
                          _SocialWorkoutList(
                            kind: _SocialListKind.received,
                            shares: receivedActive,
                            profiles: profiles,
                            isEs: isEs,
                            onRefresh: () => _refresh(ref),
                            onOpen: (share) => _openShare(context, share.id),
                            onFindFriends: () => _openFriendDiscovery(context),
                          ),
                          _SocialWorkoutList(
                            kind: _SocialListKind.sent,
                            shares: sentActive,
                            profiles: profiles,
                            isEs: isEs,
                            onRefresh: () => _refresh(ref),
                            onOpen: (share) => _openShare(context, share.id),
                            onFindFriends: () => _openFriendDiscovery(context),
                          ),
                          _SocialWorkoutList(
                            kind: _SocialListKind.completed,
                            shares: completedByMe,
                            profiles: profiles,
                            isEs: isEs,
                            onRefresh: () => _refresh(ref),
                            onOpen: (share) => _openShare(context, share.id),
                            onFindFriends: () => _openFriendDiscovery(context),
                          ),
                          _SocialWorkoutList(
                            kind: _SocialListKind.friendCompleted,
                            shares: completedByFriends,
                            profiles: profiles,
                            isEs: isEs,
                            onRefresh: () => _refresh(ref),
                            onOpen: (share) => _openShare(context, share.id),
                            onFindFriends: () => _openFriendDiscovery(context),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(workoutInboxProvider);
    ref.invalidate(sentWorkoutSharesProvider);
    ref.invalidate(socialStatsProvider);
    ref.invalidate(socialActivityProfilesProvider);
    await Future.wait([
      ref.read(workoutInboxProvider.future),
      ref.read(sentWorkoutSharesProvider.future),
    ]);
  }

  void _openFriendDiscovery(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const FriendDiscoveryScreen()),
    );
  }

  void _openShare(BuildContext context, String shareId) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SharedWorkoutInboxScreen(initialShareId: shareId),
      ),
    );
  }
}

class _SocialMomentumHero extends StatelessWidget {
  const _SocialMomentumHero({
    required this.stats,
    required this.waitingCount,
    required this.isEs,
    required this.onFindFriends,
    required this.onOpenTeam,
  });

  final SocialStats? stats;
  final int waitingCount;
  final bool isEs;
  final VoidCallback onFindFriends;
  final VoidCallback onOpenTeam;

  @override
  Widget build(BuildContext context) {
    final points = stats?.socialProgressPoints ?? 0;
    final streak = stats?.friendWorkoutStreak ?? 0;
    final teamWins = stats?.totalCompletedFriendWorkouts ?? 0;
    final levelPoints = points % 100;
    final milestoneProgress = levelPoints / 100;
    final pointsToMilestone = 100 - levelPoints;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final title = waitingCount > 0
        ? (isEs ? 'Tu equipo te necesita' : context.tr("Your crew needs you"))
        : streak > 0
            ? (isEs
                ? 'Racha de $streak dias'
                : context.tr("{0}-day crew streak", args: [streak]))
            : (isEs
                ? 'Enciende una racha'
                : context.tr("Light your first streak"));
    final subtitle = waitingCount > 0
        ? (isEs
            ? '$waitingCount ${waitingCount == 1 ? 'reto esta listo' : 'retos estan listos'}. Termina uno para proteger la racha.'
            : context.tr("{0} {1} ready. Finish one to protect the streak.",
                args: [
                    waitingCount,
                    waitingCount == 1 ? 'challenge is' : 'challenges are'
                  ]))
        : streak > 0
            ? (isEs
                ? 'Completa un workout con un amigo hoy para extenderla.'
                : context.tr("Complete a friend workout today to extend it."))
            : (isEs
                ? 'Comparte un workout y crea impulso juntos.'
                : context.tr("Share a workout and build momentum together."));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, entrance, child) => Transform.scale(
        scale: 0.96 + (0.04 * entrance),
        child: Opacity(opacity: entrance.clamp(0, 1), child: child),
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppBrandColors.black,
              Color(0xFF211317),
              AppBrandColors.redDark,
            ],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: AppBrandColors.gold.withValues(alpha: 0.34),
          ),
          boxShadow: [
            BoxShadow(
              color: AppBrandColors.red.withValues(alpha: 0.22),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -54,
              top: -62,
              child: Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppBrandColors.red.withValues(alpha: 0.18),
                ),
              ),
            ),
            Positioned(
              left: -34,
              bottom: -56,
              child: Container(
                width: 126,
                height: 126,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppBrandColors.gold.withValues(alpha: 0.09),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.74),
                      fontSize: 11,
                      height: 1.22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isEs
                              ? '$pointsToMilestone XP para la proxima meta'
                              : context.tr("{0} XP to the next crew goal",
                                  args: [pointsToMilestone]),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        context.tr("{0}/100 XP", args: [levelPoints]),
                        style: const TextStyle(
                          color: AppBrandColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _CrewXpTrack(
                    progress: milestoneProgress,
                    reduceMotion: reduceMotion,
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppBrandColors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppBrandColors.gold.withValues(alpha: 0.17),
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: _CrewMetric(
                              icon: Icons.local_fire_department_rounded,
                              value: '$streak',
                              label: isEs ? 'RACHA' : context.tr("DAY STREAK"),
                              color: const Color(0xFFFFA928),
                            ),
                          ),
                          const VerticalDivider(
                            color: Colors.white12,
                            width: 1,
                          ),
                          Expanded(
                            child: _CrewMetric(
                              icon: Icons.bolt_rounded,
                              value: '$points',
                              label: context.tr("TOTAL XP"),
                              color: AppBrandColors.gold,
                            ),
                          ),
                          const VerticalDivider(
                            color: Colors.white12,
                            width: 1,
                          ),
                          Expanded(
                            child: _CrewMetric(
                              icon: Icons.emoji_events_rounded,
                              value: '$teamWins',
                              label:
                                  isEs ? 'VICTORIAS' : context.tr("TEAM WINS"),
                              color: const Color(0xFF7FB2FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: FilledButton.icon(
                          key: const Key('social-hero-primary-action'),
                          onPressed: waitingCount > 0
                              ? () =>
                                  DefaultTabController.of(context).animateTo(0)
                              : onFindFriends,
                          icon: Icon(
                            waitingCount > 0
                                ? Icons.play_arrow_rounded
                                : Icons.person_add_alt_1_rounded,
                          ),
                          label: Text(
                            waitingCount > 0
                                ? (isEs
                                    ? 'ABRIR RETO'
                                    : context.tr("OPEN CHALLENGE"))
                                : (isEs
                                    ? 'BUSCAR COMPANERO'
                                    : context.tr("FIND A PARTNER")),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(43),
                            backgroundColor: AppBrandColors.red,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                color: AppBrandColors.redDark,
                                width: 2,
                              ),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.35,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: onOpenTeam,
                          icon: const Icon(Icons.groups_rounded, size: 19),
                          label:
                              Text(isEs ? 'MI EQUIPO' : context.tr("MY TEAM")),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(43),
                            foregroundColor: AppBrandColors.goldLight,
                            side: BorderSide(
                              color:
                                  AppBrandColors.gold.withValues(alpha: 0.68),
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SocialActivityTabs extends StatelessWidget {
  const _SocialActivityTabs({
    required this.receivedCount,
    required this.sentCount,
    required this.completedCount,
    required this.friendCompletedCount,
    required this.isEs,
  });

  final int receivedCount;
  final int sentCount;
  final int completedCount;
  final int friendCompletedCount;
  final bool isEs;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: TabBar(
        labelPadding: EdgeInsets.zero,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerHeight: 1,
        tabs: [
          _ActivityTab(
            icon: Icons.inbox_rounded,
            label: isEs ? 'Recibidos' : context.tr("Received"),
            count: receivedCount,
          ),
          _ActivityTab(
            icon: Icons.send_rounded,
            label: isEs ? 'Enviados' : context.tr("Sent"),
            count: sentCount,
          ),
          _ActivityTab(
            icon: Icons.check_circle_rounded,
            label: isEs ? 'Listos' : context.tr("Completed"),
            count: completedCount,
          ),
          _ActivityTab(
            icon: Icons.celebration_rounded,
            label: isEs ? 'Amigos' : context.tr("Friend done"),
            count: friendCompletedCount,
          ),
        ],
      ),
    );
  }
}

class _ActivityTab extends StatelessWidget {
  const _ActivityTab({
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: 58,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18),
              if (count > 0) ...[
                const SizedBox(width: 3),
                Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppBrandColors.red,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

enum _SocialListKind { received, sent, completed, friendCompleted }

class _SocialWorkoutList extends StatelessWidget {
  const _SocialWorkoutList({
    required this.kind,
    required this.shares,
    required this.profiles,
    required this.isEs,
    required this.onRefresh,
    required this.onOpen,
    required this.onFindFriends,
  });

  final _SocialListKind kind;
  final List<WorkoutShare> shares;
  final Map<String, SocialUserProfile> profiles;
  final bool isEs;
  final Future<void> Function() onRefresh;
  final ValueChanged<WorkoutShare> onOpen;
  final VoidCallback onFindFriends;

  @override
  Widget build(BuildContext context) {
    if (shares.isEmpty) {
      return _SocialEmptyState(
        kind: kind,
        isEs: isEs,
        onRefresh: onRefresh,
        onFindFriends: onFindFriends,
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        key: PageStorageKey(kind.name),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        itemCount: shares.length,
        separatorBuilder: (_, __) => const SizedBox(height: 9),
        itemBuilder: (context, index) {
          final share = shares[index];
          final friendUid = kind == _SocialListKind.received ||
                  kind == _SocialListKind.completed
              ? share.senderUid
              : share.recipientUid;
          return _SocialWorkoutCard(
            share: share,
            friend: profiles[friendUid],
            kind: kind,
            isEs: isEs,
            index: index,
            onTap: () => onOpen(share),
          );
        },
      ),
    );
  }
}

class _SocialWorkoutCard extends StatelessWidget {
  const _SocialWorkoutCard({
    required this.share,
    required this.friend,
    required this.kind,
    required this.isEs,
    required this.index,
    required this.onTap,
  });

  final WorkoutShare share;
  final SocialUserProfile? friend;
  final _SocialListKind kind;
  final bool isEs;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final accent = _kindColor(kind);
    final snapshot = share.workoutSnapshot;
    return TweenAnimationBuilder<double>(
      key: ValueKey('social-card-${share.id}'),
      tween: Tween(begin: 0, end: 1),
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: 380 + (index.clamp(0, 5) * 55)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, 10 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                _FriendAvatar(profile: friend, color: accent),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEs ? snapshot.titleEs : snapshot.titleEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _friendLine(context, kind, friend?.displayName, isEs),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: [
                          _MiniFact(
                            icon: Icons.timer_outlined,
                            text: _duration(context, snapshot.durationSeconds),
                          ),
                          _MiniFact(
                            icon: Icons.speed_rounded,
                            text: isEs
                                ? 'Nivel ${snapshot.difficulty}'
                                : context.tr("Level {0}",
                                    args: [snapshot.difficulty]),
                          ),
                          _MiniFact(
                            icon: Icons.schedule_rounded,
                            text: _shortDate(
                              context,
                              share.completedAt ?? share.sentAt,
                              isEs,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_kindIcon(kind), color: accent, size: 18),
                    ),
                    const SizedBox(height: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialEmptyState extends StatelessWidget {
  const _SocialEmptyState({
    required this.kind,
    required this.isEs,
    required this.onRefresh,
    required this.onFindFriends,
  });

  final _SocialListKind kind;
  final bool isEs;
  final Future<void> Function() onRefresh;
  final VoidCallback onFindFriends;

  @override
  Widget build(BuildContext context) {
    final copy = _emptyCopy(context, kind, isEs);
    return LayoutBuilder(
      builder: (context, constraints) => RefreshIndicator(
        onRefresh: onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: _kindColor(kind).withValues(alpha: 0.11),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _kindIcon(kind),
                      color: _kindColor(kind),
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    copy.$1,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    copy.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: onFindFriends,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(
                        isEs ? 'Buscar amigos' : context.tr("Find wrestlers")),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialLoadError extends StatelessWidget {
  const _SocialLoadError({required this.isEs, required this.onRetry});

  final bool isEs;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 46),
            const SizedBox(height: 12),
            Text(
              isEs
                  ? 'No pudimos cargar Social'
                  : context.tr("Could not load Social"),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(isEs ? 'Reintentar' : context.tr("Try again")),
            ),
          ],
        ),
      ),
    );
  }
}

class _SocialMark extends StatelessWidget {
  const _SocialMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppBrandColors.red, Color(0xFFFF6A3D)],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppBrandColors.red.withValues(alpha: 0.3),
            blurRadius: 14,
          ),
        ],
      ),
      child: Icon(Icons.groups_rounded, color: Colors.white, size: size * 0.55),
    );
  }
}

class _CrewXpTrack extends StatelessWidget {
  const _CrewXpTrack({
    required this.progress,
    required this.reduceMotion,
  });

  final double progress;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final markerLeft = (constraints.maxWidth * value - 11)
                .clamp(0.0, constraints.maxWidth - 22);
            return SizedBox(
              key: const Key('social-momentum-progress'),
              height: 20,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 13,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white10),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: value,
                    child: Container(
                      height: 13,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFC800), Color(0xFFFFE873)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: AppBrandColors.gold.withValues(alpha: 0.32),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (value > 0.03)
                    Positioned(
                      left: markerLeft,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFB800),
                          size: 17,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CrewMetric extends StatelessWidget {
  const _CrewMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 4),
            Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.62),
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.45,
          ),
        ),
      ],
    );
  }
}

class _FriendAvatar extends StatelessWidget {
  const _FriendAvatar({required this.profile, required this.color});

  final SocialUserProfile? profile;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final photoUrl = profile?.photoUrl?.trim();
    final fallback = Container(
      color: color.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, color: color),
    );
    return ClipOval(
      child: SizedBox(
        width: 46,
        height: 46,
        child: photoUrl == null || photoUrl.isEmpty
            ? fallback
            : Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

class _MiniFact extends StatelessWidget {
  const _MiniFact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 3),
        Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

List<WorkoutShare> _sortedShares(
  Iterable<WorkoutShare> source, {
  bool completed = false,
}) {
  final shares = source.toList(growable: false);
  shares.sort((a, b) {
    final aDate = completed ? a.completedAt ?? a.sentAt : a.sentAt;
    final bDate = completed ? b.completedAt ?? b.sentAt : b.sentAt;
    return (bDate ?? DateTime(0)).compareTo(aDate ?? DateTime(0));
  });
  return shares;
}

Color _kindColor(_SocialListKind kind) => switch (kind) {
      _SocialListKind.received => AppBrandColors.red,
      _SocialListKind.sent => AppBrandColors.blue,
      _SocialListKind.completed => const Color(0xFF1B8F5A),
      _SocialListKind.friendCompleted => AppBrandColors.goldDark,
    };

IconData _kindIcon(_SocialListKind kind) => switch (kind) {
      _SocialListKind.received => Icons.inbox_rounded,
      _SocialListKind.sent => Icons.send_rounded,
      _SocialListKind.completed => Icons.check_circle_rounded,
      _SocialListKind.friendCompleted => Icons.celebration_rounded,
    };

String _friendLine(
  BuildContext context,
  _SocialListKind kind,
  String? displayName,
  bool isEs,
) {
  final name = displayName?.trim().isNotEmpty == true
      ? displayName!.trim()
      : (isEs ? 'Un luchador' : context.tr("A wrestler"));
  return switch (kind) {
    _SocialListKind.received =>
      isEs ? '$name te reto' : context.tr("{0} challenged you", args: [name]),
    _SocialListKind.sent =>
      isEs ? 'Enviado a $name' : context.tr("Sent to {0}", args: [name]),
    _SocialListKind.completed => isEs
        ? 'Reto de $name completado'
        : context.tr("Completed {0}’s challenge", args: [name]),
    _SocialListKind.friendCompleted => isEs
        ? '$name termino tu workout'
        : context.tr("{0} finished your workout", args: [name]),
  };
}

(String, String) _emptyCopy(
    BuildContext context, _SocialListKind kind, bool isEs) {
  if (isEs) {
    return switch (kind) {
      _SocialListKind.received => (
          'No hay retos esperando',
          'Cuando un amigo te envie un workout, aparecera aqui.'
        ),
      _SocialListKind.sent => (
          'Pon a prueba a tu equipo',
          'Comparte un workout para iniciar una racha juntos.'
        ),
      _SocialListKind.completed => (
          'Tu primera victoria espera',
          'Completa un workout recibido para llenar este espacio.'
        ),
      _SocialListKind.friendCompleted => (
          'Haz que tu equipo se mueva',
          'Los workouts que tus amigos terminen apareceran aqui.'
        ),
    };
  }
  return switch (kind) {
    _SocialListKind.received => (
        context.tr("No challenges waiting"),
        context.tr("When a friend sends you a workout, it will land here.")
      ),
    _SocialListKind.sent => (
        context.tr("Put your crew to the test"),
        context.tr("Share a workout to start building a streak together.")
      ),
    _SocialListKind.completed => (
        context.tr("Your first win is waiting"),
        context.tr("Complete a received workout to fill this space.")
      ),
    _SocialListKind.friendCompleted => (
        context.tr("Get your crew moving"),
        context.tr("Workouts your friends finish will show up here.")
      ),
  };
}

String _duration(BuildContext context, int seconds) {
  final minutes = seconds ~/ 60;
  final remainder = seconds % 60;
  if (AppLanguageScope.languageOf(context) == 'ru') {
    if (minutes == 0) return '$remainder с';
    if (remainder == 0) return '$minutes мин';
    return '$minutes мин $remainder с';
  }
  if (minutes == 0) return '${remainder}s';
  if (remainder == 0) return '${minutes}m';
  return '${minutes}m ${remainder}s';
}

String _shortDate(BuildContext context, DateTime? date, bool isEs) {
  if (date == null) return isEs ? 'Ahora' : context.tr("Now");
  final local = date.toLocal();
  final now = DateTime.now();
  final day = DateTime(local.year, local.month, local.day);
  final today = DateTime(now.year, now.month, now.day);
  final difference = today.difference(day).inDays;
  if (difference == 0) return isEs ? 'Hoy' : context.tr("Today");
  if (difference == 1) return isEs ? 'Ayer' : context.tr("Yesterday");
  final monthsEn = [
    context.tr("Jan"),
    context.tr("Feb"),
    context.tr("Mar"),
    context.tr("Apr"),
    context.tr("May"),
    context.tr("Jun"),
    context.tr("Jul"),
    context.tr("Aug"),
    context.tr("Sep"),
    context.tr("Oct"),
    context.tr("Nov"),
    context.tr("Dec"),
  ];
  const monthsEs = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final month = (isEs ? monthsEs : monthsEn)[local.month - 1];
  if (AppLanguageScope.languageOf(context) == 'ru') {
    return '${local.day} $month';
  }
  return '$month ${local.day}';
}
