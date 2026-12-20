import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_text.dart';
import '../drill/providers.dart';

Future<void> showMembershipPlans(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const MembershipSheet(),
    );

String _copy(BuildContext context, String en, String es, String ru,
    {List<Object?> args = const []}) {
  final lang = AppLanguageScope.languageOf(context);
  final text = lang == 'es'
      ? es
      : lang == 'ru'
          ? ru
          : en;
  return text.replaceAllMapped(
      RegExp(r'\{(\d+)\}'), (match) => '${args[int.parse(match[1]!)]}');
}

class MembershipSheet extends ConsumerWidget {
  const MembershipSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(proPurchaseProvider);
    final options = {for (final o in state.memberships) o.plan: o};
    final busy = state.loading || state.purchasePending || state.restorePending;
    return FractionallySizedBox(
      heightFactor: .94,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                  child: Text(
                      _copy(context, 'Choose your membership',
                          'Elige tu membresía', 'Выберите подписку'),
                      style: Theme.of(context).textTheme.headlineSmall)),
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close)),
            ]),
            Text(_copy(
                context,
                'All memberships include all premium features.',
                'Todas las membresías incluyen todas las funciones premium.',
                'Все подписки включают все премиум-функции.')),
            if (busy) const LinearProgressIndicator(),
            if (!state.ageEligible)
              Text(_copy(
                  context,
                  'Memberships are available to users age 13 or older.',
                  'Las membresías están disponibles a partir de los 13 años.',
                  'Подписки доступны пользователям от 13 лет.')),
            if (options.isEmpty && !state.loading)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(_copy(
                      context,
                      'Membership purchases are currently unavailable. US launch prices are shown below; local prices and offer eligibility may vary.',
                      'Las compras no están disponibles actualmente. Abajo se muestran los precios de lanzamiento en USD; los precios locales y la elegibilidad pueden variar.',
                      'Покупки сейчас недоступны. Ниже указаны стартовые цены в долларах США; местные цены и условия доступности могут отличаться.'))),
            for (final plan in MembershipPlan.values)
              _MembershipCard(
                plan: plan,
                option: options[plan],
                monthly: options[MembershipPlan.monthly],
                onBuy: !busy &&
                        state.storeAvailable &&
                        state.ageEligible &&
                        !state.isPro &&
                        options[plan] != null
                    ? () => unawaited(ref
                        .read(proPurchaseProvider.notifier)
                        .buyPro(plan: plan))
                    : null,
              ),
            if (state.errorMessage != null)
              Text(userFacingPurchaseError(state.errorMessage),
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            Text(
                _copy(
                    context,
                    'Memberships renew automatically unless canceled in your store account. Cancel before a trial ends to avoid the annual charge. Trial and launch offers are subject to store eligibility.',
                    'Las membresías se renuevan automáticamente hasta que las canceles en la tienda. Cancela antes de que termine la prueba para evitar el cobro anual. Las ofertas dependen de la elegibilidad en la tienda.',
                    'Подписки продлеваются автоматически, пока вы не отмените их в магазине. Отмените пробный период до его окончания, чтобы избежать годовой оплаты. Доступность предложений определяется магазином.'),
                style: Theme.of(context).textTheme.bodySmall),
            Wrap(alignment: WrapAlignment.center, children: [
              TextButton(
                  onPressed: state.ageEligible && !busy
                      ? () => unawaited(ref
                          .read(proPurchaseProvider.notifier)
                          .restorePurchases())
                      : null,
                  child: Text(_copy(context, 'Restore purchases',
                      'Restaurar compras', 'Восстановить покупки'))),
              TextButton(
                  onPressed: () => unawaited(launchUrl(Uri.parse(termsOfUseUrl),
                      mode: LaunchMode.externalApplication)),
                  child: Text(_copy(context, 'Terms of Use', 'Términos de uso',
                      'Условия использования'))),
              TextButton(
                  onPressed: () => unawaited(launchUrl(
                      Uri.parse(privacyPolicyUrl),
                      mode: LaunchMode.externalApplication)),
                  child: Text(_copy(
                      context,
                      'Privacy Policy',
                      'Política de privacidad',
                      'Политика конфиденциальности'))),
            ]),
          ],
        ),
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  final MembershipPlan plan;
  final MembershipOption? option;
  final MembershipOption? monthly;
  final VoidCallback? onBuy;
  const _MembershipCard(
      {required this.plan, this.option, this.monthly, this.onBuy});

  @override
  Widget build(BuildContext context) {
    final annual = plan == MembershipPlan.annual;
    final founding = plan == MembershipPlan.founding;
    final price = option?.price ??
        (founding
            ? '\$29.99'
            : annual
                ? '\$39.99'
                : '\$6.99');
    final renewal =
        option?.renewalPrice ?? (annual || founding ? '\$39.99' : '\$6.99');
    final savings = annual && option != null && monthly != null
        ? annualSavingsPercent(option!, monthly!)
        : annual && option == null && monthly == null
            ? 52
            : null;
    final title = founding
        ? _copy(
            context,
            'Founding member offer',
            'Oferta para miembros fundadores',
            'Предложение для первых участников')
        : annual
            ? _copy(context, 'Annual membership', 'Membresía anual',
                'Годовая подписка')
            : _copy(context, 'Monthly membership', 'Membresía mensual',
                'Месячная подписка');
    final trial = option?.trialDays == 7;
    final language = AppLanguageScope.languageOf(context);
    final equivalent =
        annual && (option == null || option!.currencyCode == 'USD')
            ? NumberFormat.simpleCurrency(name: 'USD', locale: language)
                .format((option?.renewalAmount ?? 39.99) / 12)
            : null;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (founding)
            Text(_copy(context, 'Launch special', 'Oferta de lanzamiento',
                'Стартовое предложение')),
          if (savings != null)
            Text(_copy(context, 'Save {0}%', 'Ahorra {0}%', 'Экономия {0}%',
                args: [savings])),
          const SizedBox(height: 8),
          if (option == null)
            Text(_copy(context, 'US launch price (USD)',
                'Precio de lanzamiento en USD', 'Стартовая цена в USD')),
          Text(price, style: Theme.of(context).textTheme.headlineLarge),
          Text(founding
              ? _copy(context, 'first year', 'el primer año', 'за первый год')
              : annual
                  ? _copy(context, '/ year', '/ año', '/ год')
                  : _copy(context, '/ month', '/ mes', '/ месяц')),
          const SizedBox(height: 8),
          if (plan == MembershipPlan.monthly)
            Text(_copy(
                context,
                'For casual and seasonal wrestlers.',
                'Para luchadores ocasionales y de temporada.',
                'Для нерегулярных и сезонных тренировок.')),
          if (equivalent != null)
            Text(_copy(
                context,
                'Just {0} per month, billed annually.',
                'Solo {0} al mes, con cobro anual.',
                'Всего {0} в месяц при годовой оплате.',
                args: [equivalent])),
          if (annual && (trial || option == null))
            Text(_copy(
                context,
                trial
                    ? '7-day free trial'
                    : '7-day free trial for eligible new members',
                trial
                    ? 'Prueba gratis de 7 días'
                    : 'Prueba gratis de 7 días para nuevos miembros elegibles',
                trial
                    ? '7 дней бесплатно'
                    : '7 дней бесплатно для новых участников, соответствующих условиям')),
          if (annual) ...[
            Text(_copy(context, 'All premium features',
                'Todas las funciones premium', 'Все премиум-функции')),
            Text(_copy(context, 'Year-round training', 'Entrena todo el año',
                'Тренировки круглый год')),
          ],
          Text(founding
              ? _copy(
                  context,
                  'Renews at {0} annually after the first year until canceled.',
                  'Después del primer año se renueva por {0} al año hasta que canceles.',
                  'После первого года продлевается за {0} в год до отмены.',
                  args: [
                      renewal
                    ])
              : annual
                  ? _copy(
                      context,
                      trial
                          ? 'After 7 days free, {0} per year until canceled.'
                          : 'Renews at {0} per year until canceled.',
                      trial
                          ? 'Tras 7 días gratis, {0} al año hasta que canceles.'
                          : 'Se renueva por {0} al año hasta que canceles.',
                      trial
                          ? 'После 7 бесплатных дней — {0} в год до отмены.'
                          : 'Продление за {0} в год до отмены.',
                      args: [renewal])
                  : _copy(
                      context,
                      'Renews at {0} per month until canceled.',
                      'Se renueva por {0} al mes hasta que canceles.',
                      'Продление за {0} в месяц до отмены.',
                      args: [renewal])),
          const SizedBox(height: 12),
          FilledButton(
            key: ValueKey('buy-${plan.name}'),
            onPressed: onBuy,
            child: Text(option == null
                ? _copy(context, 'Currently unavailable', 'No disponible',
                    'Сейчас недоступно')
                : trial
                    ? _copy(
                        context,
                        'Start 7-day free trial',
                        'Iniciar prueba gratis de 7 días',
                        'Начать 7 дней бесплатно')
                    : _copy(context, 'Continue with {0}', 'Continuar por {0}',
                        'Продолжить за {0}',
                        args: [price])),
          ),
        ]),
      ),
    );
  }
}
