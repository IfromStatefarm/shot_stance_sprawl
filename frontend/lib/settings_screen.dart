import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'features/billing/membership_sheet.dart';
import 'l10n/app_text.dart';
import 'app_theme.dart';
import 'core/local_file_storage.dart';
import 'features/account/account.dart';
import 'features/billing/team_licensing_screen.dart';
import 'features/compliance/compliance.dart';
import 'features/drill/drill.dart';
import 'features/drill/presentation/settings_presentation.dart';
import 'features/onboarding/onboarding_feature.dart';
import 'features/onboarding/season_schedule.dart';
import 'features/recordings/recordings.dart';

enum _SettingsSection {
  profile,
  preferences,
  audio,
  subscription,
  privacy;

  String title(BuildContext context, bool isEs) => switch (this) {
        profile => isEs ? 'Perfil y equipo' : context.tr('Profile and team'),
        preferences =>
          isEs ? 'Preferencias de la app' : context.tr('App preferences'),
        audio => isEs ? 'Audio y comandos' : context.tr('Audio and callouts'),
        subscription => context.tr('Coach Mode'),
        privacy => isEs ? 'Privacidad y datos' : context.tr('Privacy and data'),
      };

  String subtitle(BuildContext context, bool isEs) => switch (this) {
        profile => isEs
            ? 'Foto, peso, temporada y cuenta'
            : context.tr('Photo, weight, season, and account'),
        preferences => isEs
            ? 'Idioma, estilo de botones y recordatorios'
            : context.tr('Language, button style, and reminders'),
        audio => isEs
            ? 'Voz del entrenador, ad libs y comandos personalizados'
            : context.tr('Coach voice, ad libs, and custom callouts'),
        subscription => isEs
            ? 'Suscripción, compras y beneficios'
            : context.tr('Subscription, purchases, and benefits'),
        privacy => isEs
            ? 'Videos de repaso, rango de edad y datos locales'
            : context.tr('Review videos, age range, and local data'),
      };

  IconData get icon => switch (this) {
        profile => Icons.person_outline_rounded,
        preferences => Icons.tune_rounded,
        audio => Icons.record_voice_over_outlined,
        subscription => Icons.workspace_premium_outlined,
        privacy => Icons.shield_outlined,
      };
}

class SettingsScreen extends ConsumerWidget {
  final _SettingsSection? _section;

  const SettingsScreen({super.key}) : _section = null;

  const SettingsScreen._detail(_SettingsSection section) : _section = section;

  void _buyPro(BuildContext context) {
    unawaited(showMembershipPlans(context));
  }

  Future<void> _launchURL(String urlString) async {
    final url = Uri.parse(urlString);
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not launch $urlString: $e');
    }
  }

  Future<void> _confirmDeleteLocalData(
    BuildContext context,
    WidgetRef ref,
    bool isEs,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            isEs ? 'Borrar datos locales' : context.tr("Delete local data")),
        content: Text(
          isEs
              ? 'Esto borra perfil, progreso, grabaciones, comandos y ajustes guardados en este dispositivo. Se conserva el rango de edad requerido para seguridad.'
              : context.tr(
                  "This removes the profile, progress, review videos, callouts, and saved settings on this device. The required age-range safety choice is retained."),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isEs ? 'Cancelar' : context.tr("Cancel")),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppBrandColors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isEs ? 'Borrar' : context.tr("Delete")),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await _deleteLocalData(context, ref, isEs);
    }
  }

  Future<void> _deleteLocalData(
    BuildContext context,
    WidgetRef ref,
    bool isEs,
  ) async {
    final config = ref.read(drillConfigProvider);
    final recordings =
        await ref.read(savedRecordingsProvider.future).catchError(
              (_) => const <SavedWorkoutVideo>[],
            );
    final localPaths = <String>{
      ...config.customAudioPaths.values,
      ...config.customAdLibAudioPaths.values,
      ...recordings.map((video) => video.path),
    };

    for (final path in localPaths) {
      await LocalFileStorage.deleteLocalFileIfExists(
        path,
        debugLabel: 'Could not delete local file',
      );
    }

    await LocalFileStorage.deleteDirectoryIfExists(
      await LocalStoragePaths.recordingsDirectory(),
      recursive: true,
      debugLabel: 'Could not delete recordings directory',
    );

    final prefs = await ref.read(sharedPrefsProvider.future);
    final ageEligibility = ref.read(ageEligibilityProvider).selection;
    await ref
        .read(workoutReminderNotificationsProvider)
        .cancelWorkoutReminders();
    await prefs.clear();
    if (ageEligibility != null) {
      await prefs.setString(
        AgeEligibilityStorage.preferenceKey,
        ageEligibility.name,
      );
    }
    await ref.read(languageProvider.notifier).setLanguage('en');

    ref.invalidate(sharedPrefsProvider);
    ref.invalidate(calloutButtonStyleProvider);
    ref.invalidate(drillConfigProvider);
    ref.invalidate(userProfileProvider);
    ref.invalidate(calloutsProvider);
    ref.invalidate(trainingProgressProvider);
    ref.invalidate(badgeProgressProvider);
    ref.invalidate(savedRecordingsProvider);
    ref.invalidate(proPurchaseProvider);
    ref.invalidate(onboardingProvider);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEs ? 'Datos locales borrados' : context.tr("Local data deleted"),
        ),
      ),
    );
  }

  Future<void> _setWorkoutReminders(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
    bool isEs,
  ) async {
    if (!enabled) {
      await ref
          .read(onboardingProvider.notifier)
          .setWorkoutRemindersEnabled(false);
      await ref
          .read(workoutReminderNotificationsProvider)
          .cancelWorkoutReminders();
      return;
    }

    final granted = await const NotificationPermissionPrompter()
        .requestWorkoutReminderPermission();
    final profile = await ref
        .read(onboardingProvider.notifier)
        .setWorkoutRemindersEnabled(granted);
    final lastWorkoutCompletedAt = profile.lastWorkoutCompletedAt;
    if (granted && lastWorkoutCompletedAt != null) {
      await ref
          .read(workoutReminderNotificationsProvider)
          .scheduleAfterWorkoutCompletion(
            profile: profile,
            completedAt: lastWorkoutCompletedAt,
          );
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? (isEs
                  ? 'Recordatorios activados'
                  : context.tr("Workout reminders turned on"))
              : (isEs
                  ? 'Permiso de notificaciones desactivado'
                  : context.tr("Notification permission is off")),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLang = ref.watch(languageProvider);
    final isEs = currentLang == 'es';
    final section = _section;

    if (section == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(isEs ? 'Configuración' : context.tr('Setup')),
        ),
        body: _SettingsBody(
          storageKey: 'settings-overview',
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEs
                        ? 'Personaliza tu entrenamiento'
                        : context.tr('Personalize your training'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isEs
                        ? 'Encuentra tus ajustes por categoría.'
                        : context.tr('Find your settings by category.'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            for (final destination in _SettingsSection.values)
              _SettingsCategoryTile(
                key: ValueKey('settings-${destination.name}'),
                section: destination,
                isEs: isEs,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen._detail(destination),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final proState = section == _SettingsSection.audio ||
            section == _SettingsSection.subscription
        ? ref.watch(proPurchaseProvider)
        : const ProPurchaseState(loading: false);
    final isPro = proState.isPro;
    final config = ref.watch(drillConfigProvider);
    final calloutButtonStyle = ref.watch(calloutButtonStyleProvider);
    final onboarding = ref.watch(onboardingProvider);
    final ageEligibility = ref.watch(ageEligibilityProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(section.title(context, isEs)),
      ),
      body: _SettingsBody(
        storageKey: 'settings-${section.name}',
        children: [
          if (section == _SettingsSection.profile)
            _SettingsGroup(
              title: isEs ? 'Perfil personal' : context.tr("Personal setup"),
              child: const SettingsProfileHeader(),
            ),
          if (section == _SettingsSection.profile)
            _SettingsGroup(
              title:
                  isEs ? 'Temporada de lucha' : context.tr("Wrestling season"),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: seasonDatesByState
                          .containsKey(onboarding.profile?.stateName)
                      ? onboarding.profile!.stateName
                      : null,
                  decoration: InputDecoration(
                    labelText: isEs ? 'Estado' : context.tr("State"),
                    helperText: isEs
                        ? 'Usado para la cuenta regresiva de temporada'
                        : context.tr("Used for the season countdown"),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final stateName in seasonDatesByState.keys)
                      DropdownMenuItem(
                          value: stateName, child: Text(stateName)),
                  ],
                  onChanged: onboarding.profile == null
                      ? null
                      : (stateName) {
                          if (stateName != null) {
                            unawaited(ref
                                .read(onboardingProvider.notifier)
                                .setStateName(stateName));
                          }
                        },
                ),
              ),
            ),
          if (section == _SettingsSection.profile)
            _SettingsGroup(
              title: isEs ? 'Cuenta y equipo' : context.tr("Account and team"),
              child: AccountSettingsCard(isEs: isEs),
            ),
          if (section == _SettingsSection.preferences)
            _SettingsGroup(
              title: isEs ? 'Idioma' : context.tr("Language"),
              child: const SettingsLanguageSelector(),
            ),
          if (section == _SettingsSection.preferences)
            _SettingsGroup(
              title: isEs ? 'Apariencia' : context.tr("Look"),
              child: _LookSelector(
                isEs: isEs,
                style: calloutButtonStyle,
                onChanged: (style) => unawaited(
                  ref.read(calloutButtonStyleProvider.notifier).setStyle(style),
                ),
              ),
            ),
          if (section == _SettingsSection.preferences)
            _SettingsGroup(
              title: isEs ? 'Recordatorios' : context.tr("Reminders"),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(
                  isEs
                      ? 'Recordatorios de workout'
                      : context.tr("Workout reminders"),
                ),
                subtitle: Text(
                  isEs
                      ? 'Recibe un recordatorio cuando sea hora de entrenar'
                      : context.tr('Get a nudge when it is time to train'),
                ),
                value: onboarding.workoutRemindersEnabled,
                onChanged: onboarding.loaded
                    ? (enabled) => unawaited(
                          _setWorkoutReminders(context, ref, enabled, isEs),
                        )
                    : null,
              ),
            ),
          if (section == _SettingsSection.audio)
            _SettingsGroup(
              title: isEs ? context.tr("Audio") : context.tr("Audio"),
              child: Column(
                children: [
                  const SettingsVoicePackSelector(),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    secondary: const Icon(Icons.record_voice_over),
                    title: Text(
                        isEs ? context.tr("Ad libs") : context.tr("Ad libs")),
                    subtitle: Text(
                      isEs
                          ? 'Frases extra durante comandos largos'
                          : context.tr("Extra cues during long callouts"),
                    ),
                    value: config.adLibsEnabled,
                    onChanged: (enabled) {
                      ref
                          .read(drillConfigProvider.notifier)
                          .setAdLibsEnabled(enabled);
                    },
                  ),
                  if (config.adLibsEnabled)
                    ExpansionTile(
                      key:
                          const PageStorageKey('settings-ad-lib-customization'),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      leading: const Icon(Icons.tune_rounded),
                      title: Text(isEs
                          ? 'Personalizar ad libs'
                          : context.tr('Customize ad libs')),
                      children: [
                        SettingsAdLibSlotsManager(
                          isPro: isPro,
                          onUpgradeTap: () => _buyPro(context),
                        ),
                      ],
                    ),
                  const Divider(height: 1),
                  ExpansionTile(
                    key: const PageStorageKey('settings-custom-callouts'),
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: const Icon(Icons.mic_external_on_outlined),
                    title: Text(
                      isEs
                          ? 'Comandos personalizados'
                          : context.tr("Custom callouts"),
                    ),
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    children: [
                      if (isPro)
                        const SettingsCustomCalloutsManager()
                      else
                        SettingsProCalloutGate(currentLang: currentLang),
                    ],
                  ),
                ],
              ),
            ),
          if (section == _SettingsSection.subscription)
            _SettingsGroup(
              title: isEs
                  ? 'Para entrenadores y clubes'
                  : context.tr('For coaches and clubs'),
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(isEs
                          ? 'Una licencia anual para todo tu equipo.'
                          : context
                              .tr('One annual license for your whole team.')),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('open-team-licensing'),
                        onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                                builder: (_) => const TeamLicensingScreen())),
                        icon: const Icon(Icons.groups_outlined),
                        label: Text(isEs
                            ? 'Ver paquetes de equipo'
                            : context.tr('View team packages')),
                      ),
                    ],
                  )),
            ),
          if (section == _SettingsSection.subscription)
            _SettingsGroup(
              title: isEs ? context.tr("Coach Mode") : context.tr("Coach Mode"),
              child: _SubscriptionStatus(
                currentLang: currentLang,
                purchaseState: proState,
                onBuyTap: () => _buyPro(context),
                onRestoreTap: () => unawaited(
                  ref.read(proPurchaseProvider.notifier).restorePurchases(),
                ),
                onManageTap: () => unawaited(
                  _launchURL(subscriptionManagementUrl(defaultTargetPlatform,
                      productId:
                          proState.activeProductId ?? 'snap_go_pro_monthly')),
                ),
                onPrivacyTap: () => unawaited(_launchURL(privacyPolicyUrl)),
                onTermsTap: () => unawaited(_launchURL(termsOfUseUrl)),
                onDebugChanged: kDebugMode
                    ? (isProValue) => unawaited(
                          ref
                              .read(proPurchaseProvider.notifier)
                              .setDebugOverride(isProValue),
                        )
                    : null,
              ),
            ),
          if (section == _SettingsSection.privacy)
            _SettingsGroup(
              title:
                  isEs ? 'Privacidad y datos' : context.tr("Privacy and data"),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title:
                        Text(isEs ? 'Rango de edad' : context.tr("Age range")),
                    subtitle: Text(
                      ageEligibility.selection == null
                          ? (isEs
                              ? 'No seleccionado'
                              : context.tr("Not selected"))
                          : context.tr(ageEligibility.selection!.label),
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    secondary: const Icon(Icons.videocam_outlined),
                    title: Text(
                      isEs
                          ? 'Guardar videos de review'
                          : context.tr("Save review videos"),
                    ),
                    subtitle: Text(
                      isEs
                          ? 'Controla si los drills pueden guardar grabaciones'
                          : context.tr(
                              "Controls whether drills can save review videos"),
                    ),
                    value: config.videoEnabled,
                    onChanged: (enabled) {
                      ref
                          .read(drillConfigProvider.notifier)
                          .setVideoEnabled(enabled);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(isEs
                        ? 'Politica de privacidad'
                        : context.tr("Privacy Policy")),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => unawaited(
                      _launchURL(
                        privacyPolicyUrl,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (section == _SettingsSection.privacy)
            _SettingsGroup(
              title: isEs ? 'Datos del dispositivo' : context.tr('Device data'),
              child: ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppBrandColors.red,
                ),
                title: Text(
                  isEs
                      ? 'Borrar datos locales'
                      : context.tr("Delete local data"),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                subtitle: Text(
                  isEs
                      ? 'Perfil, progreso, audios y grabaciones'
                      : context
                          .tr("Profile, progress, audio, and review videos"),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => unawaited(
                  _confirmDeleteLocalData(context, ref, isEs),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingsBody extends StatelessWidget {
  final String storageKey;
  final List<Widget> children;

  const _SettingsBody({required this.storageKey, required this.children});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            key: PageStorageKey(storageKey),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: children,
          ),
        ),
      ),
    );
  }
}

class _SettingsCategoryTile extends StatelessWidget {
  final _SettingsSection section;
  final bool isEs;
  final VoidCallback onTap;

  const _SettingsCategoryTile({
    super.key,
    required this.section,
    required this.isEs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final borderRadius = BorderRadius.circular(16);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(section.icon, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title(context, isEs),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        section.subtitle(context, isEs),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded,
                    color: scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final Widget child;

  const _SettingsGroup({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          Material(
            color: scheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ],
      ),
    );
  }
}

class _LookSelector extends StatelessWidget {
  final bool isEs;
  final CalloutButtonStyle style;
  final ValueChanged<CalloutButtonStyle> onChanged;

  const _LookSelector({
    required this.isEs,
    required this.style,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEs ? 'Estilo de botones' : context.tr("Button style"),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.toggle_on_outlined),
                label: Text(isEs ? 'Clásico' : context.tr('Classic')),
                selected: style == CalloutButtonStyle.classic,
                onSelected: (_) => onChanged(CalloutButtonStyle.classic),
              ),
              ChoiceChip(
                avatar: const Icon(Icons.image_outlined),
                label: Text(isEs ? 'Moderno' : context.tr('Modern')),
                selected: style == CalloutButtonStyle.modern,
                onSelected: (_) => onChanged(CalloutButtonStyle.modern),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubscriptionStatus extends StatelessWidget {
  final String currentLang;
  final ProPurchaseState purchaseState;
  final VoidCallback onBuyTap;
  final VoidCallback onRestoreTap;
  final VoidCallback onManageTap;
  final VoidCallback onPrivacyTap;
  final VoidCallback onTermsTap;
  final ValueChanged<bool>? onDebugChanged;

  const _SubscriptionStatus({
    required this.currentLang,
    required this.purchaseState,
    required this.onBuyTap,
    required this.onRestoreTap,
    required this.onManageTap,
    required this.onPrivacyTap,
    required this.onTermsTap,
    required this.onDebugChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isEs = currentLang == 'es';
    final product = purchaseState.optionFor(MembershipPlan.monthly)?.product;
    final isPro = purchaseState.isPro;
    final includedWithTeam = purchaseState.entitlementSource == 'team';
    final annualTeamLicense = purchaseState.entitlementSource == 'team_owner';

    return Column(
      children: [
        ListTile(
          leading: Icon(
            isPro ? Icons.verified_outlined : Icons.workspace_premium_outlined,
            color: isPro ? AppBrandColors.gold : AppBrandColors.red,
          ),
          title: Text(context.tr("Snap & Go Coach Mode")),
          subtitle: Text(
            isPro
                ? purchaseState.entitlementSource == 'team'
                    ? (isEs
                        ? 'Incluido con tu equipo'
                        : context.tr('Included with your team'))
                    : (isEs ? 'Activo' : context.tr("Active"))
                : product == null
                    ? (isEs
                        ? 'Ver planes de membresía'
                        : context.tr("View membership plans"))
                    : (isEs
                        ? 'Videos largos, voz de coach y ad libs - ${product.price} (plan mensual)'
                        : context.tr(
                            "Long videos, coach voice, and ad libs - {0} per month",
                            args: [product.price])),
          ),
          trailing: isPro
              ? const Icon(Icons.check_circle, color: AppBrandColors.gold)
              : null,
        ),
        if (!isPro)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: purchaseState.canViewPlans ? onBuyTap : null,
                child: Text(
                  purchaseState.purchasePending
                      ? (isEs ? 'Procesando…' : context.tr('Processing…'))
                      : (isEs
                          ? 'Obtener Coach Mode'
                          : context.tr('Get Coach Mode')),
                ),
              ),
            ),
          ),
        if (purchaseState.loading)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: LinearProgressIndicator(),
          ),
        if (purchaseState.errorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              purchaseState.errorMessage!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            includedWithTeam
                ? (isEs
                    ? 'Tu entrenador administra esta licencia de equipo.'
                    : context.tr('Your coach manages this team license.'))
                : annualTeamLicense
                    ? (isEs
                        ? 'La licencia del equipo se renueva anualmente hasta que se cancele.'
                        : context
                            .tr('Team licenses renew annually until canceled.'))
                    : isEs
                        ? 'Coach Mode es opcional y se renueva automaticamente cada mes o cada año según el plan elegido hasta que lo canceles. Administra o cancela la suscripcion desde tu cuenta de la tienda.'
                        : context.tr(
                            "Coach Mode is optional and renews automatically monthly or annually, depending on your plan, until canceled. Manage or cancel it through your store account."),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            children: [
              TextButton(
                onPressed: onTermsTap,
                child:
                    Text(isEs ? 'Terminos de uso' : context.tr("Terms of Use")),
              ),
              TextButton(
                onPressed: onPrivacyTap,
                child: Text(
                  isEs
                      ? 'Politica de privacidad'
                      : context.tr("Privacy Policy"),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        if (!includedWithTeam)
          ListTile(
            leading: const Icon(Icons.manage_accounts_outlined),
            title: Text(
              isEs
                  ? 'Administrar suscripcion'
                  : context.tr("Manage subscription"),
            ),
            subtitle: Text(
              isEs
                  ? 'Cancela o cambia la renovacion en tu cuenta de la tienda'
                  : context
                      .tr("Cancel or change renewal in your store account"),
            ),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: onManageTap,
          ),
        const Divider(height: 1),
        ListTile(
          leading: const Icon(Icons.restore_outlined),
          title: Text(
              isEs ? 'Restaurar compras' : context.tr("Restore purchases")),
          trailing: purchaseState.restorePending
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.chevron_right),
          onTap: purchaseState.restorePending ? null : onRestoreTap,
        ),
        if (onDebugChanged != null) ...[
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            secondary: const Icon(Icons.bug_report_outlined),
            title: Text(context.tr("Simulate Coach Mode")),
            subtitle: Text(context.tr("Debug only")),
            value: isPro,
            onChanged: onDebugChanged,
          ),
        ],
      ],
    );
  }
}
