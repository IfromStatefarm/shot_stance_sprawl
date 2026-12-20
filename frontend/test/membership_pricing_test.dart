import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shot_stance_sprawl/features/billing/membership_sheet.dart';
import 'package:shot_stance_sprawl/features/drill/providers.dart';
import 'package:shot_stance_sprawl/l10n/app_text.dart';

PricingPhaseWrapper phase(
  int micros,
  String price,
  String period, {
  RecurrenceMode mode = RecurrenceMode.infiniteRecurring,
  int cycles = 0,
  String currency = 'USD',
}) =>
    PricingPhaseWrapper(
        billingCycleCount: cycles,
        billingPeriod: period,
        formattedPrice: price,
        priceAmountMicros: micros,
        priceCurrencyCode: currency,
        recurrenceMode: mode);

SubscriptionOfferDetailsWrapper offer(
        String base, String? id, List<PricingPhaseWrapper> phases) =>
    SubscriptionOfferDetailsWrapper(
      basePlanId: base,
      offerId: id,
      offerTags: const [],
      offerIdToken: '$base-${id ?? 'base'}-token',
      pricingPhases: phases,
    );

List<GooglePlayProductDetails> products(
        {bool trial = true, bool founding = true}) =>
    GooglePlayProductDetails.fromProductDetails(ProductDetailsWrapper(
      description: 'All premium features',
      name: 'Coach Mode',
      productId: coachModeProductId,
      productType: ProductType.subs,
      title: 'Coach Mode',
      subscriptionOfferDetails: [
        offer('annual', null, [phase(39990000, '\$39.99', 'P1Y')]),
        if (founding)
          offer('annual', 'founding-member', [
            phase(29990000, '\$29.99', 'P1Y',
                mode: RecurrenceMode.finiteRecurring, cycles: 1),
            phase(39990000, '\$39.99', 'P1Y'),
          ]),
        offer('monthly', null, [phase(6990000, '\$6.99', 'P1M')]),
        if (trial)
          offer('annual', 'annual-trial', [
            phase(0, '\$0.00', 'P7D',
                mode: RecurrenceMode.finiteRecurring, cycles: 1),
            phase(39990000, '\$39.99', 'P1Y'),
          ]),
      ],
    ));

class FakePurchaseController extends ProPurchaseController {
  final ProPurchaseState initial;
  MembershipPlan? selected;
  FakePurchaseController(this.initial);
  @override
  ProPurchaseState build() => initial;
  @override
  Future<void> buyPro({MembershipPlan plan = MembershipPlan.monthly}) async {
    selected = plan;
  }
}

Future<FakePurchaseController> pumpSheet(
  WidgetTester tester, {
  List<GooglePlayProductDetails>? storeProducts,
  bool ageEligible = true,
  String language = 'en',
  double textScale = 1,
}) async {
  final controller = FakePurchaseController(ProPurchaseState(
    ageEligible: ageEligible,
    storeAvailable: true,
    loading: false,
    products: storeProducts ?? products(),
  ));
  await tester.pumpWidget(ProviderScope(
      overrides: [
        proPurchaseProvider.overrideWith(() => controller),
      ],
      child: MaterialApp(
          home: AppLanguageScope(
        languageCode: language,
        child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: const Scaffold(body: MembershipSheet())),
      ))));
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  test(
      'same product selects distinct monthly, annual trial and founding tokens',
      () {
    final options = membershipOptions(products());
    expect(options.map((o) => o.plan), MembershipPlan.values);
    expect((options[0].product as GooglePlayProductDetails).offerToken,
        'monthly-base-token');
    expect((options[1].product as GooglePlayProductDetails).offerToken,
        'annual-annual-trial-token');
    expect((options[2].product as GooglePlayProductDetails).offerToken,
        'annual-founding-member-token');
    expect(options[1].price,
        '\$39.99'); // Never present the trial's $0 as renewal.
    expect(options[1].trialDays, 7);
    expect(options[2].price, '\$29.99');
    expect(options[2].renewalPrice, '\$39.99');
    expect(annualSavingsPercent(options[1], options[0]), 52);
    expect(membershipOptions(products().reversed.toList())[1].trialDays, 7);
  });

  test(
      'ineligible trial/founding offers never fall back to a different purchase',
      () {
    final state =
        ProPurchaseState(products: products(trial: false, founding: false));
    expect(state.optionFor(MembershipPlan.annual)!.trialDays, 0);
    expect(state.optionFor(MembershipPlan.founding), isNull);
    expect(
        (state.optionFor(MembershipPlan.annual)!.product
                as GooglePlayProductDetails)
            .offerToken,
        'annual-base-token');
  });

  test('unexpected billing phases cannot be sold as the launch offer', () {
    final invalid =
        GooglePlayProductDetails.fromProductDetails(ProductDetailsWrapper(
      description: '',
      name: 'Coach Mode',
      productId: coachModeProductId,
      productType: ProductType.subs,
      title: '',
      subscriptionOfferDetails: [
        offer('annual', 'founding-member', [
          phase(29990000, '\$29.99', 'P1Y',
              mode: RecurrenceMode.finiteRecurring, cycles: 2),
          phase(39990000, '\$39.99', 'P1Y'),
        ]),
        offer('annual', 'annual-trial', [
          phase(0, '\$0', 'P3D', mode: RecurrenceMode.nonRecurring),
          phase(39990000, '\$39.99', 'P1Y'),
        ]),
        offer('monthly', null, [phase(39990000, '\$39.99', 'P1Y')]),
      ],
    ));
    expect(membershipOptions(invalid), isEmpty);
  });

  testWidgets(
      'renewal is visible and founding button selects the founding offer',
      (tester) async {
    final controller = await pumpSheet(tester);
    expect(find.text('SAVE 52%'), findsOneWidget);
    expect(find.text('Equivalent to \$3.33 per month'), findsOneWidget);
    expect(
        find.text(
            'Then \$39.99 per year. Automatically renews unless canceled.'),
        findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('founding-offer')));
    await tester.tap(find.byKey(const Key('founding-offer')));
    await tester.pumpAndSettle();
    final renewal = find.text(
        'Renews at \$39.99 annually after the first year until canceled.');
    await tester.ensureVisible(renewal);
    await tester.pumpAndSettle();
    expect(renewal, findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('buy-founding')));
    await tester.tap(find.byKey(const ValueKey('buy-founding')));
    expect(controller.selected, MembershipPlan.founding);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'no store products shows launch reference prices with disabled checkout',
      (tester) async {
    await pumpSheet(tester, storeProducts: []);
    for (final plan in [MembershipPlan.annual, MembershipPlan.monthly]) {
      expect(
          tester
              .widget<ButtonStyleButton>(
                  find.byKey(ValueKey('buy-${plan.name}')))
              .onPressed,
          isNull);
    }
    expect(find.text('\$6.99/mo'), findsOneWidget);
    expect(find.text('\$39.99 / year'), findsOneWidget);
    expect(find.byKey(const Key('founding-offer')), findsNothing);
  });

  testWidgets('annual base plan never advertises an unavailable trial',
      (tester) async {
    await pumpSheet(tester,
        storeProducts: products(trial: false, founding: false));
    expect(find.text('Start 7-Day Free Trial'), findsNothing);
    expect(find.text('7-day free trial'), findsNothing);
    expect(find.text('\$39.99 per year. Automatically renews unless canceled.'),
        findsOneWidget);
    expect(find.byKey(const Key('founding-offer')), findsNothing);
  });

  testWidgets('age restriction disables every membership purchase',
      (tester) async {
    await pumpSheet(tester, ageEligible: false);
    await tester.ensureVisible(find.byKey(const Key('founding-offer')));
    await tester.tap(find.byKey(const Key('founding-offer')));
    await tester.pumpAndSettle();
    for (final plan in MembershipPlan.values) {
      expect(
          tester
              .widget<ButtonStyleButton>(
                  find.byKey(ValueKey('buy-${plan.name}')))
              .onPressed,
          isNull);
    }
  });

  testWidgets('free access dismisses the paywall without starting a purchase',
      (tester) async {
    final controller = FakePurchaseController(ProPurchaseState(
        ageEligible: true,
        storeAvailable: true,
        loading: false,
        products: products()));
    await tester.pumpWidget(ProviderScope(
        overrides: [
          proPurchaseProvider.overrideWith(() => controller),
        ],
        child: MaterialApp(
            home: Builder(
                builder: (context) => Scaffold(
                      body: TextButton(
                          onPressed: () => showMembershipPlans(context),
                          child: const Text('Open membership')),
                    )))));
    await tester.tap(find.text('Open membership'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('continue-free')));
    await tester.tap(find.byKey(const Key('continue-free')));
    await tester.pumpAndSettle();
    expect(find.byType(MembershipSheet), findsNothing);
    expect(controller.selected, isNull);
  });

  for (final language in ['en', 'es', 'ru']) {
    testWidgets(
        'membership copy fits a narrow screen with large text: $language',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpSheet(tester, language: language, textScale: 2);
      await tester.ensureVisible(find.byKey(const Key('founding-offer')));
      await tester.tap(find.byKey(const Key('founding-offer')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('buy-founding')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
