part of '../training_dashboard.dart';

class _RecordingsHero extends StatefulWidget {
  final List<SavedWorkoutVideo> recordings;
  final Badge? latestBadge;
  final bool isEs;
  final VoidCallback onStartRecordedDrill;
  final bool loading;
  final bool error;

  const _RecordingsHero({
    required this.recordings,
    required this.latestBadge,
    required this.isEs,
    required this.onStartRecordedDrill,
    this.loading = false,
    this.error = false,
  });

  @override
  State<_RecordingsHero> createState() => _RecordingsHeroState();
}

class _RecordingsHeroState extends State<_RecordingsHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _entrance;
  late final Animation<double> _rewardGlow;
  bool _animationConfigured = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    );
    _entrance = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _rewardGlow = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.25), weight: 55),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationConfigured) return;
    _animationConfigured = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = widget.recordings.fold<int>(
      0,
      (sum, video) => sum + video.durationSeconds,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final entrance = _entrance.value;
        final glow = _rewardGlow.value;
        return Opacity(
          opacity: _controller.value.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.96 + (0.04 * entrance),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppBrandColors.black,
                    Color(0xFF101A2B),
                    Color(0xFF22141A),
                  ],
                  stops: [0, 0.76, 1],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppBrandColors.gold.withValues(alpha: 0.3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppBrandColors.red.withValues(
                      alpha: 0.16 + (0.12 * glow),
                    ),
                    blurRadius: 24 + (10 * glow),
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  const Positioned(
                    right: -36,
                    top: -44,
                    child: _HeroGlowOrb(
                      size: 132,
                      color: AppBrandColors.blue,
                    ),
                  ),
                  Positioned(
                    left: -44,
                    bottom: -58,
                    child: _HeroGlowOrb(
                      size: 126,
                      color: AppBrandColors.gold.withValues(alpha: 0.7),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _LatestBadgeBanner(
                          badge: widget.latestBadge,
                          isEs: widget.isEs,
                          glow: glow,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _VaultStat(
                                label: widget.isEs
                                    ? context.tr("Videos")
                                    : context.tr("Videos"),
                                value: widget.loading || widget.error
                                    ? '--'
                                    : '${widget.recordings.length}',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _VaultStat(
                                label:
                                    widget.isEs ? 'Tiempo' : context.tr("Time"),
                                value: widget.loading || widget.error
                                    ? '--'
                                    : _formatDurationCompact(totalSeconds),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: widget.onStartRecordedDrill,
                          icon: const Icon(Icons.fiber_manual_record_rounded),
                          label: Text(
                            widget.isEs
                                ? 'Grabar review'
                                : context.tr("Record Review"),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                            backgroundColor: AppBrandColors.red,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.35,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroGlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _HeroGlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.12),
      ),
    );
  }
}

class _LatestBadgeBanner extends StatelessWidget {
  final Badge? badge;
  final bool isEs;
  final double glow;

  const _LatestBadgeBanner({
    required this.badge,
    required this.isEs,
    required this.glow,
  });

  @override
  Widget build(BuildContext context) {
    final title = (badge == null ? null : context.tr(badge!.displayTitle)) ??
        (isEs
            ? 'Tu primer badge te espera'
            : context.tr("Your first badge is waiting"));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: AppBrandColors.gold.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppBrandColors.gold.withValues(alpha: 0.3 + (0.18 * glow)),
        ),
        boxShadow: glow <= 0
            ? null
            : [
                BoxShadow(
                  color: AppBrandColors.gold.withValues(alpha: 0.12 * glow),
                  blurRadius: 16 * glow,
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppBrandColors.gold.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: BadgeArtwork(badge: badge, width: 36, height: 36),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge == null
                      ? (isEs
                          ? 'SIGUIENTE RECOMPENSA'
                          : context.tr("NEXT REWARD"))
                      : (isEs
                          ? 'ULTIMO BADGE GANADO'
                          : context.tr("LAST BADGE EARNED")),
                  style: const TextStyle(
                    color: AppBrandColors.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppBrandColors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                if (badge?.earnedByPercent case final percent?) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${_formatBadgeAchievementPercent(percent)} '
                    '${isEs ? 'de luchadores' : context.tr("of wrestlers")}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppBrandColors.white.withValues(alpha: 0.72),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (badge != null)
            const Icon(
              Icons.auto_awesome_rounded,
              color: AppBrandColors.gold,
              size: 19,
            ),
        ],
      ),
    );
  }
}

class _SavedRecordingList extends ConsumerWidget {
  final List<SavedWorkoutVideo> recordings;
  final bool isEs;

  const _SavedRecordingList({
    required this.recordings,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        for (final video in recordings) ...[
          _SavedRecordingTile(
            video: video,
            isEs: isEs,
            onPlay: () => _openRecording(context, ref, video, isEs),
            onShare: () => _shareRecording(context, ref, video, isEs),
            onDelete: () => _confirmDeleteRecording(context, ref, video, isEs),
          ),
          if (video != recordings.last) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SavedRecordingTile extends StatelessWidget {
  final SavedWorkoutVideo video;
  final bool isEs;
  final VoidCallback onPlay;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  const _SavedRecordingTile({
    required this.video,
    required this.isEs,
    required this.onPlay,
    required this.onShare,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: isEs ? 'Reproducir video' : context.tr("Play video"),
            child: Material(
              color: AppBrandColors.black,
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPlay,
                child: SizedBox(
                  width: 70,
                  height: 76,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: _SavedRecordingThumbnail(video: video),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.46),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            _clock(video.duration),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatRecordingDate(context, video.createdAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _RecordingPill(
                      icon: Icons.timer,
                      text: _clock(video.duration),
                    ),
                    _RecordingPill(
                      icon: Icons.campaign,
                      text: context
                          .tr("{0} callouts", args: [video.calloutsCompleted]),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              IconButton(
                tooltip: isEs ? 'Compartir' : context.tr("Share"),
                onPressed: onShare,
                icon: const Icon(Icons.ios_share),
                color: AppBrandColors.blue,
              ),
              IconButton(
                tooltip: isEs ? 'Eliminar' : context.tr("Delete"),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                color: AppBrandColors.red,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedRecordingThumbnail extends StatelessWidget {
  final SavedWorkoutVideo video;

  const _SavedRecordingThumbnail({required this.video});

  @override
  Widget build(BuildContext context) {
    final thumbnailPath = video.thumbnailPath;
    if (thumbnailPath == null) return const _RecordingThumbnailFallback();

    return Image.file(
      File(thumbnailPath),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => const _RecordingThumbnailFallback(),
    );
  }
}

class _RecordingThumbnailFallback extends StatelessWidget {
  const _RecordingThumbnailFallback();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppBrandColors.red.withValues(alpha: 0.82),
            AppBrandColors.black,
            AppBrandColors.blue.withValues(alpha: 0.82),
          ],
        ),
      ),
    );
  }
}

class _EmptyRecordingLibrary extends StatelessWidget {
  final bool isEs;
  final VoidCallback onStartRecordedDrill;

  const _EmptyRecordingLibrary({
    required this.isEs,
    required this.onStartRecordedDrill,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrandColors.blueLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppBrandColors.blue.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          const Icon(Icons.video_library, color: AppBrandColors.blue, size: 42),
          const SizedBox(height: 8),
          Text(
            isEs ? 'Sin videos de review' : context.tr("No review videos yet"),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppBrandColors.blue,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            isEs
                ? 'Tu proximo drill grabado aparecera aqui.'
                : context
                    .tr("Your next recorded drill review will show up here."),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onStartRecordedDrill,
            icon: const Icon(Icons.fiber_manual_record),
            label: Text(isEs ? 'Grabar ahora' : context.tr("Record Review")),
          ),
        ],
      ),
    );
  }
}

class _RecordingError extends StatelessWidget {
  final bool isEs;
  final VoidCallback onRetry;

  const _RecordingError({
    required this.isEs,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrandColors.redLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppBrandColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isEs
                  ? 'No se pudieron cargar los videos.'
                  : context.tr("Saved videos could not be loaded."),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            tooltip: isEs ? 'Reintentar' : context.tr("Retry"),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}

class _VaultStat extends StatelessWidget {
  final String label;
  final String value;

  const _VaultStat({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppBrandColors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppBrandColors.gold,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppBrandColors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordingPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RecordingPill({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppBrandColors.blue),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _ProgressReveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final double distance;
  final double scaleFrom;

  const _ProgressReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.distance = 16,
    this.scaleFrom = 0.98,
  });

  @override
  State<_ProgressReveal> createState() => _ProgressRevealState();
}

class _ProgressRevealState extends State<_ProgressReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  Timer? _startTimer;
  bool _configured = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 560),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }

    _startTimer = Timer(widget.delay, () {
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
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final value = _animation.value;
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, widget.distance * (1 - value)),
            child: Transform.scale(
              scale: widget.scaleFrom + ((1 - widget.scaleFrom) * value),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _ProgressCommandCenter extends StatelessWidget {
  final int todayReps;
  final int streak;
  final Set<String> activeWorkoutDateKeys;
  final Badge? nextBadge;
  final VoidCallback onStartTraining;
  final bool isEs;

  const _ProgressCommandCenter({
    required this.todayReps,
    required this.streak,
    required this.activeWorkoutDateKeys,
    required this.nextBadge,
    required this.onStartTraining,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context) {
    final todayPct = (todayReps / _dailyRepGoal).clamp(0.0, 1.0).toDouble();
    final badge = nextBadge;
    final goalComplete = todayReps >= _dailyRepGoal;
    final remainingToday = math.max(0, _dailyRepGoal - todayReps);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final now = DateTime.now();
    final completedWorkoutToday = activeWorkoutDateKeys.contains(
      TrainingProgress.dateKey(now),
    );
    final trainingCtaLabel = progressTrainingCtaLabel(
      languageCode: AppLanguageScope.languageOf(context),
      streak: streak,
      completedWorkoutToday: completedWorkoutToday,
      isEs: isEs,
      now: now,
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppBrandColors.black,
            Color(0xFF18100D),
            Color(0xFF240B0B),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppBrandColors.gold.withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: AppBrandColors.red.withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppBrandColors.red, Color(0xFFFF7043)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppBrandColors.red.withValues(alpha: 0.35),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEs ? 'IMPULSO DE HOY' : context.tr("TODAY'S MOMENTUM"),
                      style: const TextStyle(
                        color: AppBrandColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      goalComplete
                          ? (isEs
                              ? 'Meta superada'
                              : context.tr("Goal crushed"))
                          : (isEs
                              ? 'Construye tu impulso'
                              : context.tr("Build your momentum")),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppBrandColors.white,
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 54),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: AppBrandColors.gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppBrandColors.gold.withValues(alpha: 0.34),
                  ),
                ),
                child: FittedBox(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppBrandColors.gold,
                        size: 19,
                      ),
                      Text(
                        '$streak',
                        style: const TextStyle(
                          color: AppBrandColors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                      Text(
                        isEs ? 'DÍAS' : context.tr("DAYS"),
                        style: TextStyle(
                          color: AppBrandColors.white.withValues(alpha: 0.62),
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppBrandColors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppBrandColors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEs
                                ? 'META DIARIA DE REPS'
                                : context.tr("DAILY REP GOAL"),
                            style: const TextStyle(
                              color: AppBrandColors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            goalComplete
                                ? (isEs
                                    ? 'Sigue sumando. Todo cuenta.'
                                    : context
                                        .tr("Keep stacking. Every rep counts."))
                                : (isEs
                                    ? '$remainingToday reps para encender la meta'
                                    : context.tr("{0} reps to ignite the goal",
                                        args: [remainingToday])),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                                  AppBrandColors.white.withValues(alpha: 0.66),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: todayReps.toDouble()),
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 850),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Text(
                        '${value.round()} / $_dailyRepGoal',
                        style: const TextStyle(
                          color: AppBrandColors.gold,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                WorkoutProgressBar(
                  key: const Key('daily-goal-progress'),
                  value: todayPct,
                  minHeight: 10,
                  color: AppBrandColors.gold,
                  backgroundColor: AppBrandColors.white.withValues(alpha: 0.14),
                  animationDelay: const Duration(milliseconds: 120),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppBrandColors.gold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppBrandColors.gold.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppBrandColors.gold.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: AppBrandColors.gold,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEs
                            ? 'SIGUIENTE RECOMPENSA'
                            : context.tr("NEXT REWARD"),
                        style: const TextStyle(
                          color: AppBrandColors.gold,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.9,
                        ),
                      ),
                      Text(
                        badge == null
                            ? (isEs
                                ? 'Sigue sumando reps y workouts'
                                : context.tr("Keep stacking reps and workouts"))
                            : _badgeChaseLine(context, badge),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppBrandColors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppBrandColors.gold,
                  size: 18,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _WeeklyStreakTracker(
            activeWorkoutDateKeys: activeWorkoutDateKeys,
            isEs: isEs,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('progress-training-cta'),
            onPressed: onStartTraining,
            icon: const Icon(Icons.play_arrow_rounded, size: 24),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(trainingCtaLabel),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              backgroundColor: AppBrandColors.red,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.45,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyStreakTracker extends StatelessWidget {
  final Set<String> activeWorkoutDateKeys;
  final bool isEs;

  const _WeeklyStreakTracker({
    required this.activeWorkoutDateKeys,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context) {
    final today = _dateOnly(DateTime.now());
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final days = [
      for (var index = 0; index < 7; index++)
        weekStart.add(Duration(days: index)),
    ];
    final activeDays = days
        .where(
          (day) =>
              activeWorkoutDateKeys.contains(TrainingProgress.dateKey(day)),
        )
        .length;
    final progress = activeDays / 7;
    final labels = isEs
        ? const ['L', 'M', 'X', 'J', 'V', 'S', 'D']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Semantics(
      label: isEs
          ? 'Progreso semanal de racha: $activeDays de 7 dias'
          : context
              .tr("Weekly streak progress: {0} of 7 days", args: [activeDays]),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppBrandColors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppBrandColors.gold.withValues(alpha: 0.22),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppBrandColors.gold,
                  size: 19,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    isEs ? 'RACHA SEMANAL' : context.tr("WEEKLY STREAK"),
                    style: const TextStyle(
                      color: AppBrandColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppBrandColors.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$activeDays / 7',
                    style: const TextStyle(
                      color: AppBrandColors.gold,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            WorkoutProgressBar(
              key: const Key('weekly-streak-progress'),
              value: progress,
              minHeight: 8,
              color: AppBrandColors.gold,
              backgroundColor: AppBrandColors.white.withValues(alpha: 0.13),
              animationDelay: const Duration(milliseconds: 180),
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                for (var index = 0; index < days.length; index++)
                  Expanded(
                    child: _ProgressReveal(
                      delay: Duration(milliseconds: 260 + (index * 65)),
                      distance: 5,
                      scaleFrom: 0.58,
                      child: _StreakDayNode(
                        label: labels[index],
                        isActive: activeWorkoutDateKeys.contains(
                          TrainingProgress.dateKey(days[index]),
                        ),
                        isToday: TrainingProgress.dateKey(days[index]) ==
                            TrainingProgress.dateKey(today),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakDayNode extends StatelessWidget {
  final String label;
  final bool isActive;
  final bool isToday;

  const _StreakDayNode({
    required this.label,
    required this.isActive,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 480),
          curve: Curves.easeOutBack,
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: isActive
                ? AppBrandColors.gold
                : AppBrandColors.white.withValues(alpha: 0.09),
            shape: BoxShape.circle,
            border: Border.all(
              color: isToday
                  ? AppBrandColors.red
                  : isActive
                      ? AppBrandColors.goldLight
                      : AppBrandColors.white.withValues(alpha: 0.12),
              width: isToday ? 2.5 : 1,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: AppBrandColors.gold.withValues(alpha: 0.3),
                      blurRadius: 9,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            isActive
                ? Icons.local_fire_department_rounded
                : isToday
                    ? Icons.circle
                    : Icons.circle_outlined,
            size: isActive ? 18 : 10,
            color: isActive
                ? AppBrandColors.red
                : isToday
                    ? AppBrandColors.red
                    : AppBrandColors.white.withValues(alpha: 0.35),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            color: isToday
                ? AppBrandColors.gold
                : AppBrandColors.white.withValues(alpha: 0.7),
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _MomentumStrip extends StatelessWidget {
  final int streak;
  final int totalCallouts;
  final int totalTrainingMinutes;
  final int earnedBadges;
  final bool isEs;

  const _MomentumStrip({
    required this.streak,
    required this.totalCallouts,
    required this.totalTrainingMinutes,
    required this.earnedBadges,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context) {
    final stats = [
      _MiniStatData(
        label: isEs ? 'Racha' : context.tr("Streak"),
        value: streak,
        suffix: isEs ? 'dias' : context.tr("days"),
        color: AppBrandColors.gold,
        icon: Icons.local_fire_department,
      ),
      _MiniStatData(
        label: isEs ? 'Comandos' : context.tr("Callouts"),
        value: totalCallouts,
        suffix: isEs ? 'total' : context.tr("total"),
        color: AppBrandColors.blue,
        icon: Icons.campaign,
      ),
      _MiniStatData(
        label: isEs ? 'Minutos' : context.tr("Minutes"),
        value: totalTrainingMinutes,
        suffix: isEs ? 'total' : context.tr("total"),
        color: AppBrandColors.red,
        icon: Icons.timer,
      ),
      _MiniStatData(
        label: isEs ? context.tr("Badges") : context.tr("Badges"),
        value: earnedBadges,
        suffix: isEs ? 'ganados' : context.tr("earned"),
        color: AppBrandColors.goldDark,
        icon: Icons.workspace_premium,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 4 : 2;
        final width = (constraints.maxWidth - ((columns - 1) * 10)) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var index = 0; index < stats.length; index++)
              SizedBox(
                width: width,
                child: _ProgressReveal(
                  delay: Duration(milliseconds: 70 + (index * 75)),
                  distance: 8,
                  scaleFrom: 0.92,
                  child: _MomentumTile(stat: stats[index]),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MoveProgressList extends StatelessWidget {
  final List<_ProgressMetric> metrics;

  const _MoveProgressList({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            _MoveProgressRow(
              metric: metrics[i],
              animationDelay: Duration(milliseconds: 60 * i),
            ),
            if (i != metrics.length - 1)
              Divider(
                height: 1,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
          ],
        ],
      ),
    );
  }
}

class _MoveProgressRow extends StatelessWidget {
  final _ProgressMetric metric;
  final Duration animationDelay;

  const _MoveProgressRow({
    required this.metric,
    required this.animationDelay,
  });

  @override
  Widget build(BuildContext context) {
    final color = metric.colorFor(context);
    final pct = metric.target == 0
        ? 0.0
        : (metric.current / metric.target).clamp(0.0, 1.0).toDouble();
    final remaining = math.max(0, metric.target - metric.current);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(metric.icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(metric.label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                    Text(
                      '${(pct * 100).round()}%',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                WorkoutProgressBar(
                  value: pct,
                  minHeight: 7,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.12),
                  animationDelay: animationDelay,
                ),
                const SizedBox(height: 5),
                Text(
                  context.tr("{0} / {1}{2}  {3}{4} left", args: [
                    _formatNumber(metric.current),
                    _formatNumber(metric.target),
                    metric.unitSuffix,
                    _formatNumber(remaining),
                    metric.unitSuffix
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakSeasonGrid extends StatelessWidget {
  final TrainingProgress progress;
  final BadgeProgressState badgeState;
  final Badge? nextStreakBadge;
  final _WeeklyStats weekly;
  final bool isEs;

  const _StreakSeasonGrid({
    required this.progress,
    required this.badgeState,
    required this.nextStreakBadge,
    required this.weekly,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context) {
    final totalWorkouts = _resolvedWorkoutTotal(progress, badgeState.stats);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < 620;
        final children = [
          _StreakPanel(
            streak: math.max(
              progress.currentStreak(),
              badgeState.stats.currentStreak,
            ),
            nextStreakBadge: nextStreakBadge,
            noPauseWorkouts: badgeState.stats.noPauseWorkoutCount,
            totalWorkouts: totalWorkouts,
            isEs: isEs,
          ),
          _SeasonPanel(
            weekly: weekly,
            totalWorkouts: totalWorkouts,
            isEs: isEs,
          ),
        ];

        if (stack) {
          return Column(
            children: [
              children[0],
              const SizedBox(height: 12),
              children[1],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: children[0]),
            const SizedBox(width: 12),
            Expanded(child: children[1]),
          ],
        );
      },
    );
  }
}

class _StreakPanel extends StatelessWidget {
  final int streak;
  final Badge? nextStreakBadge;
  final int noPauseWorkouts;
  final int totalWorkouts;
  final bool isEs;

  const _StreakPanel({
    required this.streak,
    required this.nextStreakBadge,
    required this.noPauseWorkouts,
    required this.totalWorkouts,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context) {
    final target = nextStreakBadge?.targetProgress ?? math.max(streak, 1);
    final pct =
        target == 0 ? 1.0 : (streak / target).clamp(0.0, 1.0).toDouble();
    final daysLeft = math.max(0, target - streak);

    return _PanelShell(
      title: isEs ? 'Rachas' : context.tr("Streaks"),
      icon: Icons.local_fire_department,
      color: AppBrandColors.gold,
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: TweenAnimationBuilder<double>(
                  key: const Key('streak-ring-animation'),
                  tween: Tween(begin: 0, end: pct),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 820),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => _ChaseRing(
                    progress: value,
                    rawProgress: value,
                    color: AppBrandColors.gold,
                    icon: Icons.local_fire_department,
                    isComplete: daysLeft == 0 && streak > 0,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak ${isEs ? 'dias' : context.tr("days")}',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nextStreakBadge == null
                          ? (isEs
                              ? 'Racha maxima'
                              : context.tr("Max streak ladder"))
                          : '$daysLeft ${isEs ? 'dias para' : context.tr("days to")} '
                              '${context.tr(nextStreakBadge!.displayTitle)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _PanelStat(
                  label: isEs ? 'Sin pausa' : context.tr("No pause"),
                  value: _formatNumber(noPauseWorkouts),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PanelStat(
                  label: isEs ? context.tr("Workouts") : context.tr("Workouts"),
                  value: _formatNumber(totalWorkouts),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SeasonPanel extends StatelessWidget {
  final _WeeklyStats weekly;
  final int totalWorkouts;
  final bool isEs;

  const _SeasonPanel({
    required this.weekly,
    required this.totalWorkouts,
    required this.isEs,
  });

  @override
  Widget build(BuildContext context) {
    final weeklyAverage = weekly.averageReps.round();

    return _PanelShell(
      key: const Key('season-stats-panel'),
      title: isEs ? 'Temporada' : context.tr("Season Stats"),
      icon: Icons.emoji_events,
      color: AppBrandColors.blue,
      trailing: _PanelHeroStat(
        key: const Key('season-workouts-hero'),
        label: isEs ? 'Workouts de temporada' : context.tr("Season workouts"),
        value: _formatNumber(totalWorkouts),
        color: AppBrandColors.blue,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _PanelStat(
                  label: isEs ? 'Semana' : context.tr("Week reps"),
                  value: _formatNumber(weekly.totalReps),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PanelStat(
                  label: isEs ? 'Promedio' : context.tr("Avg/day"),
                  value: _formatNumber(weeklyAverage),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyStatsPanel extends StatefulWidget {
  final _WeeklyStats weekly;
  final bool isEs;

  const _WeeklyStatsPanel({
    required this.weekly,
    required this.isEs,
  });

  @override
  State<_WeeklyStatsPanel> createState() => _WeeklyStatsPanelState();
}

class _WeeklyStatsPanelState extends State<_WeeklyStatsPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _animationConfigured = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1650),
      vsync: this,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationConfigured) return;
    _animationConfigured = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _phase(
    double timeline,
    double begin,
    double end, {
    Curve curve = Curves.easeOutCubic,
  }) {
    final progress =
        ((timeline - begin) / (end - begin)).clamp(0.0, 1.0).toDouble();
    return curve.transform(progress);
  }

  @override
  Widget build(BuildContext context) {
    final maxReps = math.max(1, widget.weekly.bestReps);

    return _PanelShell(
      title: widget.isEs ? 'Semana' : context.tr("Weekly Stats"),
      icon: Icons.calendar_view_week,
      color: AppBrandColors.red,
      child: AnimatedBuilder(
        key: const Key('weekly-stats-animation'),
        animation: _controller,
        builder: (context, _) {
          final timeline = _controller.value;
          final totalProgress = _phase(timeline, 0, 0.38);
          final activeProgress = _phase(timeline, 0.06, 0.44);
          final bestProgress = _phase(timeline, 0.12, 0.5);
          final celebrationPhase = _phase(
            timeline,
            0.7,
            1,
            curve: Curves.linear,
          );
          final celebrationPulse = math.sin(celebrationPhase * math.pi);

          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _WeeklyStatReveal(
                      progress: totalProgress,
                      child: _PanelStat(
                        label: widget.isEs
                            ? context.tr("Total")
                            : context.tr("Total"),
                        value: _formatNumber(
                          (widget.weekly.totalReps * totalProgress).round(),
                        ),
                        valueKey: const Key('weekly-total-value'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _WeeklyStatReveal(
                      progress: activeProgress,
                      child: _PanelStat(
                        label: widget.isEs
                            ? 'Dias activos'
                            : context.tr("Active days"),
                        value:
                            '${(widget.weekly.activeDays * activeProgress).round()}/7',
                        valueKey: const Key('weekly-active-days-value'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _WeeklyStatReveal(
                      progress: bestProgress,
                      child: _PanelStat(
                        label:
                            widget.isEs ? 'Mejor dia' : context.tr("Best day"),
                        value: _formatNumber(
                          (widget.weekly.bestReps * bestProgress).round(),
                        ),
                        valueKey: const Key('weekly-best-day-value'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                key: const Key('weekly-bars-animation'),
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var index = 0;
                      index < widget.weekly.days.length;
                      index++) ...[
                    Expanded(
                      child: _WeeklyBar(
                        key: ValueKey('weekly-bar-$index'),
                        fillKey: ValueKey('weekly-bar-fill-$index'),
                        day: widget.weekly.days[index],
                        maxReps: maxReps,
                        isBest: widget.weekly.days[index].reps > 0 &&
                            widget.weekly.days[index].reps ==
                                widget.weekly.bestReps,
                        animationProgress: _phase(
                          timeline,
                          0.2 + (index * 0.045),
                          0.66 + (index * 0.045),
                          curve: Curves.easeOutBack,
                        ),
                        celebrationPulse: celebrationPulse,
                      ),
                    ),
                    if (index != widget.weekly.days.length - 1)
                      const SizedBox(width: 7),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WeeklyStatReveal extends StatelessWidget {
  final double progress;
  final Widget child;

  const _WeeklyStatReveal({
    required this.progress,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: progress.clamp(0.0, 1.0).toDouble(),
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - progress)),
        child: Transform.scale(
          scale: 0.94 + (0.06 * progress),
          child: child,
        ),
      ),
    );
  }
}

class _WeeklyBar extends StatelessWidget {
  final Key fillKey;
  final _WeeklyDay day;
  final int maxReps;
  final bool isBest;
  final double animationProgress;
  final double celebrationPulse;

  const _WeeklyBar({
    super.key,
    required this.fillKey,
    required this.day,
    required this.maxReps,
    required this.isBest,
    required this.animationProgress,
    required this.celebrationPulse,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (day.reps / maxReps).clamp(0.0, 1.0).toDouble();
    final height = 4 + ((14 + (pct * 54)) * animationProgress);
    final isToday = TrainingProgress.dateKey(day.date) ==
        TrainingProgress.dateKey(DateTime.now());
    final color = isToday
        ? AppBrandColors.red
        : isBest
            ? AppBrandColors.goldDark
            : AppBrandColors.blue;
    final highlight = isBest ? celebrationPulse : 0.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Opacity(
          opacity: animationProgress.clamp(0.0, 1.0).toDouble(),
          child: Text(
            day.reps == 0 ? '' : _formatNumber(day.reps),
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isToday ? AppBrandColors.red : null,
                ),
          ),
        ),
        const SizedBox(height: 4),
        Transform.scale(
          alignment: Alignment.bottomCenter,
          scaleX: 1 + (0.07 * highlight),
          scaleY: 1 + (0.04 * highlight),
          child: Container(
            key: fillKey,
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [color, Color.lerp(color, Colors.white, 0.18)!],
              ),
              borderRadius: BorderRadius.circular(6),
              border: isBest
                  ? Border.all(
                      color: AppBrandColors.goldLight.withValues(
                        alpha: 0.45 + (0.45 * highlight),
                      ),
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(
                    alpha: day.reps > 0 ? 0.2 + (0.34 * highlight) : 0.05,
                  ),
                  blurRadius: 10 + (12 * highlight),
                  spreadRadius: 2 * highlight,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _dayInitial(context, day.date),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: isToday
                    ? AppBrandColors.red
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _PanelShell extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget? trailing;
  final Widget child;

  const _PanelShell({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 10),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PanelHeroStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _PanelHeroStat({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            value,
            key: const Key('season-workouts-value'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _PanelStat extends StatelessWidget {
  final String label;
  final String value;
  final Key? valueKey;

  const _PanelStat({
    required this.label,
    required this.value,
    this.valueKey,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              key: valueKey,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MomentumTile extends StatelessWidget {
  final _MiniStatData stat;

  const _MomentumTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('momentum-${stat.label}'),
      tween: Tween(begin: 0, end: 1),
      duration:
          disableAnimations ? Duration.zero : const Duration(milliseconds: 720),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final animatedValue = (stat.value * value).round();
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: stat.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: stat.color.withValues(alpha: 0.14)),
          ),
          child: Row(
            children: [
              Transform.scale(
                scale: 0.72 + (0.28 * value),
                child: Icon(stat.icon, color: stat.color, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stat.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: stat.color,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_formatNumber(animatedValue)} ${stat.suffix}',
                        maxLines: 1,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStatData {
  final String label;
  final int value;
  final String suffix;
  final Color color;
  final IconData icon;

  const _MiniStatData({
    required this.label,
    required this.value,
    required this.suffix,
    required this.color,
    required this.icon,
  });
}

class _WeeklyStats {
  final List<_WeeklyDay> days;
  final int totalReps;
  final int activeDays;
  final int bestReps;
  final double averageReps;

  const _WeeklyStats({
    required this.days,
    required this.totalReps,
    required this.activeDays,
    required this.bestReps,
    required this.averageReps,
  });
}

class _WeeklyDay {
  final DateTime date;
  final int reps;

  const _WeeklyDay({
    required this.date,
    required this.reps,
  });
}

class _DashboardHeader extends ConsumerStatefulWidget {
  final TrainingProgress progress;
  final bool isEs;

  const _DashboardHeader({
    required this.progress,
    required this.isEs,
  });

  @override
  ConsumerState<_DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends ConsumerState<_DashboardHeader>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  Timer? _midnightTimer;
  late final AnimationController _entranceController;
  late final Animation<double> _cardReveal;
  late final Animation<double> _trophyReveal;
  late final Animation<double> _headlineReveal;
  late final Animation<double> _detailsReveal;
  late final Animation<double> _firstPillReveal;
  late final Animation<double> _secondPillReveal;
  late final Animation<double> _glowAnimation;
  bool _entranceConfigured = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      duration: const Duration(milliseconds: 1350),
      vsync: this,
    );
    _cardReveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0, 0.34, curve: Curves.easeOutCubic),
    );
    _trophyReveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.08, 0.55, curve: Curves.elasticOut),
    );
    _headlineReveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.18, 0.52, curve: Curves.easeOutCubic),
    );
    _detailsReveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.32, 0.62, curve: Curves.easeOutCubic),
    );
    _firstPillReveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.45, 0.76, curve: Curves.easeOutBack),
    );
    _secondPillReveal = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.55, 0.86, curve: Curves.easeOutBack),
    );
    _glowAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 42),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 58),
    ]).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.18, 1, curve: Curves.easeInOut),
      ),
    );
    WidgetsBinding.instance.addObserver(this);
    _scheduleNextDay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entranceConfigured) return;
    _entranceConfigured = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceController.value = 1;
    } else {
      _entranceController.forward();
    }
  }

  void _scheduleNextDay() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(tomorrow.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleNextDay();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _scheduleNextDay();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  Widget _staggeredReveal(
    Animation<double> animation,
    Widget child, {
    double verticalOffset = 10,
  }) {
    final value = animation.value.clamp(0.0, 1.0);
    return Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, verticalOffset * (1 - value)),
        child: child,
      ),
    );
  }

  String _headline(SeasonCountdown? countdown, bool loaded) {
    if (countdown == null) {
      return !loaded
          ? (widget.isEs
              ? 'Cargando temporada...'
              : context.tr("Loading season..."))
          : (widget.isEs
              ? 'Selecciona tu estado'
              : context.tr("Choose your state"));
    }
    if (countdown.isToday) {
      if (countdown.phase == SeasonCountdownPhase.postseasonEnd) {
        return widget.isEs
            ? 'La postemporada terminó'
            : context.tr("Post Season is Over");
      }
      return widget.isEs
          ? '¡Hoy es el día! ¡Buena suerte!'
          : context.tr("Today's the Day. Good luck!");
    }
    final days = countdown.daysRemaining;
    if (widget.isEs) {
      final label = switch (countdown.phase) {
        SeasonCountdownPhase.seasonStart => 'La temporada empieza',
        SeasonCountdownPhase.postseasonStart => 'La postemporada empieza',
        SeasonCountdownPhase.postseasonEnd => 'La postemporada termina',
      };
      return '$label en $days ${days == 1 ? 'día' : 'días'}';
    }
    final label = switch (countdown.phase) {
      SeasonCountdownPhase.seasonStart => 'Season starts',
      SeasonCountdownPhase.postseasonStart => 'Post Season starts',
      SeasonCountdownPhase.postseasonEnd => 'Post Season ends',
    };
    return '$label in $days ${days == 1 ? 'day' : 'days'}';
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = ref.watch(onboardingProvider);
    final stateName = onboarding.profile?.stateName;
    final countdown =
        stateName != null && seasonDatesByState.containsKey(stateName)
            ? countdownForState(stateName, DateTime.now())
            : null;
    final todayReps = widget.progress.repsForDate(DateTime.now());
    final streak = widget.progress.currentStreak();
    final pct = (todayReps / _dailyRepGoal).clamp(0.0, 1.0);

    return FadeTransition(
      key: const Key('home-season-countdown-card'),
      opacity: _cardReveal,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(_cardReveal),
        child: AnimatedBuilder(
          animation: _entranceController,
          builder: (context, _) => Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppBrandColors.black, Color(0xFF17120B)],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppBrandColors.gold.withValues(
                  alpha: 0.16 + (0.22 * _glowAnimation.value),
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppBrandColors.gold.withValues(
                    alpha: 0.08 + (0.18 * _glowAnimation.value),
                  ),
                  blurRadius: 14 + (16 * _glowAnimation.value),
                  spreadRadius: 1 + (2 * _glowAnimation.value),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Transform.rotate(
                      angle: -0.06 * (1 - _trophyReveal.value),
                      child: Transform.scale(
                        scale: 0.72 + (0.28 * _trophyReveal.value),
                        child: SizedBox.square(
                          dimension: 46,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppBrandColors.gold,
                                        AppBrandColors.goldDark,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppBrandColors.gold.withValues(
                                          alpha: 0.2 +
                                              (0.35 * _glowAnimation.value),
                                        ),
                                        blurRadius:
                                            8 + (12 * _glowAnimation.value),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events,
                                    color: AppBrandColors.black,
                                    size: 27,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: -4,
                                top: -5,
                                child: Opacity(
                                  opacity: _glowAnimation.value.clamp(0.0, 1.0),
                                  child: Transform.scale(
                                    scale: 0.55 + (0.65 * _glowAnimation.value),
                                    child: const Icon(
                                      Icons.auto_awesome_rounded,
                                      color: AppBrandColors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _staggeredReveal(
                        _headlineReveal,
                        Text(
                          _headline(countdown, onboarding.loaded),
                          maxLines: 2,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: AppBrandColors.white,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (countdown != null) ...[
                  const SizedBox(height: 6),
                  _staggeredReveal(
                    _detailsReveal,
                    Text(
                      '$stateName • ${_formatShortDate(context, countdown.targetDate)}',
                      style: const TextStyle(
                        color: AppBrandColors.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (onboarding.loaded &&
                    countdown == null &&
                    onboarding.profile != null) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: widget.isEs
                          ? 'Seleccionar estado'
                          : context.tr("Select state"),
                      filled: true,
                      fillColor: AppBrandColors.white,
                      border: const OutlineInputBorder(),
                    ),
                    dropdownColor: AppBrandColors.white,
                    items: [
                      for (final name in seasonDatesByState.keys)
                        DropdownMenuItem(value: name, child: Text(name)),
                    ],
                    onChanged: (name) {
                      if (name != null) {
                        unawaited(ref
                            .read(onboardingProvider.notifier)
                            .setStateName(name));
                      }
                    },
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _staggeredReveal(
                      _firstPillReveal,
                      _HeaderPill(
                        icon: Icons.flag,
                        text: widget.isEs
                            ? 'Meta de hoy: $_dailyRepGoal reps'
                            : context.tr("Today's goal: {0} reps",
                                args: [_dailyRepGoal]),
                      ),
                    ),
                    _staggeredReveal(
                      _secondPillReveal,
                      _HeaderPill(
                        icon: Icons.local_fire_department,
                        text: widget.isEs
                            ? 'Racha actual: $streak dias'
                            : context
                                .tr("Current streak: {0} days", args: [streak]),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _staggeredReveal(
                  _secondPillReveal,
                  WorkoutProgressBar(
                    key: const Key('home-season-goal-progress'),
                    value: pct,
                    minHeight: 8,
                    color: AppBrandColors.gold,
                    backgroundColor:
                        AppBrandColors.white.withValues(alpha: 0.18),
                    animationDelay: const Duration(milliseconds: 650),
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

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HeaderPill({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppBrandColors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppBrandColors.gold),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                color: AppBrandColors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  final bool isEs;
  final bool loading;
  final WorkoutPreset preset;
  final VoidCallback? onStartMission;
  final VoidCallback onBrowseWorkouts;
  final VoidCallback onSendWorkout;
  final VoidCallback onOpenSharedWorkouts;
  final int unreadSharedWorkoutCount;
  final VoidCallback onCustomizeDrill;

  const _MissionCard({
    required this.isEs,
    required this.loading,
    required this.preset,
    required this.onStartMission,
    required this.onBrowseWorkouts,
    required this.onSendWorkout,
    required this.onOpenSharedWorkouts,
    required this.unreadSharedWorkoutCount,
    required this.onCustomizeDrill,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrandColors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppBrandColors.gold.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: AppBrandColors.red.withValues(alpha: 0.16),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppBrandColors.red,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.flash_on, color: AppBrandColors.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isEs ? 'Mision de hoy' : context.tr("Today's mission"),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppBrandColors.gold,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            preset.title(
                languageCode: AppLanguageScope.languageOf(context), isEs: isEs),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppBrandColors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            preset.purpose(
                languageCode: AppLanguageScope.languageOf(context), isEs: isEs),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppBrandColors.white.withValues(alpha: 0.74),
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MissionPill(
                icon: Icons.timer,
                text: preset.durationLabel(
                    languageCode: AppLanguageScope.languageOf(context),
                    isEs: isEs),
              ),
              _MissionPill(
                icon: Icons.speed,
                text: isEs
                    ? 'Nivel ${preset.difficultyLabel(isEs: isEs)}'
                    : context.tr("Level {0}",
                        args: [preset.difficultyLabel(isEs: isEs)]),
              ),
              _MissionPill(
                icon: Icons.bolt,
                text: isEs
                    ? '${preset.calloutIds.length} comandos'
                    : context
                        .tr("{0} callouts", args: [preset.calloutIds.length]),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            preset.calloutListLabel(
                languageCode: AppLanguageScope.languageOf(context), isEs: isEs),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppBrandColors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: loading ? null : onStartMission,
            icon: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(
              isEs
                  ? 'Iniciar mision de hoy'
                  : context.tr("Start Today's Mission"),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
              backgroundColor: AppBrandColors.red,
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MissionActionButton(
                  onPressed: onBrowseWorkouts,
                  icon: Icons.view_carousel,
                  label: context.tr("Workouts"),
                  foregroundColor: AppBrandColors.gold,
                  borderColor: AppBrandColors.gold,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MissionActionButton(
                  onPressed: onSendWorkout,
                  icon: Icons.send_rounded,
                  label: isEs ? 'Enviar' : context.tr("Send"),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _MissionActionButton(
                  onPressed: onOpenSharedWorkouts,
                  icon: Icons.move_to_inbox_outlined,
                  label: isEs ? 'Recibidos' : context.tr("Shared"),
                  unreadCount: unreadSharedWorkoutCount,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onCustomizeDrill,
              icon: const Icon(Icons.tune, size: 18),
              label: Text(
                  isEs ? 'Personalizar drill' : context.tr("Customize drill")),
              style: TextButton.styleFrom(
                foregroundColor: AppBrandColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionActionButton extends StatelessWidget {
  const _MissionActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.unreadCount = 0,
    this.foregroundColor = AppBrandColors.white,
    this.borderColor,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final int unreadCount;
  final Color foregroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        foregroundColor: foregroundColor,
        side: BorderSide(
          color: borderColor ?? AppBrandColors.white.withValues(alpha: 0.34),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MissionActionIcon(icon: icon, unreadCount: unreadCount),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionActionIcon extends StatelessWidget {
  const _MissionActionIcon({required this.icon, required this.unreadCount});

  final IconData icon;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final displayCount = unreadCount > 99 ? '99+' : '$unreadCount';
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, size: 20),
        if (unreadCount > 0)
          Positioned(
            top: -9,
            right: -14,
            child: Semantics(
              label:
                  context.tr("{0} unread shared workouts", args: [unreadCount]),
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AppBrandColors.red,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  displayCount,
                  style: const TextStyle(
                    color: AppBrandColors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MissionPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MissionPill({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppBrandColors.redLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppBrandColors.redDark),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                color: AppBrandColors.redDark,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
    );
  }
}

class _ProgressGrid extends StatelessWidget {
  final List<_ProgressMetric> metrics;

  const _ProgressGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 640 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: metrics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: columns == 4 ? 0.86 : 0.78,
          ),
          itemBuilder: (context, index) {
            return _ProgressReveal(
              delay: Duration(milliseconds: 60 + (index * 90)),
              distance: 10,
              scaleFrom: 0.9,
              child: _ProgressChaseCard(metric: metrics[index]),
            );
          },
        );
      },
    );
  }
}

class _ProgressChaseCard extends StatelessWidget {
  final _ProgressMetric metric;

  const _ProgressChaseCard({required this.metric});

  @override
  Widget build(BuildContext context) {
    final color = metric.colorFor(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final rawPct = metric.target == 0
        ? 0.0
        : (metric.current / metric.target).clamp(0.0, 1.0).toDouble();
    final visualPct = rawPct >= 1.0 ? 1.0 : 0.03 + (rawPct * 0.97);
    final remaining = math.max(0, metric.target - metric.current);
    final isComplete = rawPct >= 1.0;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: isComplete ? 0.48 : 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isComplete ? 0.18 : 0.08),
            blurRadius: isComplete ? 18 : 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(metric.icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(metric.label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.03, end: visualPct),
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 760),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return _ChaseRing(
                    progress: value,
                    rawProgress: rawPct,
                    color: color,
                    icon: metric.icon,
                    isComplete: isComplete,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${_formatNumber(metric.current)} / ${_formatNumber(metric.target)}${metric.unitSuffix}',
              maxLines: 1,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              isComplete
                  ? context.tr("Complete")
                  : context.tr("{0}{1} left",
                      args: [_formatNumber(remaining), metric.unitSuffix]),
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChaseRing extends StatelessWidget {
  final double progress;
  final double rawProgress;
  final Color color;
  final IconData icon;
  final bool isComplete;

  const _ChaseRing({
    required this.progress,
    required this.rawProgress,
    required this.color,
    required this.icon,
    required this.isComplete,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ChaseRingPainter(
                progress: progress,
                color: color,
                trackColor: color.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.4
                        : 0.13),
                isComplete: isComplete,
              ),
            ),
          ),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: 18),
                    Text(
                      '${(rawProgress * 100).clamp(0, 100).round()}%',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChaseRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final bool isComplete;

  const _ChaseRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.isComplete,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.shortestSide * 0.11;
    final inset = strokeWidth / 2 + 2;
    final rect = Offset(inset, inset) &
        Size(size.width - inset * 2, size.height - inset * 2);
    const gap = math.pi / 4;
    const startAngle = -math.pi / 2 + gap / 2;
    const trackSweep = math.pi * 2 - gap;
    final sweep = trackSweep * progress.clamp(0.0, 1.0);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    // A tiny starter arc should not look larger because of round caps and
    // the endpoint marker. Keep those embellishments for longer arcs.
    final smallArc = progress <= 0.05;
    final progressCap = smallArc ? StrokeCap.butt : StrokeCap.round;
    final glowPaint = Paint()
      ..color = color.withValues(alpha: isComplete ? 0.32 : 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 7
      ..strokeCap = progressCap
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + trackSweep,
        colors: [
          color.withValues(alpha: 0.72),
          color,
          AppBrandColors.gold,
          color,
        ],
        stops: const [0.0, 0.46, 0.78, 1.0],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = progressCap;

    canvas.drawArc(rect, startAngle, trackSweep, false, trackPaint);
    canvas.drawArc(rect, startAngle, sweep, false, glowPaint);
    canvas.drawArc(rect, startAngle, sweep, false, progressPaint);

    if (smallArc) return;

    final endAngle = startAngle + sweep;
    final radius = rect.width / 2;
    final center = rect.center;
    final end = Offset(
      center.dx + math.cos(endAngle) * radius,
      center.dy + math.sin(endAngle) * radius,
    );
    canvas.drawCircle(end, strokeWidth * 0.45, Paint()..color = Colors.white);
    canvas.drawCircle(end, strokeWidth * 0.28, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ChaseRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isComplete != isComplete;
  }
}

class _ProgressMetric {
  final String label;
  final int current;
  final int target;
  final IconData icon;
  final Color color;
  final String unitSuffix;

  const _ProgressMetric({
    required this.label,
    required this.current,
    required this.target,
    required this.icon,
    required this.color,
    this.unitSuffix = '',
  });

  Color colorFor(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark &&
        color == AppBrandColors.black) {
      return const Color(0xFFE2E8F0);
    }
    return color;
  }
}

List<_ProgressMetric> _masteryMetrics(
  TrainingProgress progress,
  BadgeStats stats,
) {
  int timedMinutes(String id) {
    final badgeMinutes = (stats.timedSecondsByCallout[id] ?? 0) ~/ 60;
    if (id == 'stance') {
      return math.max(progress.stanceMinutes, badgeMinutes);
    }
    return badgeMinutes;
  }

  return [
    _ProgressMetric(
      label: 'Shots',
      current: progress.calloutCount('shot'),
      target: 1000,
      icon: Icons.sports_mma,
      color: AppBrandColors.red,
    ),
    _ProgressMetric(
      label: 'Sprawls',
      current: progress.calloutCount('sprawl'),
      target: 1000,
      icon: Icons.keyboard_double_arrow_down,
      color: AppBrandColors.blue,
    ),
    _ProgressMetric(
      label: 'Stance Time',
      current: timedMinutes('stance'),
      target: 1000,
      icon: Icons.accessibility_new,
      color: AppBrandColors.goldDark,
      unitSuffix: ' min',
    ),
    _ProgressMetric(
      label: 'Fakes',
      current: progress.calloutCount('fake'),
      target: 1000,
      icon: Icons.bolt,
      color: AppBrandColors.black,
    ),
    _ProgressMetric(
      label: 'Down Blocks',
      current: progress.calloutCount('down_block'),
      target: 1000,
      icon: Icons.shield,
      color: AppBrandColors.redDark,
    ),
    _ProgressMetric(
      label: 'Circles',
      current: progress.calloutCount('circle'),
      target: 1000,
      icon: Icons.rotate_right,
      color: AppBrandColors.blue,
    ),
    _ProgressMetric(
      label: 'Snap Downs',
      current: progress.calloutCount('snap_down'),
      target: 1000,
      icon: Icons.pan_tool_alt,
      color: AppBrandColors.goldDark,
    ),
    _ProgressMetric(
      label: 'Level Changes',
      current: progress.calloutCount('level_change'),
      target: 1000,
      icon: Icons.swap_vert,
      color: AppBrandColors.red,
    ),
    _ProgressMetric(
      label: 'Handfight Time',
      current: timedMinutes('hand_fight'),
      target: 1000,
      icon: Icons.back_hand,
      color: AppBrandColors.black,
      unitSuffix: ' min',
    ),
    _ProgressMetric(
      label: 'High Knees',
      current: timedMinutes('high_knees'),
      target: 1000,
      icon: Icons.directions_run,
      color: AppBrandColors.blue,
      unitSuffix: ' min',
    ),
    _ProgressMetric(
      label: 'Foot Fire',
      current: timedMinutes('foot_fire'),
      target: 1000,
      icon: Icons.local_fire_department,
      color: AppBrandColors.red,
      unitSuffix: ' min',
    ),
  ];
}

List<_ProgressMetric> _spotlightMasteryMetrics(List<_ProgressMetric> metrics) {
  if (metrics.every((metric) => metric.current == 0)) {
    return metrics.take(4).toList();
  }

  final sorted = [...metrics]..sort((a, b) {
      final aPct = a.target == 0 ? 0.0 : a.current / a.target;
      final bPct = b.target == 0 ? 0.0 : b.current / b.target;
      final pctCompare = bPct.compareTo(aPct);
      if (pctCompare != 0) return pctCompare;
      return (a.target - a.current).compareTo(b.target - b.current);
    });

  return sorted.take(4).toList();
}

List<_ProgressMetric> _coreProgressMetrics(TrainingProgress progress) {
  return [
    _ProgressMetric(
      label: 'Single Legs',
      current: progress.calloutCount('shot'),
      target: 1000,
      icon: Icons.fitness_center,
      color: AppBrandColors.red,
    ),
    _ProgressMetric(
      label: 'Sprawls',
      current: progress.calloutCount('sprawl'),
      target: 1000,
      icon: Icons.arrow_downward,
      color: AppBrandColors.blue,
    ),
    _ProgressMetric(
      label: 'Stance Time',
      current: progress.stanceMinutes,
      target: 1000,
      icon: Icons.timer,
      color: AppBrandColors.goldDark,
      unitSuffix: ' min',
    ),
    _ProgressMetric(
      label: 'Fakes',
      current: progress.calloutCount('fake'),
      target: 1000,
      icon: Icons.bolt,
      color: AppBrandColors.black,
    ),
  ];
}

_WeeklyStats _weeklyStats(TrainingProgress progress, {DateTime? now}) {
  final today = _dateOnly(now ?? DateTime.now());
  final days = [
    for (var offset = 6; offset >= 0; offset--)
      _WeeklyDay(
        date: today.subtract(Duration(days: offset)),
        reps: progress.repsForDate(today.subtract(Duration(days: offset))),
      ),
  ];
  final total = days.fold<int>(0, (sum, day) => sum + day.reps);
  final active = days.where((day) => day.reps > 0).length;
  final best =
      days.fold<int>(0, (maxValue, day) => math.max(maxValue, day.reps));

  return _WeeklyStats(
    days: days,
    totalReps: total,
    activeDays: active,
    bestReps: best,
    averageReps: total / 7,
  );
}

int _resolvedWorkoutTotal(TrainingProgress progress, BadgeStats badgeStats) {
  final progressDates = <String>{
    ...progress.sessionsByDate.keys,
    ...progress.repsByDate.keys,
  };
  final progressTotal = progressDates.fold<int>(0, (total, dateKey) {
    final sessions = math.max(0, progress.sessionsByDate[dateKey] ?? 0);
    final inferredSession = (progress.repsByDate[dateKey] ?? 0) > 0 ? 1 : 0;
    return total + math.max(sessions, inferredSession);
  });
  final datedBadgeTotal = badgeStats.workoutsByDate.values.fold<int>(
    0,
    (total, workouts) => total + math.max(0, workouts),
  );

  return math.max(
    progressTotal,
    math.max(math.max(0, badgeStats.totalWorkouts), datedBadgeTotal),
  );
}

Badge? _nextProgressBadge(List<Badge> badges) {
  final candidates = badges
      .where(
          (badge) => !badge.isUnlocked && !badge.isPremium && !badge.isSecret)
      .toList()
    ..sort((a, b) {
      final almostCompare =
          (b.isAlmostThere ? 1 : 0).compareTo(a.isAlmostThere ? 1 : 0);
      if (almostCompare != 0) return almostCompare;
      final ratioCompare = b.completionRatio.compareTo(a.completionRatio);
      if (ratioCompare != 0) return ratioCompare;
      return _badgeRemaining(a).compareTo(_badgeRemaining(b));
    });

  return candidates.isEmpty ? null : candidates.first;
}

Badge? _nextBadgeInCategory(List<Badge> badges, BadgeCategory category) {
  final candidates = badges
      .where((badge) => badge.category == category && !badge.isUnlocked)
      .toList()
    ..sort((a, b) => a.targetProgress.compareTo(b.targetProgress));

  return candidates.isEmpty ? null : candidates.first;
}

Future<void> _openRecording(
  BuildContext context,
  WidgetRef ref,
  SavedWorkoutVideo video,
  bool isEs,
) async {
  final messenger = ScaffoldMessenger.of(context);
  if (!await LocalFileStorage.localFileExists(video.path)) {
    await ref.read(savedRecordingsProvider.notifier).deleteVideo(video.id);
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isEs
              ? 'El video ya no existe en este telefono.'
              : context.tr("That video is no longer on this phone."),
        ),
      ),
    );
    return;
  }

  final result = await OpenFilex.open(video.path, type: 'video/mp4');
  if (result.type == ResultType.done) return;

  if (result.type == ResultType.fileNotFound) {
    await ref.read(savedRecordingsProvider.notifier).deleteVideo(video.id);
  }

  if (!context.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        isEs
            ? 'No se pudo abrir el video en este telefono.'
            : context.tr("Could not open this video on this phone."),
      ),
    ),
  );
}

Future<void> _shareRecording(
  BuildContext context,
  WidgetRef ref,
  SavedWorkoutVideo video,
  bool isEs,
) async {
  if (!await requireConnectedFeatureEligibility(context, ref) ||
      !context.mounted) {
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  if (!await LocalFileStorage.localFileExists(video.path)) {
    await ref.read(savedRecordingsProvider.notifier).deleteVideo(video.id);
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isEs
              ? 'El video ya no existe en este telefono.'
              : context.tr("That video is no longer on this phone."),
        ),
      ),
    );
    return;
  }

  if (!context.mounted) return;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(video.path)],
      text: context.tr("Snap & Go review video"),
      subject: 'Snap & Go Review',
      sharePositionOrigin: origin,
    ),
  );
}

Future<void> _confirmDeleteRecording(
  BuildContext context,
  WidgetRef ref,
  SavedWorkoutVideo video,
  bool isEs,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(isEs ? 'Eliminar video?' : context.tr("Delete video?")),
        content: Text(
          isEs
              ? 'Este video se quitara de tus grabaciones locales.'
              : context.tr(
                  "This video will be removed from your local review library."),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(isEs ? 'Cancelar' : context.tr("Cancel")),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppBrandColors.red),
            child: Text(isEs ? 'Eliminar' : context.tr("Delete")),
          ),
        ],
      );
    },
  );

  if (confirmed != true) return;
  await ref.read(savedRecordingsProvider.notifier).deleteVideo(video.id);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEs ? 'Video eliminado' : context.tr("Video deleted")),
      ),
    );
  }
}

String _badgeChaseLine(BuildContext context, Badge badge) {
  return context.tr("{0} {1} to {2}", args: [
    _formatNumber(_badgeRemaining(badge)),
    _badgeUnit(context, badge),
    context.tr(badge.displayTitle)
  ]);
}

int _badgeRemaining(Badge badge) {
  return (badge.targetProgress - badge.currentProgress).clamp(0, 1 << 30);
}

String _badgeUnit(BuildContext context, Badge badge) {
  final remaining = _badgeRemaining(badge);
  final plural = remaining == 1 ? '' : 's';
  if (badge.category == BadgeCategory.streak) {
    return context.tr("day{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.timedMastery ||
      badge.iconName == 'timer' ||
      badge.iconName == 'stance' ||
      badge.iconName == 'hand_fight' ||
      badge.iconName == 'high_knees' ||
      badge.iconName == 'foot_fire') {
    return context.tr("minute{0}", args: [plural]);
  }
  if (badge.iconName == 'calories') {
    return context.tr("calorie{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.grind) {
    return context.tr("workout{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.combo) {
    return context.tr("session{0}", args: [plural]);
  }
  return context.tr("rep{0}", args: [plural]);
}

String _formatBadgeAchievementPercent(double value) {
  final percent = value.clamp(0, 100).toDouble();
  if (percent > 0 && percent < 0.1) return '<0.1%';
  if (percent == percent.roundToDouble()) return '${percent.toInt()}%';
  return percent < 10
      ? '${percent.toStringAsFixed(2)}%'
      : '${percent.toStringAsFixed(1)}%';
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

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _formatShortDate(BuildContext context, DateTime date) {
  if (AppLanguageScope.languageOf(context) == 'ru') {
    return '${date.day}.${date.month}.${date.year}';
  }
  return '${date.month}/${date.day}/${date.year}';
}

String _formatRecordingDate(BuildContext context, DateTime date) {
  if (AppLanguageScope.languageOf(context) == 'ru') {
    return '${_formatShortDate(context, date)}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${date.month}/${date.day}/${date.year}  $hour:$minute $suffix';
}

String _formatDurationCompact(int seconds) {
  final duration = Duration(seconds: seconds);
  if (duration.inHours > 0) {
    final minutes = duration.inMinutes.remainder(60);
    return '${duration.inHours}h ${minutes}m';
  }
  return '${duration.inMinutes}m';
}

String _clock(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60);
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String _dayInitial(BuildContext context, DateTime date) {
  if (AppLanguageScope.languageOf(context) == 'ru') {
    return const ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'][date.weekday - 1];
  }
  const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  return labels[date.weekday - 1];
}
