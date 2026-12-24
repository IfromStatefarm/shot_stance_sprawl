part of '../../../../home_screen.dart';

class _TrainControlDock extends StatelessWidget {
  final bool isEs;
  final bool isPro;
  final bool engineRunning;
  final bool recordingEnabled;
  final bool adLibsEnabled;
  final double durationMinutes;
  final int durationMaxMinutes;
  final bool durationLocked;
  final bool showFreeVideoDurationHint;
  final double difficultyValue;
  final String difficultyLabel;
  final bool showDifficultyLockHint;
  final DrillConfig config;
  final VoidCallback onStart;
  final VoidCallback onRecordingTap;
  final VoidCallback onDurationLocked;
  final ValueChanged<double> onDurationChanged;
  final ValueChanged<double> onDifficultyChanged;
  final ValueChanged<bool> onAdLibsChanged;
  final ValueChanged<AdLibSlot> onAdLibSlotTap;

  const _TrainControlDock({
    required this.isEs,
    required this.isPro,
    required this.engineRunning,
    required this.recordingEnabled,
    required this.adLibsEnabled,
    required this.durationMinutes,
    required this.durationMaxMinutes,
    required this.durationLocked,
    required this.showFreeVideoDurationHint,
    required this.difficultyValue,
    required this.difficultyLabel,
    required this.showDifficultyLockHint,
    required this.config,
    required this.onStart,
    required this.onRecordingTap,
    required this.onDurationLocked,
    required this.onDurationChanged,
    required this.onDifficultyChanged,
    required this.onAdLibsChanged,
    required this.onAdLibSlotTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      color: scheme.surface,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onStart,
                      icon: Icon(
                        engineRunning ? Icons.stop : Icons.play_arrow,
                        size: 26,
                      ),
                      label: Text(
                        engineRunning
                            ? (isEs ? 'DETENER' : context.tr("STOP"))
                            : (isEs ? 'INICIAR' : context.tr("START")),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor:
                            engineRunning ? Colors.red : Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _RecordToggleButton(
                    enabled: recordingEnabled,
                    onTap: onRecordingTap,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _CompactSliderControl(
                icon: Icons.timer,
                label: isEs ? 'Duracion' : context.tr("Duration"),
                valueLabel: '${durationMinutes.round()} min',
                value: durationMinutes,
                min: 1,
                max: durationMaxMinutes.toDouble(),
                divisions: durationMaxMinutes - 1,
                isLocked: durationLocked,
                onLockedInteraction: onDurationLocked,
                onChanged: onDurationChanged,
              ),
              if (showFreeVideoDurationHint)
                Padding(
                  padding: const EdgeInsets.only(left: 28, bottom: 4),
                  child: Text(
                    context.tr(
                        "Coach Mode unlocks longer videos, or toggle recording off"),
                    style: const TextStyle(
                      color: AppBrandColors.goldDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              _CompactSliderControl(
                key: const Key('training-difficulty-control'),
                icon: Icons.speed,
                label: isEs ? 'Dificultad' : context.tr("Difficulty"),
                valueLabel: difficultyLabel,
                value: difficultyValue,
                min: 0,
                max: 3,
                divisions: 3,
                onChanged: onDifficultyChanged,
              ),
              if (showDifficultyLockHint)
                Padding(
                  padding: const EdgeInsets.only(left: 28, bottom: 4),
                  child: Text(
                    isEs
                        ? 'Necesitas Coach Mode para la dificultad más alta.'
                        : context.tr(
                            'Coach Mode is needed for the hardest difficulty.'),
                    style: const TextStyle(
                      color: AppBrandColors.goldDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.record_voice_over,
                      size: 18, color: AppBrandColors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEs ? context.tr("Ad libs") : context.tr("Ad libs"),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  Switch(
                    value: adLibsEnabled,
                    onChanged: onAdLibsChanged,
                  ),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: adLibsEnabled
                    ? Padding(
                        key: const ValueKey('ad-lib-row'),
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            for (final slot in AdLibSlots.all) ...[
                              Expanded(
                                child: _AdLibBox(
                                  slot: slot,
                                  isUnlocked: slot.isUnlocked(isPro: isPro),
                                  canCustomize: slot.canCustomize(isPro: isPro),
                                  hasCustomAudio:
                                      slot.canCustomize(isPro: isPro) &&
                                          config.customAdLibAudioPaths
                                              .containsKey(slot.id),
                                  onTap: () => onAdLibSlotTap(slot),
                                ),
                              ),
                              if (slot != AdLibSlots.all.last)
                                const SizedBox(width: 7),
                            ],
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactSliderControl extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final bool isLocked;
  final VoidCallback? onLockedInteraction;
  final ValueChanged<double> onChanged;

  const _CompactSliderControl({
    super.key,
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    this.isLocked = false,
    this.onLockedInteraction,
  });

  @override
  Widget build(BuildContext context) {
    final valueProgress =
        max == min ? 0.0 : ((value - min) / (max - min)).clamp(0.0, 1.0);
    final trackHeight = 3.0 + (5.0 * valueProgress);
    final thumbRadius = 7.0 + (5.0 * valueProgress);

    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 8),
        SizedBox(
          width: 72,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: trackHeight,
              thumbShape: RoundSliderThumbShape(
                enabledThumbRadius: thumbRadius,
                disabledThumbRadius: thumbRadius,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChangeStart: (_) {
                if (isLocked) onLockedInteraction?.call();
              },
              onChanged: (next) {
                if (isLocked) {
                  onLockedInteraction?.call();
                  return;
                }

                onChanged(next);
              },
            ),
          ),
        ),
        SizedBox(
          width: 72,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              valueLabel,
              maxLines: 1,
              style: const TextStyle(
                color: AppBrandColors.blue,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecordToggleButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _RecordToggleButton({
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 64,
        height: 52,
        decoration: BoxDecoration(
          color: enabled ? AppBrandColors.red : Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppBrandColors.red.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              enabled ? Icons.videocam : Icons.videocam_off,
              color: enabled ? Colors.white : Colors.grey[700],
              size: 20,
            ),
            Text(
              context.tr("REC"),
              style: TextStyle(
                color: enabled ? Colors.white : Colors.grey[700],
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdLibBox extends StatelessWidget {
  final AdLibSlot slot;
  final bool isUnlocked;
  final bool canCustomize;
  final bool hasCustomAudio;
  final VoidCallback onTap;

  const _AdLibBox({
    required this.slot,
    required this.isUnlocked,
    required this.canCustomize,
    required this.hasCustomAudio,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = !isUnlocked
        ? Colors.grey
        : hasCustomAudio
            ? AppBrandColors.blue
            : AppBrandColors.goldDark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: isUnlocked
              ? color.withValues(alpha: 0.12)
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isUnlocked ? color : Colors.grey.withValues(alpha: 0.35),
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                '${slot.number}',
                style: TextStyle(
                  color: isUnlocked ? color : Colors.grey,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ),
            if (!isUnlocked || !canCustomize)
              Positioned(
                top: 4,
                right: 4,
                child: Icon(
                  Icons.lock,
                  size: 12,
                  color: isUnlocked ? AppBrandColors.goldDark : Colors.grey,
                ),
              ),
            if (hasCustomAudio)
              const Positioned(
                bottom: 4,
                right: 4,
                child: Icon(
                  Icons.mic,
                  size: 12,
                  color: AppBrandColors.blue,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CalloutToggleScroller extends StatelessWidget {
  final List<Callout> callouts;
  final DrillConfig config;
  final WorkoutPreset dailyMission;
  final bool isEs;
  final VoidCallback onWorkoutsTap;
  final VoidCallback onStartMission;
  final void Function(Callout callout, bool enabled) onToggle;
  final ValueChanged<Callout> onRecordTapped;
  final VoidCallback onAddNewTapped;

  const _CalloutToggleScroller({
    required this.callouts,
    required this.config,
    required this.dailyMission,
    required this.isEs,
    required this.onWorkoutsTap,
    required this.onStartMission,
    required this.onToggle,
    required this.onRecordTapped,
    required this.onAddNewTapped,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      children: [
        _TrainWorkoutAccessCard(
          isEs: isEs,
          dailyMission: dailyMission,
          onTap: onWorkoutsTap,
          onStartMission: onStartMission,
        ),
        const SizedBox(height: 14),
        _CalloutGridWithCue(
          callouts: callouts,
          config: config,
          onToggle: onToggle,
          onRecordTapped: onRecordTapped,
          onAddNewTapped: onAddNewTapped,
        ),
      ],
    );
  }
}

class _TrainWorkoutAccessCard extends StatelessWidget {
  final bool isEs;
  final WorkoutPreset dailyMission;
  final VoidCallback onTap;
  final VoidCallback onStartMission;

  const _TrainWorkoutAccessCard({
    required this.isEs,
    required this.dailyMission,
    required this.onTap,
    required this.onStartMission,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppBrandColors.black,
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: AppBrandColors.gold.withValues(alpha: 0.55)),
          boxShadow: [
            BoxShadow(
              color: AppBrandColors.red.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  child: const Icon(
                    Icons.view_carousel,
                    color: AppBrandColors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEs ? context.tr("Workouts") : context.tr("Workouts"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppBrandColors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isEs
                            ? 'Presets listos para entrenar'
                            : context.tr("Ready-made training presets"),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppBrandColors.white.withValues(alpha: 0.68),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppBrandColors.gold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isEs ? 'Abrir' : context.tr("Open"),
                        style: const TextStyle(
                          color: AppBrandColors.black,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: AppBrandColors.black,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppBrandColors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppBrandColors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEs
                              ? 'Mision de hoy'
                              : context.tr("Today's mission"),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppBrandColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          dailyMission.title(
                              languageCode:
                                  AppLanguageScope.languageOf(context),
                              isEs: isEs),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppBrandColors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _TrainWorkoutPill(
                        icon: Icons.timer,
                        text: dailyMission.durationLabel(
                            languageCode: AppLanguageScope.languageOf(context),
                            isEs: isEs),
                      ),
                      _TrainMissionButton(
                        isEs: isEs,
                        onPressed: onStartMission,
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

class _TrainMissionButton extends StatelessWidget {
  final bool isEs;
  final VoidCallback onPressed;

  const _TrainMissionButton({
    required this.isEs,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppBrandColors.gold,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: const Key('train-daily-mission-start'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            isEs ? 'Iniciar misión' : context.tr("Start Mission"),
            maxLines: 1,
            style: const TextStyle(
              color: AppBrandColors.black,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrainWorkoutPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TrainWorkoutPill({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppBrandColors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppBrandColors.gold),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: AppBrandColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalloutGridWithCue extends StatelessWidget {
  final List<Callout> callouts;
  final DrillConfig config;
  final void Function(Callout callout, bool enabled) onToggle;
  final ValueChanged<Callout> onRecordTapped;
  final VoidCallback onAddNewTapped;

  const _CalloutGridWithCue({
    required this.callouts,
    required this.config,
    required this.onToggle,
    required this.onRecordTapped,
    required this.onAddNewTapped,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const cueWidth = 26.0;
        const spacing = 8.0;
        const aspectRatio = 0.92;
        final columns = constraints.maxWidth >= 560 ? 4 : 3;
        final gridWidth = constraints.maxWidth - cueWidth;
        final tileWidth = (gridWidth - spacing * (columns - 1)) / columns;
        final tileHeight = tileWidth / aspectRatio;
        final totalTiles = callouts.length + 1;
        final rows = (totalTiles / columns).ceil();
        final gridHeight =
            rows * tileHeight + (rows > 0 ? (rows - 1) * spacing : 0);

        return SizedBox(
          height: gridHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: gridWidth,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: spacing,
                    crossAxisSpacing: spacing,
                    childAspectRatio: aspectRatio,
                  ),
                  itemCount: totalTiles,
                  itemBuilder: (context, index) {
                    if (index == callouts.length) {
                      return AddNewCalloutTile(
                        compact: true,
                        onTap: onAddNewTapped,
                      );
                    }

                    final callout = callouts[index];
                    return HomeCalloutTile(
                      compact: true,
                      callout: callout,
                      enabled: config.enabledCalloutIds.contains(callout.id),
                      onChanged: (enabled) => onToggle(callout, enabled),
                      onRecordTapped: () => onRecordTapped(callout),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              const SizedBox(
                width: 18,
                child: CustomPaint(
                  painter: _ScrollCueRailPainter(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScrollCueRailPainter extends CustomPainter {
  const _ScrollCueRailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final linePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.22)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final markerPaint = Paint()
      ..color = AppBrandColors.red
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centerX, 4),
      Offset(centerX, centerY - 18),
      linePaint,
    );
    canvas.drawLine(
      Offset(centerX, centerY + 18),
      Offset(centerX, size.height - 4),
      linePaint,
    );
    canvas.drawCircle(Offset(centerX, centerY), 3.5, markerPaint);
    canvas.drawLine(
      Offset(centerX - 5, centerY + 11),
      Offset(centerX + 5, centerY - 11),
      markerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FadeToast extends StatefulWidget {
  final String message;
  const _FadeToast({required this.message});

  @override
  State<_FadeToast> createState() => _FadeToastState();
}

class _FadeToastState extends State<_FadeToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) _controller.reverse();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          widget.message,
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
