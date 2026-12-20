import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../billing/membership_sheet.dart';
import '../../../../l10n/app_text.dart';
import '../../../../app_theme.dart';
import '../../providers.dart';

class SettingsProCalloutGate extends ConsumerWidget {
  final String currentLang;

  const SettingsProCalloutGate({
    super.key,
    required this.currentLang,
  });

  String _proSubtitle(BuildContext context, ProPurchaseState purchaseState) {
    if (purchaseState.isPro) {
      return currentLang == 'es' ? 'Activo' : context.tr("Active");
    }
    if (purchaseState.loading) {
      return currentLang == 'es'
          ? 'Cargando opciones de compra'
          : context.tr("Loading purchase options");
    }
    if (purchaseState.errorMessage != null) {
      return purchaseState.errorMessage!;
    }
    return currentLang == 'es'
        ? 'Elige membresía mensual, anual u oferta de lanzamiento'
        : context.tr("Choose monthly, annual, or launch membership");
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proPurchase = ref.watch(proPurchaseProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.lock, color: AppBrandColors.gold),
          title: Text(context.tr("Snap & Go Coach Mode")),
          subtitle: Text(currentLang == 'es'
              ? 'Agrega voz de coach, videos largos y ad libs'
              : context
                  .tr("Subscribe to add coach voice and long review videos")),
          trailing: FilledButton(
            onPressed: proPurchase.canViewPlans
                ? () => unawaited(
                      showMembershipPlans(context),
                    )
                : null,
            child: Text(
              proPurchase.purchasePending
                  ? '...'
                  : currentLang == 'es'
                      ? 'Ver planes'
                      : context.tr("View plans"),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(72, 0, 16, 8),
          child: Text(
            _proSubtitle(context, proPurchase),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class SettingsRestorePurchasesTile extends ConsumerWidget {
  final String currentLang;

  const SettingsRestorePurchasesTile({
    super.key,
    required this.currentLang,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proPurchase = ref.watch(proPurchaseProvider);

    return ListTile(
      leading: const Icon(Icons.restore),
      title: Text(
        currentLang == 'es'
            ? 'Restaurar compras'
            : context.tr("Restore Purchases"),
      ),
      subtitle: Text(
        currentLang == 'es'
            ? 'Recupera Coach Mode en este dispositivo'
            : context.tr("Recover Coach Mode on this device"),
      ),
      trailing: proPurchase.restorePending
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chevron_right),
      onTap: proPurchase.restorePending
          ? null
          : () => unawaited(
                ref.read(proPurchaseProvider.notifier).restorePurchases(),
              ),
    );
  }
}

class SettingsDebugSubscriptionTile extends ConsumerWidget {
  final String currentLang;

  const SettingsDebugSubscriptionTile({
    super.key,
    required this.currentLang,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPro = ref.watch(isProProvider);

    if (!kDebugMode) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        _SectionHeader(
          title: currentLang == 'es'
              ? context.tr("Coach Mode")
              : context.tr("Coach Mode"),
        ),
        SwitchListTile(
          title: Text(context.tr("Simulate Coach Mode")),
          subtitle: Text(context.tr("Debug only: local entitlement override")),
          secondary: Icon(
            Icons.stars,
            color: isPro ? AppBrandColors.gold : Colors.grey,
          ),
          value: isPro,
          onChanged: (val) {
            ref.read(proPurchaseProvider.notifier).setDebugOverride(val);
          },
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppBrandColors.blue,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}
