import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';

import 'l10n/app_text.dart';
import 'app_theme.dart';
import 'home_screen.dart';
import 'core/app_interaction_feedback.dart';
import 'core/local_file_storage.dart';
import 'features/account/account.dart';
import 'features/badges/badges.dart';
import 'features/drill/drill.dart';
import 'features/drill/presentation/drill_presentation.dart';
import 'features/recordings/recordings.dart';
import 'features/reviews/app_review_prompt.dart';
import 'features/social/social.dart';

enum _AppReviewPromptAction { rate, later }

class DrillSummaryScreen extends ConsumerStatefulWidget {
  final Duration totalTime;
  final int calloutsCompleted;
  final String? videoPath;
  final DrillConfig configSnapshot;
  final String sessionId;
  final String? workoutShareId;

  const DrillSummaryScreen({
    super.key,
    required this.totalTime,
    required this.calloutsCompleted,
    required this.configSnapshot,
    required this.sessionId,
    this.videoPath,
    this.workoutShareId,
  }) : assert(sessionId.length > 0);

  @override
  ConsumerState<DrillSummaryScreen> createState() => _DrillSummaryScreenState();
}

class _DrillSummaryScreenState extends ConsumerState<DrillSummaryScreen>
    with SingleTickerProviderStateMixin {
  static const _galleryAlbumName = 'Snap & Go Review';

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late final WorkoutSnapshot _completedWorkoutSnapshot;
  var _localRecordingSaveQueued = false;
  var _isSharingWorkout = false;
  var _isReportingSocialCompletion = false;
  var _socialCelebrationShown = false;
  var _isSendingOneBack = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _completedWorkoutSnapshot = workoutSnapshotForCompletedSession(
      widget.configSnapshot,
    );
    _controller.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_runPostWorkoutPrompts());
    });
  }

  Future<void> _runPostWorkoutPrompts() async {
    if (widget.workoutShareId != null) {
      await _reportSharedWorkoutCompletion();
    }
    if (!mounted) return;
    try {
      await _maybeShowAppReviewPrompt();
    } catch (error) {
      debugPrint('[review] Could not prepare the rating prompt: $error');
    }
  }

  Future<void> _maybeShowAppReviewPrompt() async {
    final preferences = await ref.read(sharedPrefsProvider.future);
    final schedule = AppReviewPromptSchedule(preferences);
    final shouldPrompt =
        await schedule.recordCompletedWorkout(widget.sessionId);
    if (!shouldPrompt || !mounted) return;

    final isEs = ref.read(languageProvider) == 'es';
    final action = await showDialog<_AppReviewPromptAction>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          icon: const Icon(
            Icons.star_rounded,
            size: 46,
            color: AppBrandColors.gold,
          ),
          title: Text(
            isEs ? '¿Disfrutas Snap & Go?' : context.tr("Enjoying Snap & Go?"),
            textAlign: TextAlign.center,
          ),
          content: Text(
            isEs
                ? 'Completaste un workout. ¿Quieres calificar la app?'
                : context
                    .tr("You completed a workout. Would you rate the app?"),
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(
                _AppReviewPromptAction.later,
              ),
              child:
                  Text(isEs ? 'Quizás más tarde' : context.tr("Maybe Later")),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(
                _AppReviewPromptAction.rate,
              ),
              child: Text(isEs ? 'Calificar' : context.tr("Rate")),
            ),
          ],
        ),
      ),
    );

    if (action == _AppReviewPromptAction.later) {
      await schedule.postpone();
      return;
    }
    if (action != _AppReviewPromptAction.rate) return;

    try {
      final requester = ref.read(appReviewRequesterProvider);
      if (!await requester.isAvailable()) {
        await schedule.postpone();
        if (mounted) _showRatingUnavailableMessage(isEs: isEs);
        return;
      }
      await requester.requestReview();
      await schedule.markReviewRequested();
    } catch (error) {
      debugPrint('[review] Could not open the native review prompt: $error');
      await schedule.postpone();
      if (mounted) _showRatingUnavailableMessage(isEs: isEs);
    }
  }

  void _showRatingUnavailableMessage({required bool isEs}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEs
              ? 'La calificación no está disponible ahora. Te preguntaremos más tarde.'
              : context.tr(
                  "Rating isn't available right now. We'll ask again later."),
        ),
      ),
    );
  }

  Future<void> _reportSharedWorkoutCompletion() async {
    final shareId = widget.workoutShareId;
    if (shareId == null || _isReportingSocialCompletion) return;
    _isReportingSocialCompletion = true;
    try {
      final repository = ref.read(socialRepositoryProvider);
      await repository.startWorkoutShare(shareId);
      final reward = await repository.completeWorkoutShare(
        shareId,
        WorkoutResultSummary(
          durationSeconds: widget.totalTime.inSeconds,
          calloutsCompleted: widget.calloutsCompleted,
        ),
      );
      if (!mounted) return;
      if (reward.applied && !_socialCelebrationShown) {
        _socialCelebrationShown = true;
        await _showSocialCompletionCelebration(reward);
      }
    } catch (error) {
      if (!mounted) return;
      final isEs = ref.read(languageProvider) == 'es';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accountErrorMessage(error)),
          action: SnackBarAction(
            label: isEs ? 'Reintentar' : context.tr("Retry"),
            onPressed: () => unawaited(_reportSharedWorkoutCompletion()),
          ),
        ),
      );
    } finally {
      _isReportingSocialCompletion = false;
    }
  }

  Future<void> _showSocialCompletionCelebration(
    SocialCompletionReward reward,
  ) async {
    final isEs = ref.read(languageProvider) == 'es';
    final sendBack = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.celebration,
          size: 46,
          color: AppBrandColors.gold,
        ),
        title: Text(
          isEs ? '¡RELEVO COMPLETADO!' : context.tr("RELAY COMPLETE!"),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEs
                  ? '+${reward.pointsAwarded} puntos sociales verificados'
                  : context.tr("+{0} verified social points",
                      args: [reward.pointsAwarded]),
              style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
                    color: AppBrandColors.goldDark,
                    fontWeight: FontWeight.w900,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            _SocialRewardLine(
              icon: Icons.local_fire_department,
              label:
                  isEs ? 'Racha de amigo' : context.tr("Friend Workout Streak"),
              value: '${reward.friendWorkoutStreak}',
            ),
            if (reward.partnerQualified)
              _SocialRewardLine(
                icon: Icons.handshake,
                label: isEs ? 'Racha de pareja' : context.tr("Partner Streak"),
                value: '${reward.partnerStreak}',
              ),
            if (reward.crewQualified)
              _SocialRewardLine(
                icon: Icons.groups,
                label: isEs ? 'Racha de equipo' : context.tr("Crew Streak"),
                value: '${reward.crewStreak}',
              ),
            if (reward.newBadgeIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                isEs
                    ? '${reward.newBadgeIds.length} badge social desbloqueado'
                    : context.tr("{0} social badge unlocked",
                        args: [reward.newBadgeIds.length]),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(isEs ? 'Ahora no' : context.tr("Not Now")),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.reply),
            label:
                Text(isEs ? 'ENVIAR DE VUELTA' : context.tr("SEND ONE BACK")),
          ),
        ],
      ),
    );
    if (sendBack == true && mounted) await _sendOneBack();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveVideoToGallery(
    BuildContext context,
    String? path,
    String lang,
    UserProfile user,
    bool isPro,
  ) async {
    final videoPath = path;
    if (videoPath == null || !LocalFileStorage.localFileExistsSync(videoPath)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(lang == 'es'
                ? 'Video no encontrado'
                : context.tr("Video not found"))),
      );
      return;
    }

    File? namedVideo;
    try {
      namedVideo = await _copyVideoWithGalleryName(
        videoPath,
        user,
        widget.calloutsCompleted,
      );
      await Gal.putVideo(namedVideo.path, album: _galleryAlbumName);
      if (isPro) {
        await ref
            .read(badgeProgressProvider.notifier)
            .recordPremiumRecordingSaved();
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text(lang == 'es'
                ? 'Video guardado en $_galleryAlbumName'
                : context.tr("Video saved to {0}", args: [_galleryAlbumName])),
          ),
        );
      }
    } catch (e) {
      debugPrint("Gallery Save Error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(lang == 'es'
                  ? 'Error al guardar'
                  : context.tr("Error saving video"))),
        );
      }
    } finally {
      await LocalFileStorage.deleteFileIfExists(
        namedVideo,
        debugLabel: 'Temporary Gallery Copy Cleanup Error',
      );
    }
  }

  Future<File> _copyVideoWithGalleryName(
    String sourcePath,
    UserProfile user,
    int calloutsCompleted,
  ) async {
    final fileName = _galleryVideoFileName(
      user,
      calloutsCompleted,
      DateTime.now(),
    );
    final destination = await LocalStoragePaths.galleryExportFile(fileName);
    await LocalFileStorage.deleteFileIfExists(destination);

    return File(sourcePath).copy(destination.path);
  }

  String _galleryVideoFileName(
    UserProfile user,
    int calloutsCompleted,
    DateTime savedAt,
  ) {
    return SavedWorkoutVideoFileNames.fileName(
      userName: user.teamName,
      calloutsCompleted: calloutsCompleted,
      savedAt: savedAt,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);
    final config = widget.configSnapshot;
    final lang = ref.watch(languageProvider);
    final isPro = ref.watch(isProProvider);
    final nextChases = ref.watch(homeBadgeChasesProvider);

    final burned = estimateWorkoutCalories(
      weightLbs: user.weightLbs,
      duration: widget.totalTime,
      intensityMet: config.metValue,
    );

    final effectiveVideoPath = widget.videoPath;
    if (effectiveVideoPath != null &&
        LocalFileStorage.localFileExistsSync(effectiveVideoPath)) {
      _queueLocalRecordingSave(effectiveVideoPath);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              const SizedBox(height: 20),
              _buildHeader(lang, user),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      _buildStatsRow(lang),
                      const SizedBox(height: 18),

                      WorkoutBadgeSummary(isEs: lang == 'es'),

                      if (nextChases.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _NextChaseCard(
                          badge: nextChases.first,
                          calloutsCompleted: widget.calloutsCompleted,
                          lang: lang,
                        ),
                      ],

                      const SizedBox(height: 30),

                      _buildCaloriesCard(burned, lang),

                      const SizedBox(height: 30),

                      // FIX: Safe state protection if branding failed or was locked
                      if (effectiveVideoPath != null &&
                          LocalFileStorage.localFileExistsSync(
                              effectiveVideoPath))
                        _buildVideoCard(
                          context,
                          effectiveVideoPath,
                          lang,
                          user,
                          isPro,
                        )
                      else if (!isPro && config.videoEnabled)
                        _buildFailedBrandingCard(lang)
                    ],
                  ),
                ),
              ),
              _buildFooterButtons(context, lang),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String lang, UserProfile user) {
    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.grey[300],
          backgroundImage: user.profileImageUrl != null
              ? FileImage(File(user.profileImageUrl!))
              : null,
          child: user.profileImageUrl == null
              ? const Icon(Icons.person, size: 50)
              : null,
        ),
        const SizedBox(height: 12),
        Text(
          user.teamName ?? (lang == 'es' ? 'Luchador' : context.tr("Wrestler")),
          style:
              const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        Text(
          lang == 'es'
              ? 'ENTRENAMIENTO TERMINADO!'
              : context.tr("WORKOUT FINISHED!"),
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: Theme.of(context).primaryColor,
              ),
        ),
      ],
    );
  }

  void _queueLocalRecordingSave(String path) {
    if (_localRecordingSaveQueued) return;
    _localRecordingSaveQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(savedRecordingsProvider.notifier).saveWorkoutVideo(
              sourcePath: path,
              duration: widget.totalTime,
              calloutsCompleted: widget.calloutsCompleted,
              userName: ref.read(userProfileProvider).teamName,
            ),
      );
    });
  }

  Widget _buildStatsRow(String lang) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _statItem(widget.calloutsCompleted.toString(),
            lang == 'es' ? 'Comandos' : context.tr("Callouts")),
        Container(width: 1, height: 40, color: Colors.grey[300]),
        _statItem(
            "${widget.totalTime.inMinutes}:${(widget.totalTime.inSeconds % 60).toString().padLeft(2, '0')}",
            lang == 'es' ? 'Tiempo' : context.tr("Time")),
      ],
    );
  }

  Widget _statItem(String value, String label) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(
                color: Colors.grey, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildCaloriesCard(double burned, String lang) {
    return _AnimatedCaloriesCard(burned: burned, lang: lang);
  }

  Widget _buildVideoCard(
    BuildContext context,
    String path,
    String lang,
    UserProfile user,
    bool isPro,
  ) {
    final engineState = ref.watch(drillEngineProvider);
    final bool isProcessing = engineState.isRecording;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
              color: AppBrandColors.blueLight, shape: BoxShape.circle),
          child: const Icon(Icons.videocam, color: AppBrandColors.blue),
        ),
        title:
            Text(lang == 'es' ? 'Video de review' : context.tr("Review Video")),
        subtitle: Text(
            lang == 'es' ? 'Listo para guardar' : context.tr("Ready to save")),
        trailing: FilledButton.icon(
          onPressed: isProcessing
              ? null
              : () => _saveVideoToGallery(
                    context,
                    path,
                    lang,
                    user,
                    isPro,
                  ),
          icon: isProcessing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.download),
          label: Text(lang == 'es' ? 'Guardar' : context.tr("Save")),
        ),
      ),
    );
  }

  // FIX: Custom fallback card for Free-tier users who triggered a watermark native failure
  Widget _buildFailedBrandingCard(String lang) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.red[50],
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration:
              const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.error_outline, color: Colors.red),
        ),
        title: Text(
            lang == 'es'
                ? 'Error al Procesar Video'
                : context.tr("Video Processing Failed"),
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.red)),
        subtitle: Text(lang == 'es'
            ? 'No se pudo aplicar la marca de agua obligatoria.'
            : context.tr("Mandatory watermark could not be applied.")),
      ),
    );
  }

  Widget _buildFooterButtons(BuildContext context, String lang) {
    final preset = defaultOvertimeWorkoutPreset;
    final isEs = lang == 'es';

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () => _startOvertime(context),
            icon: const Icon(Icons.more_time),
            label: Text(
              isEs
                  ? 'Ir a Overtime: ${preset.title(languageCode: AppLanguageScope.languageOf(context), isEs: true)}'
                  : context.tr("Go Overtime: {0}", args: [
                      preset.title(
                          languageCode: AppLanguageScope.languageOf(context),
                          isEs: false)
                    ]),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: AppBrandColors.red,
            ),
          ),
          const SizedBox(height: 10),
          if (widget.workoutShareId != null) ...[
            FilledButton.tonalIcon(
              onPressed: _isSendingOneBack ? null : _sendOneBack,
              icon: _isSendingOneBack
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.reply),
              label: Text(
                isEs ? 'ENVIAR DE VUELTA' : context.tr("SEND ONE BACK"),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 10),
          ],
          _SummaryPrimaryActions(
            isEs: isEs,
            sharing: _isSharingWorkout,
            onShare: () => _shareCompletedWorkout(lang),
            onHome: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
              (route) => false,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareCompletedWorkout(String lang) async {
    final isEs = lang == 'es';
    final hasAccount = await requireSocialAccount(context, ref);
    if (!hasAccount || !mounted) return;

    setState(() => _isSharingWorkout = true);
    try {
      await showWorkoutShareSheet(
        context: context,
        ref: ref,
        workoutSnapshot: _completedWorkoutSnapshot,
        workoutSourceKey: workoutSourceKeyForCompletedSession(widget.sessionId),
        isEs: isEs,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accountErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _isSharingWorkout = false);
    }
  }

  Future<void> _sendOneBack() async {
    final shareId = widget.workoutShareId;
    if (shareId == null || _isSendingOneBack) return;
    final isEs = ref.read(languageProvider) == 'es';
    final hasAccount = await requireSocialAccount(context, ref);
    if (!hasAccount || !mounted) return;

    setState(() => _isSendingOneBack = true);
    try {
      final repository = ref.read(socialRepositoryProvider);
      final receivedShare = await repository.loadWorkoutShare(shareId);
      if (!mounted) return;
      final result = await repository.shareWorkout(
        recipientUid: receivedShare.senderUid,
        workoutSourceKey: workoutSourceKeyForSendBack(
          shareId,
          widget.sessionId,
        ),
        workoutSnapshot: _completedWorkoutSnapshot,
        message: isEs
            ? '¡Tu turno! Te devuelvo el workout.'
            : context.tr("Your turn — sending one back!"),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.created
                ? (isEs
                    ? 'Workout enviado de vuelta.'
                    : context.tr("Workout sent back."))
                : (isEs
                    ? 'Ese workout ya fue enviado.'
                    : context.tr("That workout was already sent.")),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accountErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _isSendingOneBack = false);
    }
  }

  void _startOvertime(BuildContext context) {
    unawaited(AppInteractionFeedback.overtimeSelected());
    final preset = defaultOvertimeWorkoutPreset;
    final difficulty = _intervalForDifficulty(preset.recommendedDifficulty);
    final notifier = ref.read(drillConfigProvider.notifier);
    final shouldDisableFreeRecording =
        !ref.read(isProProvider) && ref.read(drillConfigProvider).videoEnabled;

    notifier.applyWorkoutPreset(
      preset,
      totalDurationSeconds: preset.recommendedDurationSeconds,
      minIntervalSeconds: difficulty.$1,
      maxIntervalSeconds: difficulty.$2,
      videoEnabled: shouldDisableFreeRecording ? false : null,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DrillRunnerScreen()),
    );
  }
}

class _SummaryPrimaryActions extends StatelessWidget {
  final bool isEs;
  final bool sharing;
  final VoidCallback onShare;
  final VoidCallback onHome;

  const _SummaryPrimaryActions({
    required this.isEs,
    required this.sharing,
    required this.onShare,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final placeSideBySide = constraints.maxWidth >= 250 && textScale <= 1.6;
        final share = _shareButton(context, compact: placeSideBySide);
        final home = _homeButton(context, compact: placeSideBySide);

        if (!placeSideBySide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              share,
              const SizedBox(height: 10),
              home,
            ],
          );
        }

        return Row(
          key: const Key('summary-primary-actions-row'),
          children: [
            Expanded(child: share),
            const SizedBox(width: 10),
            Expanded(child: home),
          ],
        );
      },
    );
  }

  Widget _shareButton(BuildContext context, {required bool compact}) {
    return FilledButton.tonal(
      key: const Key('share-workout-button'),
      onPressed: sharing ? null : onShare,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 16),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sharing)
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(Icons.ios_share, size: 20),
            const SizedBox(width: 7),
            Text(
              isEs ? 'COMPARTIR WORKOUT' : context.tr("SHARE WORKOUT"),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeButton(BuildContext context, {required bool compact}) {
    return OutlinedButton(
      key: const Key('back-home-button'),
      onPressed: onHome,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 16),
        side: BorderSide(color: Theme.of(context).primaryColor),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.home_outlined, size: 20),
            const SizedBox(width: 7),
            Text(
              isEs ? 'VOLVER AL INICIO' : context.tr("BACK TO HOME"),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedCaloriesCard extends StatefulWidget {
  final double burned;
  final String lang;

  const _AnimatedCaloriesCard({
    required this.burned,
    required this.lang,
  });

  @override
  State<_AnimatedCaloriesCard> createState() => _AnimatedCaloriesCardState();
}

class _AnimatedCaloriesCardState extends State<_AnimatedCaloriesCard>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _flameController;
  late final Animation<double> _cardScale;
  late final Animation<double> _fireEntrance;
  late final Animation<double> _countAnimation;
  late final Animation<double> _celebrationPulse;
  late final Animation<double> _flameFlicker;
  late final Animation<double> _flameSway;
  late final Animation<double> _flameGlow;
  Timer? _startTimer;
  bool _hasConfiguredAnimation = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    );
    _flameController = AnimationController(
      duration: const Duration(milliseconds: 920),
      vsync: this,
    );
    _cardScale = Tween<double>(begin: 0.9, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.3, curve: Curves.easeOutBack),
      ),
    );
    _fireEntrance = Tween<double>(begin: 0.5, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.05, 0.38, curve: Curves.elasticOut),
      ),
    );
    _countAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.08, 0.6, curve: Curves.easeOutCubic),
    );
    _celebrationPulse = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1),
        weight: 62,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 1.13).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 8,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.13, end: 1).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 1.09).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 7,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.09, end: 1).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 13,
      ),
    ]).animate(_controller);
    _flameFlicker = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.09), weight: 18),
      TweenSequenceItem(tween: Tween(begin: 1.09, end: 0.96), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 0.96, end: 1.05), weight: 22),
      TweenSequenceItem(tween: Tween(begin: 1.05, end: 0.99), weight: 17),
      TweenSequenceItem(tween: Tween(begin: 0.99, end: 1.0), weight: 28),
    ]).animate(CurvedAnimation(
      parent: _flameController,
      curve: Curves.easeInOut,
    ));
    _flameSway = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: -0.018, end: 0.014), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.014, end: -0.009), weight: 28),
      TweenSequenceItem(tween: Tween(begin: -0.009, end: 0.018), weight: 22),
      TweenSequenceItem(tween: Tween(begin: 0.018, end: -0.018), weight: 20),
    ]).animate(CurvedAnimation(
      parent: _flameController,
      curve: Curves.easeInOut,
    ));
    _flameGlow = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.35, end: 0.85), weight: 26),
      TweenSequenceItem(tween: Tween(begin: 0.85, end: 0.45), weight: 24),
      TweenSequenceItem(tween: Tween(begin: 0.45, end: 0.72), weight: 22),
      TweenSequenceItem(tween: Tween(begin: 0.72, end: 0.35), weight: 28),
    ]).animate(CurvedAnimation(
      parent: _flameController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasConfiguredAnimation) return;
    _hasConfiguredAnimation = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _flameController.value = 0;
      return;
    }

    _startTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _controller.forward();
      _flameController.repeat();
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    _flameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _flameController]),
      builder: (context, child) {
        final pulse = _celebrationPulse.value;
        final displayedCalories =
            (widget.burned * _countAnimation.value).round();
        final glowStrength = ((pulse - 1) / 0.13).clamp(0.0, 1.0);

        return Transform.scale(
          scale: _cardScale.value,
          child: Card(
            elevation: 8 + (4 * glowStrength),
            shadowColor: AppBrandColors.gold.withValues(
              alpha: 0.4 + (0.25 * glowStrength),
            ),
            color: AppBrandColors.goldLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 24,
                horizontal: 40,
              ),
              child: Column(
                children: [
                  _buildAnimatedFlame(pulse),
                  const SizedBox(height: 8),
                  Transform.scale(
                    scale: pulse,
                    child: Text(
                      '$displayedCalories',
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.w900,
                        color: AppBrandColors.red,
                      ),
                    ),
                  ),
                  Text(
                    widget.lang == 'es'
                        ? 'CALORIAS QUEMADAS'
                        : context.tr("CALORIES BURNED"),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppBrandColors.goldDark,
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

  Widget _buildAnimatedFlame(double celebrationPulse) {
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);
    final entrance = _fireEntrance.value;
    final flicker = animationsDisabled ? 1.0 : _flameFlicker.value;
    final sway = animationsDisabled ? 0.0 : _flameSway.value;
    final glow = animationsDisabled ? 0.45 : _flameGlow.value;
    final emberProgress = _flameController.value;

    return SizedBox(
      width: 86,
      height: 70,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          if (!animationsDisabled) ...[
            _FlameEmber(
              progress: emberProgress,
              phase: 0,
              horizontalOffset: -21,
              color: AppBrandColors.red,
            ),
            _FlameEmber(
              progress: emberProgress,
              phase: 0.34,
              horizontalOffset: 20,
              color: AppBrandColors.goldDark,
            ),
            _FlameEmber(
              progress: emberProgress,
              phase: 0.67,
              horizontalOffset: 5,
              color: AppBrandColors.gold,
            ),
          ],
          Transform.translate(
            offset: Offset(0, -3 * (flicker - 0.96)),
            child: Transform.rotate(
              angle: sway,
              child: Transform.scale(
                scaleX: entrance * celebrationPulse * (2 - flicker),
                scaleY: entrance * celebrationPulse * flicker,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppBrandColors.red.withValues(
                          alpha: 0.18 + (0.28 * glow),
                        ),
                        blurRadius: 14 + (12 * glow),
                        spreadRadius: 1 + (3 * glow),
                      ),
                    ],
                  ),
                  child: const Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        color: AppBrandColors.red,
                        size: 58,
                      ),
                      Padding(
                        padding: EdgeInsets.only(bottom: 5),
                        child: Icon(
                          Icons.local_fire_department_rounded,
                          color: AppBrandColors.gold,
                          size: 31,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlameEmber extends StatelessWidget {
  final double progress;
  final double phase;
  final double horizontalOffset;
  final Color color;

  const _FlameEmber({
    required this.progress,
    required this.phase,
    required this.horizontalOffset,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final localProgress = (progress + phase) % 1;
    final opacity = (1 - localProgress).clamp(0.0, 1.0);
    final size = 3.0 + (2 * (1 - localProgress));

    return Positioned(
      bottom: 34 + (30 * localProgress),
      child: Transform.translate(
        offset: Offset(horizontalOffset * (0.65 + (0.35 * localProgress)), 0),
        child: Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.55),
                  blurRadius: 6,
                ),
              ],
            ),
            child: SizedBox.square(dimension: size),
          ),
        ),
      ),
    );
  }
}

class _SocialRewardLine extends StatelessWidget {
  const _SocialRewardLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _NextChaseCard extends StatelessWidget {
  final Badge badge;
  final int calloutsCompleted;
  final String lang;

  const _NextChaseCard({
    required this.badge,
    required this.calloutsCompleted,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = lang == 'es';
    final remaining = _badgeRemaining(badge);
    final unit = _badgeUnit(context, badge);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppBrandColors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppBrandColors.gold.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppBrandColors.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isEs ? 'Siguiente persecucion' : context.tr("Next Chase"),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppBrandColors.white,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isEs
                ? 'Completaste $calloutsCompleted comandos. Faltan $remaining $unit para ${context.tr(badge.displayTitle)}.'
                : context.tr("You completed {0} callouts. {1} {2} to {3}.",
                    args: [
                        calloutsCompleted,
                        remaining,
                        unit,
                        context.tr(badge.displayTitle)
                      ]),
            style: TextStyle(
              color: AppBrandColors.white.withValues(alpha: 0.78),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          WorkoutProgressBar(
            value: badge.completionRatio,
            minHeight: 8,
            color: AppBrandColors.gold,
            backgroundColor: AppBrandColors.white.withValues(alpha: 0.16),
            animationDelay: const Duration(milliseconds: 420),
          ),
        ],
      ),
    );
  }
}

(double, double) _intervalForDifficulty(int difficulty) {
  if (difficulty <= 3) return (3.0, 5.0);
  if (difficulty <= 6) return (2.0, 4.0);
  if (difficulty <= 8) return (1.0, 2.0);
  return (0.5, 1.5);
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
  if (badge.category == BadgeCategory.social) {
    if (badge.iconName == 'partner' || badge.iconName == 'crew') {
      return context.tr("week{0}", args: [plural]);
    }
    if (badge.iconName == 'relay' || badge.iconName == 'friend_workout') {
      return context.tr("day{0}", args: [plural]);
    }
    return context.tr("point{0}", args: [plural]);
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
  if (badge.category == BadgeCategory.flex) {
    return context.tr("bonus workout{0}", args: [plural]);
  }
  if (badge.category == BadgeCategory.combo) {
    return context.tr("session{0}", args: [plural]);
  }
  return context.tr("rep{0}", args: [plural]);
}
