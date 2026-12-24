import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_text.dart';
import '../account/account_models.dart';
import '../drill/providers.dart';
import '../social/social_providers.dart';
import '../social/team_sheet.dart';
import 'team_license.dart';

class TeamLicensingScreen extends ConsumerWidget {
  const TeamLicensingScreen({super.key});

  Future<void> _buy(
      BuildContext context, WidgetRef ref, TeamLicensePlan plan) async {
    try {
      await ref.read(proPurchaseProvider.notifier).buyTeamLicense(plan);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(accountErrorMessage(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEs = ref.watch(languageProvider) == 'es';
    String text(String en, String es) => isEs ? es : context.tr(en);
    final purchase = ref.watch(proPurchaseProvider);
    final membership = ref.watch(teamMembershipProvider).asData?.value;
    final team = ref.watch(currentTeamProvider).asData?.value;
    final ids = ref.watch(teamMemberIdsProvider).asData?.value;
    final count = ids == null
        ? team?.wrestlerCount ?? 0
        : ids.where((uid) => uid != team?.ownerUid).length;
    final owner = membership?.isOwner == true;
    final license = team?.license;
    final hasPaidLicense = license?.isActive == true ||
        (license?.status == 'capacity_exceeded' &&
            (license?.expiresAt?.isAfter(DateTime.now()) ?? false));
    final theme = Theme.of(context);

    return Scaffold(
      appBar:
          AppBar(title: Text(text('Team licensing', 'Licencias de equipo'))),
      body: SafeArea(
          child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(
                    text('Coach Mode for your whole team',
                        'Coach Mode para todo tu equipo'),
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(text(
                    'One annual license. Your team code unlocks access for your wrestlers.',
                    'Una licencia anual. Tu código de equipo da acceso a tus luchadores.')),
                const SizedBox(height: 20),
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                team?.name ??
                                    text('Create your team first',
                                        'Primero crea tu equipo'),
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(license != null && license.isActive
                                ? (isEs
                                    ? '$count de ${license.capacity} plazas ocupadas'
                                    : context.tr(
                                        '{0} of {1} wrestler seats in use',
                                        args: [count, license.capacity]))
                                : license?.status == 'capacity_exceeded'
                                    ? text(
                                        'Remove extra members to activate this package.',
                                        'Elimina integrantes adicionales para activar este paquete.')
                                    : text(
                                        'The team creator manages the license and wrestler seats.',
                                        'El creador del equipo administra la licencia y las plazas.')),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              key: const Key('team-licensing-manage-team'),
                              onPressed: () =>
                                  unawaited(showTeamSheet(context, ref)),
                              icon: const Icon(Icons.groups_outlined),
                              label: Text(team == null
                                  ? text('Create or join a team',
                                      'Crear o unirme a un equipo')
                                  : text('Manage team', 'Administrar equipo')),
                            ),
                          ],
                        ))),
                const SizedBox(height: 12),
                for (final plan in TeamLicensePlan.all) ...[
                  _TeamPackageCard(
                    plan: plan,
                    isEs: isEs,
                    current: license?.isActive == true &&
                        license?.productId == plan.productId,
                    canBuy: owner &&
                        !hasPaidLicense &&
                        count <= plan.capacity &&
                        purchase.ageEligible &&
                        purchase.storeAvailable &&
                        !purchase.loading &&
                        !purchase.purchasePending &&
                        !purchase.restorePending &&
                        purchase.products
                            .any((product) => product.id == plan.productId),
                    needsMoreSeats: owner && count > plan.capacity,
                    onBuy: () => unawaited(_buy(context, ref, plan)),
                  ),
                  const SizedBox(height: 12),
                ],
                if (owner && hasPaidLicense)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(text(
                        'Manage your current subscription before changing packages.',
                        'Administra tu suscripción actual antes de cambiar de paquete.')),
                  ),
                if (!owner)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(text(
                          'Only the team creator can purchase a team license.',
                          'Solo el creador del equipo puede comprar una licencia.'))),
                if (purchase.loading || purchase.purchasePending)
                  const LinearProgressIndicator(),
                if (purchase.errorMessage != null)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                          userFacingPurchaseError(purchase.errorMessage),
                          style: TextStyle(color: theme.colorScheme.error))),
                Text(
                    text('How team access works',
                        'Cómo funciona el acceso del equipo'),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(text(
                    'Share your team code after activating a license. Wrestlers enter the code when joining your team and receive Coach Mode automatically, with no separate player subscription.',
                    'Comparte tu código después de activar la licencia. Los luchadores lo ingresan al unirse y reciben Coach Mode automáticamente, sin suscripción individual.')),
                const SizedBox(height: 8),
                Text(text(
                    'Team access lasts through the paid license period. It ends if the license expires or the coach removes a wrestler. The coach is included without using a wrestler seat.',
                    'El acceso dura durante el periodo pagado. Termina si la licencia vence o el entrenador elimina al luchador. El entrenador está incluido y no ocupa una plaza.')),
                const SizedBox(height: 16),
                Text(
                    text(
                        'Annual prices shown in USD. Per-wrestler prices assume every seat is filled. The store shows the final local price before purchase. Licenses renew annually until canceled.',
                        'Precios anuales en USD. El precio por luchador supone que todas las plazas están ocupadas. La tienda muestra el precio local final antes de comprar. La licencia se renueva cada año hasta que se cancele.'),
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                if (owner && license != null)
                  TextButton.icon(
                    onPressed: () => unawaited(launchUrl(
                        Uri.parse(subscriptionManagementUrl(
                            Theme.of(context).platform,
                            productId: license.productId)),
                        mode: LaunchMode.externalApplication)),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(text('Manage team subscription',
                        'Administrar suscripción del equipo')),
                  ),
                Wrap(spacing: 8, children: [
                  TextButton(
                      onPressed: purchase.restorePending
                          ? null
                          : () => unawaited(ref
                              .read(proPurchaseProvider.notifier)
                              .restorePurchases()),
                      child:
                          Text(text('Restore purchases', 'Restaurar compras'))),
                  TextButton(
                      onPressed: () => unawaited(launchUrl(
                          Uri.parse(termsOfUseUrl),
                          mode: LaunchMode.externalApplication)),
                      child: Text(text('Terms of Use', 'Términos de uso'))),
                  TextButton(
                      onPressed: () => unawaited(launchUrl(
                          Uri.parse(privacyPolicyUrl),
                          mode: LaunchMode.externalApplication)),
                      child: Text(
                          text('Privacy Policy', 'Política de privacidad'))),
                ]),
              ]),
        ),
      )),
    );
  }
}

class _TeamPackageCard extends ConsumerWidget {
  final TeamLicensePlan plan;
  final bool isEs, current, canBuy, needsMoreSeats;
  final VoidCallback onBuy;
  const _TeamPackageCard(
      {required this.plan,
      required this.isEs,
      required this.current,
      required this.canBuy,
      required this.needsMoreSeats,
      required this.onBuy});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchase = ref.watch(proPurchaseProvider);
    String? storePrice;
    for (final product in purchase.products) {
      if (product.id == plan.productId) storePrice = product.price;
    }
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: ValueKey('team-package-${plan.capacity}'),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: current ? scheme.primary : scheme.outlineVariant)),
      child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  isEs
                      ? '${plan.capacity} luchadores'
                      : context.tr('{0} wrestlers', args: [plan.capacity]),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                  isEs
                      ? '${plan.annualPrice} / año'
                      : context.tr('{0} / year', args: [plan.annualPrice]),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(isEs
                  ? '${plan.perWrestlerPrice} por luchador al año con todas las plazas ocupadas'
                  : context.tr('{0} per wrestler annually at capacity',
                      args: [plan.perWrestlerPrice])),
              const SizedBox(height: 14),
              FilledButton(
                  onPressed: canBuy && !current ? onBuy : null,
                  child: Text(current
                      ? (isEs
                          ? 'Paquete actual'
                          : context.tr('Current package'))
                      : needsMoreSeats
                          ? (isEs
                              ? 'Necesitas más plazas'
                              : context.tr('More seats needed'))
                          : canBuy
                              ? (isEs
                                  ? 'Suscribirme por $storePrice / año'
                                  : context.tr('Subscribe for {0} / year',
                                      args: [storePrice]))
                              : (isEs
                                  ? 'Compra no disponible'
                                  : context.tr('Store purchase unavailable')))),
            ],
          )),
    );
  }
}
