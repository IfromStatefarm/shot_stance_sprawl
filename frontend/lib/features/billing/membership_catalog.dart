import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

// The existing Play product represents Coach Mode entitlement. Its legacy ID
// does not constrain the billing period: base plans select monthly or annual.
const coachModeProductId = 'snap_go_pro_monthly';

enum MembershipPlan { monthly, annual, founding }

class MembershipOption {
  final MembershipPlan plan;
  final ProductDetails product;
  final String price;
  final String renewalPrice;
  final double renewalAmount;
  final String currencyCode;
  final int trialDays;

  const MembershipOption({
    required this.plan,
    required this.product,
    required this.price,
    required this.renewalPrice,
    required this.renewalAmount,
    required this.currencyCode,
    this.trialDays = 0,
  });
}

List<MembershipOption> membershipOptions(List<ProductDetails> products) {
  final options = <MembershipPlan, MembershipOption>{};
  for (final product in products) {
    if (product.id != coachModeProductId) continue;
    if (product is! GooglePlayProductDetails) {
      // The existing Apple product remains monthly. Annual Apple products must
      // be configured separately before enabling them for an iOS launch.
      options[MembershipPlan.monthly] = MembershipOption(
        plan: MembershipPlan.monthly,
        product: product,
        price: product.price,
        renewalPrice: product.price,
        renewalAmount: product.rawPrice,
        currencyCode: product.currencyCode,
      );
      continue;
    }
    final index = product.subscriptionIndex;
    final offers = product.productDetails.subscriptionOfferDetails;
    if (index == null ||
        offers == null ||
        index < 0 ||
        index >= offers.length) {
      continue;
    }
    final offer = offers[index];
    final phases = offer.pricingPhases;
    if (offer.installmentPlanDetails != null ||
        phases.isEmpty ||
        offer.offerIdToken.isEmpty) {
      continue;
    }
    final renewal = phases.last;
    if (renewal.recurrenceMode != RecurrenceMode.infiniteRecurring ||
        renewal.priceAmountMicros <= 0 ||
        phases.any((p) => p.priceCurrencyCode != renewal.priceCurrencyCode)) {
      continue;
    }
    MembershipPlan? plan;
    var trialDays = 0;
    if (offer.basePlanId == 'monthly' &&
        offer.offerId == null &&
        phases.length == 1 &&
        renewal.billingPeriod == 'P1M') {
      plan = MembershipPlan.monthly;
    } else if (offer.basePlanId == 'annual' && renewal.billingPeriod == 'P1Y') {
      if (offer.offerId == null && phases.length == 1) {
        plan = MembershipPlan.annual;
      } else if (offer.offerId == 'annual-trial' &&
          phases.length == 2 &&
          phases.first.priceAmountMicros == 0 &&
          const {'P7D', 'P1W'}.contains(phases.first.billingPeriod) &&
          _onePhase(phases.first)) {
        plan = MembershipPlan.annual;
        trialDays = 7;
      } else if (offer.offerId == 'founding-member' &&
          phases.length == 2 &&
          phases.first.billingPeriod == 'P1Y' &&
          phases.first.recurrenceMode == RecurrenceMode.finiteRecurring &&
          phases.first.billingCycleCount == 1 &&
          phases.first.priceAmountMicros > 0 &&
          phases.first.priceAmountMicros < renewal.priceAmountMicros) {
        plan = MembershipPlan.founding;
      }
    }
    if (plan == null) continue;
    final option = MembershipOption(
      plan: plan,
      product: product,
      price: plan == MembershipPlan.founding
          ? phases.first.formattedPrice
          : renewal.formattedPrice,
      renewalPrice: renewal.formattedPrice,
      renewalAmount: renewal.priceAmountMicros / 1000000,
      currencyCode: renewal.priceCurrencyCode,
      trialDays: trialDays,
    );
    // Prefer a store-eligible trial over the full-price annual base plan,
    // regardless of the order returned by Play.
    if (options[plan] == null || option.trialDays > options[plan]!.trialDays) {
      options[plan] = option;
    }
  }
  return [
    for (final plan in MembershipPlan.values)
      if (options[plan] != null) options[plan]!
  ];
}

bool _onePhase(PricingPhaseWrapper phase) =>
    phase.recurrenceMode == RecurrenceMode.nonRecurring ||
    (phase.recurrenceMode == RecurrenceMode.finiteRecurring &&
        phase.billingCycleCount == 1);

int? annualSavingsPercent(MembershipOption annual, MembershipOption monthly) {
  if (annual.currencyCode != monthly.currencyCode ||
      monthly.renewalAmount <= 0) {
    return null;
  }
  final savings =
      (1 - annual.renewalAmount / (monthly.renewalAmount * 12)) * 100;
  // Round down so the claim never overstates savings in localized markets.
  return savings >= 1 ? savings.floor() : null;
}
