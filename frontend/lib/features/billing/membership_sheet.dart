import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_theme.dart';
import '../../l10n/app_text.dart';
import '../drill/providers.dart';
import 'team_licensing_screen.dart';

Future<void> showMembershipPlans(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF0C0C0E),
      constraints: const BoxConstraints(maxWidth: 640),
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
    final annual = state.optionFor(MembershipPlan.annual);
    final monthly = state.optionFor(MembershipPlan.monthly);
    final founding = state.optionFor(MembershipPlan.founding);
    final busy = state.loading || state.purchasePending || state.restorePending;
    final canBuy =
        !busy && state.storeAvailable && state.ageEligible && !state.isPro;
    final annualPrice = annual?.price ?? '\$39.99';
    final monthlyPrice = monthly?.price ?? '\$6.99';
    final trial = annual == null || annual.trialDays == 7;
    final savings = annual != null && monthly != null
        ? annualSavingsPercent(annual, monthly)
        : annual == null && monthly == null
            ? 52
            : null;
    final monthlyEquivalent = NumberFormat.simpleCurrency(
      name: annual?.currencyCode ?? 'USD',
      locale: AppLanguageScope.languageOf(context),
    ).format((annual?.renewalAmount ?? 39.99) / 12);

    void buy(MembershipPlan plan) =>
        unawaited(ref.read(proPurchaseProvider.notifier).buyPro(plan: plan));

    return FractionallySizedBox(
      heightFactor: .97,
      child: Theme(
        data: AppTheme.dark(),
        child: Material(
          color: const Color(0xFF0C0C0E),
          child: Stack(children: [
            SingleChildScrollView(
              key: const Key('membership-scroll'),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _MembershipHero(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Benefit(
                            text: _copy(
                                context,
                                'Unlimited shadow wrestling workouts',
                                'Entrenamientos ilimitados de lucha sin compañero',
                                'Неограниченные тренировки по борьбе с тенью')),
                        _Benefit(
                            text: _copy(
                                context,
                                'Unlock every challenge and achievement',
                                'Desbloquea todos los retos y logros',
                                'Откройте все испытания и достижения')),
                        _Benefit(
                            text: _copy(
                                context,
                                'Customize your personal training routine',
                                'Personaliza tu rutina de entrenamiento',
                                'Настройте личную программу тренировок')),
                        _Benefit(
                            text: _copy(
                                context,
                                'Track your progress throughout the season',
                                'Sigue tu progreso durante toda la temporada',
                                'Следите за прогрессом в течение сезона')),
                        const SizedBox(height: 20),
                        if (busy) const LinearProgressIndicator(),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B191D),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: AppBrandColors.red, width: 1.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 12,
                                  runSpacing: 8,
                                  children: [
                                    Text(
                                        _copy(
                                            context,
                                            'Annual membership',
                                            'Membresía anual',
                                            'Годовая подписка'),
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700)),
                                    if (savings != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                            color: AppBrandColors.gold,
                                            borderRadius:
                                                BorderRadius.circular(6)),
                                        child: Text(
                                            _copy(context, 'SAVE {0}%',
                                                'AHORRA {0}%', 'ЭКОНОМИЯ {0}%',
                                                args: [savings]),
                                            style: const TextStyle(
                                                color: AppBrandColors.black,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 12)),
                                      ),
                                  ]),
                              const SizedBox(height: 10),
                              Text(
                                  _copy(context, '{0} / year', '{0} / año',
                                      '{0} / год', args: [annualPrice]),
                                  style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 3),
                              Text(
                                  _copy(
                                      context,
                                      'Equivalent to {0} per month',
                                      'Equivale a {0} al mes',
                                      'Эквивалент {0} в месяц',
                                      args: [monthlyEquivalent]),
                                  style: const TextStyle(
                                      color: Color(0xFFCCC7CF))),
                              if (annual == null) const _ReferencePrice(),
                              const SizedBox(height: 16),
                              FilledButton(
                                key: const ValueKey('buy-annual'),
                                style: FilledButton.styleFrom(
                                    backgroundColor: AppBrandColors.red,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(54),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 14),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12))),
                                onPressed: canBuy && annual != null
                                    ? () => buy(MembershipPlan.annual)
                                    : null,
                                child: Text(
                                    trial
                                        ? _copy(
                                            context,
                                            'Start 7-Day Free Trial',
                                            'Iniciar prueba gratis de 7 días',
                                            'Начать 7 дней бесплатно')
                                        : _copy(
                                            context,
                                            'Continue with Annual Membership',
                                            'Continuar con membresía anual',
                                            'Продолжить с годовой подпиской'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                  _copy(
                                      context,
                                      trial
                                          ? 'Then {0} per year. Automatically renews unless canceled.'
                                          : '{0} per year. Automatically renews unless canceled.',
                                      trial ? 'Después, {0} al año. Se renueva automáticamente hasta que canceles.' : '{0} al año. Se renueva automáticamente hasta que canceles.',
                                      trial ? 'Затем {0} в год. Автоматическое продление до отмены.' : '{0} в год. Автоматическое продление до отмены.',
                                      args: [
                                        annual?.renewalPrice ?? annualPrice
                                      ]),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFFCCC7CF))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          key: const ValueKey('buy-monthly'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFF77717C)),
                              padding: const EdgeInsets.all(16),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14))),
                          onPressed: canBuy && monthly != null
                              ? () => buy(MembershipPlan.monthly)
                              : null,
                          child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text(
                                    _copy(
                                        context,
                                        'Monthly membership',
                                        'Membresía mensual',
                                        'Месячная подписка'),
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700)),
                                Text(
                                    _copy(context, '{0}/mo', '{0}/mes',
                                        '{0}/мес.', args: [monthlyPrice]),
                                    style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800)),
                              ]),
                        ),
                        const SizedBox(height: 6),
                        Text(
                            _copy(
                                context,
                                '{0} per month. Automatically renews unless canceled.',
                                '{0} al mes. Se renueva automáticamente hasta que canceles.',
                                '{0} в месяц. Автоматическое продление до отмены.',
                                args: [
                                  monthly?.renewalPrice ?? monthlyPrice
                                ]),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 11, color: Color(0xFFB4AFB9))),
                        if (monthly == null) const _ReferencePrice(),
                        const SizedBox(height: 8),
                        TextButton(
                          key: const Key('continue-free'),
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48)),
                          child: Text(
                              _copy(
                                  context,
                                  'Continue with limited free access',
                                  'Continuar con acceso gratuito limitado',
                                  'Продолжить с ограниченным бесплатным доступом'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  decoration: TextDecoration.underline)),
                        ),
                        if (!state.ageEligible)
                          _Notice(
                              text: _copy(
                                  context,
                                  'Memberships are available to users age 13 or older.',
                                  'Las membresías están disponibles a partir de los 13 años.',
                                  'Подписки доступны пользователям от 13 лет.'))
                        else if (annual == null && !busy)
                          _Notice(
                              text: _copy(
                                  context,
                                  'Purchases are currently unavailable. Trial is for eligible new members.',
                                  'Las compras no están disponibles actualmente. La prueba es para nuevos miembros elegibles.',
                                  'Покупки сейчас недоступны. Пробный период доступен новым участникам, соответствующим условиям.')),
                        if (state.errorMessage != null)
                          _Notice(
                              text:
                                  userFacingPurchaseError(state.errorMessage)),
                        if (annual?.trialDays == 7)
                          _Notice(
                              text: _copy(
                                  context,
                                  'Cancel before the 7-day trial ends to avoid the annual charge.',
                                  'Cancela antes de que termine la prueba de 7 días para evitar el cobro anual.',
                                  'Отмените подписку до окончания 7 дней, чтобы избежать годовой оплаты.')),
                        if (founding != null)
                          ExpansionTile(
                            key: const Key('founding-offer'),
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                                _copy(
                                    context,
                                    'Founding member offer',
                                    'Oferta para miembros fundadores',
                                    'Предложение для первых участников'),
                                style: const TextStyle(fontSize: 14)),
                            subtitle: Text(_copy(context, '{0} first year',
                                '{0} el primer año', '{0} за первый год',
                                args: [founding.price])),
                            children: [
                              Text(_copy(
                                  context,
                                  'Renews at {0} annually after the first year until canceled.',
                                  'Después del primer año se renueva por {0} al año hasta que canceles.',
                                  'После первого года продлевается за {0} в год до отмены.',
                                  args: [founding.renewalPrice])),
                              TextButton(
                                  key: const ValueKey('buy-founding'),
                                  onPressed: canBuy
                                      ? () => buy(MembershipPlan.founding)
                                      : null,
                                  child: Text(_copy(
                                      context,
                                      'Choose founding offer',
                                      'Elegir oferta para fundadores',
                                      'Выбрать стартовое предложение'))),
                            ],
                          ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          key: const Key('membership-team-licensing'),
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => const TeamLicensingScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.groups_outlined),
                          label: Text(_copy(context, 'View team packages',
                              'Ver paquetes de equipo', 'Тарифы для команды')),
                        ),
                        const SizedBox(height: 8),
                        Wrap(alignment: WrapAlignment.center, children: [
                          TextButton(
                              onPressed: state.ageEligible && !busy
                                  ? () => unawaited(ref
                                      .read(proPurchaseProvider.notifier)
                                      .restorePurchases())
                                  : null,
                              child: Text(_copy(
                                  context,
                                  'Restore purchases',
                                  'Restaurar compras',
                                  'Восстановить покупки'))),
                          TextButton(
                              onPressed: () => unawaited(launchUrl(
                                  Uri.parse(termsOfUseUrl),
                                  mode: LaunchMode.externalApplication)),
                              child: Text(_copy(context, 'Terms of Use',
                                  'Términos de uso', 'Условия использования'))),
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
                ],
              ),
            ),
            Positioned(
                top: 8,
                right: 8,
                child: IconButton.filledTonal(
                    onPressed: () => Navigator.pop(context),
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    style: IconButton.styleFrom(
                        backgroundColor: const Color(0xB3000000),
                        foregroundColor: Colors.white),
                    icon: const Icon(Icons.close))),
          ]),
        ),
      ),
    );
  }
}

class _MembershipHero extends StatelessWidget {
  const _MembershipHero();
  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1.22,
        child: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/snap_and_go_membership.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              semanticLabel: 'Snap & Go Wrestling Coach'),
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                Colors.transparent,
                Color(0x050C0C0E),
                Color(0xFF0C0C0E)
              ],
                      stops: [
                0,
                .55,
                1
              ]))),
        ]),
      );
}

class _Benefit extends StatelessWidget {
  final String text;
  const _Benefit({required this.text});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.check_circle,
                  color: AppBrandColors.gold, size: 19)),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600))),
        ]),
      );
}

class _ReferencePrice extends StatelessWidget {
  const _ReferencePrice();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
            _copy(
                context,
                'US launch price (USD). Local prices may vary.',
                'Precio de lanzamiento en USD. Los precios locales pueden variar.',
                'Стартовая цена в USD. Местные цены могут отличаться.'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Color(0xFFB4AFB9))),
      );
}

class _Notice extends StatelessWidget {
  final String text;
  const _Notice({required this.text});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Color(0xFFCCC7CF))),
      );
}
