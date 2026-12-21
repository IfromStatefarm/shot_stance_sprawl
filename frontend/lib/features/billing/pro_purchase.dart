import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../core/firebase_bootstrap.dart';
import '../compliance/compliance.dart';
import 'data/pro_purchase_repository.dart';
import 'membership_catalog.dart';
import 'team_license.dart';

export 'membership_catalog.dart';

const Set<String> proProductIds = {coachModeProductId};
final subscriptionProductIds = {
  ...proProductIds,
  ...TeamLicensePlan.all.map((plan) => plan.productId)
};
const String privacyPolicyUrl =
    'https://keepkidswrestling.com/snap-and-go/privacy';
const String termsOfUseUrl = 'https://keepkidswrestling.com/snap-and-go/terms';
const String coachModeUnavailableMessage =
    'Coach Mode purchases are temporarily unavailable. Please try again later.';

String subscriptionManagementUrl(TargetPlatform platform,
    {String productId = 'snap_go_pro_monthly'}) {
  if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
    return 'https://apps.apple.com/account/subscriptions';
  }
  return 'https://play.google.com/store/account/subscriptions'
      '?sku=${Uri.encodeQueryComponent(productId)}&package=com.snapandgo.shadowwrestling';
}

bool shouldCompleteVerifiedPurchase({
  required bool pendingCompletePurchase,
  required bool verificationSucceeded,
}) {
  return pendingCompletePurchase && verificationSucceeded;
}

String userFacingPurchaseError(
  String? message, {
  String fallback = coachModeUnavailableMessage,
}) {
  final trimmed = message?.trim();
  if (trimmed == null || trimmed.isEmpty) return fallback;
  if (subscriptionProductIds.any(trimmed.contains)) return fallback;
  return trimmed;
}

const Object _unset = Object();

String storeAccountToken(String uid) {
  final bytes = sha256
      .convert(utf8.encode('snap-and-go-store-account:$uid'))
      .bytes
      .take(16)
      .toList();
  bytes[6] = (bytes[6] & 0x0f) | 0x50;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0'));
  final compact = hex.join();
  return '${compact.substring(0, 8)}-'
      '${compact.substring(8, 12)}-'
      '${compact.substring(12, 16)}-'
      '${compact.substring(16, 20)}-'
      '${compact.substring(20)}';
}

@immutable
class ProPurchaseState {
  final bool isPro;
  final bool ageEligible;
  final bool storeAvailable;
  final bool loading;
  final bool purchasePending;
  final bool restorePending;
  final List<ProductDetails> products;
  final String? activeProductId;
  final DateTime? expiresAt;
  final bool willRenew;
  final String entitlementStatus;
  final String entitlementSource;
  final String? errorMessage;

  const ProPurchaseState({
    this.isPro = false,
    this.ageEligible = false,
    this.storeAvailable = false,
    this.loading = true,
    this.purchasePending = false,
    this.restorePending = false,
    this.products = const [],
    this.activeProductId,
    this.expiresAt,
    this.willRenew = false,
    this.entitlementStatus = 'inactive',
    this.entitlementSource = 'personal',
    this.errorMessage,
  });

  List<MembershipOption> get memberships => membershipOptions(products);

  MembershipOption? optionFor(MembershipPlan plan) {
    for (final option in memberships) {
      if (option.plan == plan) return option;
    }
    return null;
  }

  ProductDetails? get primaryProduct =>
      optionFor(MembershipPlan.monthly)?.product ??
      memberships.firstOrNull?.product;

  bool get canViewPlans =>
      ageEligible && !isPro && !purchasePending && !restorePending;

  bool get canBuy =>
      canViewPlans && storeAvailable && !loading && memberships.isNotEmpty;

  ProPurchaseState copyWith({
    bool? isPro,
    bool? ageEligible,
    bool? storeAvailable,
    bool? loading,
    bool? purchasePending,
    bool? restorePending,
    List<ProductDetails>? products,
    Object? activeProductId = _unset,
    Object? expiresAt = _unset,
    bool? willRenew,
    String? entitlementStatus,
    String? entitlementSource,
    Object? errorMessage = _unset,
  }) {
    return ProPurchaseState(
      isPro: isPro ?? this.isPro,
      ageEligible: ageEligible ?? this.ageEligible,
      storeAvailable: storeAvailable ?? this.storeAvailable,
      loading: loading ?? this.loading,
      purchasePending: purchasePending ?? this.purchasePending,
      restorePending: restorePending ?? this.restorePending,
      products: products ?? this.products,
      activeProductId: identical(activeProductId, _unset)
          ? this.activeProductId
          : activeProductId as String?,
      expiresAt: identical(expiresAt, _unset)
          ? this.expiresAt
          : expiresAt as DateTime?,
      willRenew: willRenew ?? this.willRenew,
      entitlementStatus: entitlementStatus ?? this.entitlementStatus,
      entitlementSource: entitlementSource ?? this.entitlementSource,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

class ProPurchaseController extends Notifier<ProPurchaseState> {
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _membershipSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _teamSubscription;
  String? _watchedTeamId;
  String? _teamLicenseSignature;
  Timer? _expiryTimer;
  Timer? _periodicRefreshTimer;
  ProPurchaseRepository? _repository;
  String? _entitlementUid;

  @override
  ProPurchaseState build() {
    final ageEligible =
        ref.watch(ageEligibilityProvider).allowsConnectedFeatures;
    if (!ageEligible) {
      return const ProPurchaseState(
        ageEligible: false,
        loading: false,
        errorMessage: 'Purchases are available only to users age 13 or older.',
      );
    }
    _purchaseSubscription = _iap.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        state = state.copyWith(
          purchasePending: false,
          restorePending: false,
          errorMessage: 'Purchase update failed: $error',
        );
      },
    );
    ref.onDispose(() {
      _purchaseSubscription?.cancel();
      _authSubscription?.cancel();
      _membershipSubscription?.cancel();
      _teamSubscription?.cancel();
      _expiryTimer?.cancel();
      _periodicRefreshTimer?.cancel();
    });
    unawaited(_initialize());
    return const ProPurchaseState(ageEligible: true);
  }

  Future<void> _initialize() async {
    try {
      if (FirebaseBootstrap.isAvailable) {
        _repository = await ProPurchaseRepository.create();
        await _repository!.removeLegacyEntitlement();
        _authSubscription = FirebaseAuth.instance.userChanges().listen((user) {
          if (user?.uid == _entitlementUid) return;
          _clearEntitlement();
          _watchTeamAccess(user?.uid);
          if (user != null) unawaited(_refreshEntitlement(showErrors: false));
        });
        await _refreshEntitlement(showErrors: false);
        _periodicRefreshTimer = Timer.periodic(
          const Duration(minutes: 15),
          (_) => unawaited(_refreshEntitlement(showErrors: false)),
        );
      }
    } catch (error) {
      debugPrint('Subscription entitlement initialization failed: $error');
    }

    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(
          storeAvailable: false,
          loading: false,
          errorMessage: 'Store purchases are unavailable on this device.',
        );
        return;
      }

      final response = await _iap.queryProductDetails(subscriptionProductIds);
      final missingProduct = response.notFoundIDs.any(proProductIds.contains)
          ? coachModeUnavailableMessage
          : null;

      state = state.copyWith(
        storeAvailable: true,
        loading: false,
        products: response.productDetails,
        errorMessage: response.error?.message ?? missingProduct,
      );
    } catch (error) {
      state = state.copyWith(
        loading: false,
        errorMessage: 'Could not load store products: $error',
      );
    }
  }

  Future<void> buyPro({MembershipPlan plan = MembershipPlan.monthly}) async {
    if (!state.canViewPlans || state.loading || !state.storeAvailable) return;
    await _buyProduct(state.optionFor(plan)?.product);
  }

  Future<void> buyTeamLicense(TeamLicensePlan plan) async {
    final user = FirebaseBootstrap.isAvailable
        ? FirebaseAuth.instance.currentUser
        : null;
    if (user == null) {
      state = state.copyWith(
          errorMessage:
              'Sign in and create a team before buying a team license.');
      return;
    }
    final membership = await FirebaseFirestore.instance
        .doc('users/${user.uid}/privateData/team')
        .get();
    if (membership.data()?['role'] != 'owner') {
      state = state.copyWith(
          errorMessage: 'Only the team creator can buy a team license.');
      return;
    }
    final teamId = membership.data()!['teamId'];
    final teamDocument =
        await FirebaseFirestore.instance.doc('teams/$teamId').get();
    final rawLicense = teamDocument.data()?['license'];
    if (rawLicense is Map) {
      final license =
          TeamLicense.fromMap(Map<String, dynamic>.from(rawLicense));
      if (license.isActive ||
          (license.status == 'capacity_exceeded' &&
              (license.expiresAt?.isAfter(DateTime.now()) ?? false))) {
        state = state.copyWith(
            errorMessage:
                'Manage your current subscription before changing packages.');
        return;
      }
    }
    final roster = await FirebaseFirestore.instance
        .collection('teams/$teamId/members')
        .get();
    if (roster.docs.where((doc) => doc.id != user.uid).length > plan.capacity) {
      state = state.copyWith(
          errorMessage:
              'Choose a package with enough seats for your current wrestlers.');
      return;
    }
    ProductDetails? product;
    for (final candidate in state.products) {
      if (candidate.id == plan.productId) product = candidate;
    }
    await _buyProduct(product);
  }

  Future<void> _buyProduct(ProductDetails? product) async {
    if (state.purchasePending || state.restorePending) return;
    if (!state.ageEligible) {
      state = state.copyWith(
        errorMessage: 'Purchases are available only to users age 13 or older.',
      );
      return;
    }
    if (product == null) {
      state = state.copyWith(
        errorMessage: coachModeUnavailableMessage,
      );
      return;
    }
    final user = FirebaseBootstrap.isAvailable
        ? FirebaseAuth.instance.currentUser
        : null;
    if (user == null) {
      state = state.copyWith(
        errorMessage: 'Sign in before subscribing so Pro follows your account.',
      );
      return;
    }

    try {
      state = state.copyWith(purchasePending: true, errorMessage: null);
      // Flutter's cross-store API represents auto-renewing subscriptions as
      // non-consumables. Product configuration determines that it renews.
      // Pass the exact eligible plan/offer returned by Play, including its
      // token; never infer the offer from a shared product ID or list order.
      final purchaseParam = product is GooglePlayProductDetails
          ? GooglePlayPurchaseParam(
              productDetails: product,
              offerToken: product.offerToken,
              applicationUserName: storeAccountToken(user.uid),
            )
          : PurchaseParam(
              productDetails: product,
              applicationUserName: storeAccountToken(user.uid),
            );
      final purchaseStarted = await _iap.buyNonConsumable(
        purchaseParam: purchaseParam,
      );
      if (!purchaseStarted) {
        state = state.copyWith(
          purchasePending: false,
          errorMessage: 'The store could not start this purchase. Try again.',
        );
      }
    } catch (error) {
      state = state.copyWith(
        purchasePending: false,
        errorMessage: 'Could not start purchase: $error',
      );
    }
  }

  Future<void> restorePurchases() async {
    if (!state.ageEligible) {
      state = state.copyWith(
        errorMessage: 'Purchases are available only to users age 13 or older.',
      );
      return;
    }
    if (!FirebaseBootstrap.isAvailable ||
        FirebaseAuth.instance.currentUser == null) {
      state = state.copyWith(
        errorMessage: 'Sign in before restoring purchases.',
      );
      return;
    }
    try {
      state = state.copyWith(restorePending: true, errorMessage: null);
      await _iap.restorePurchases();
      await _refreshEntitlement(showErrors: false);
      state = state.copyWith(restorePending: false);
    } catch (error) {
      state = state.copyWith(
        restorePending: false,
        errorMessage: 'Could not restore purchases: $error',
      );
    }
  }

  Future<void> setDebugOverride(bool isPro) async {
    if (!kDebugMode) return;
    final repository = _repository ?? await ProPurchaseRepository.create();
    _repository = repository;
    await repository.saveDebugOverride(isPro);
    if (isPro) {
      state = state.copyWith(isPro: true, entitlementStatus: 'debug');
    } else {
      await _refreshEntitlement(showErrors: false);
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      var verificationSucceeded = false;
      if (purchase.status == PurchaseStatus.pending) {
        state = state.copyWith(purchasePending: true);
        continue;
      }

      if (purchase.status == PurchaseStatus.error) {
        state = state.copyWith(
          purchasePending: false,
          restorePending: false,
          errorMessage: purchase.error?.message ?? 'Purchase failed.',
        );
      } else if (purchase.status == PurchaseStatus.canceled) {
        state = state.copyWith(
          purchasePending: false,
          restorePending: false,
          errorMessage: null,
        );
      } else if ((purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored) &&
          subscriptionProductIds.contains(purchase.productID)) {
        try {
          final repository =
              _repository ?? await ProPurchaseRepository.create();
          _repository = repository;
          final entitlement = await repository.verifyPurchase(
            productId: purchase.productID,
            source: purchase.verificationData.source,
            verificationData: purchase.verificationData.serverVerificationData,
            purchaseId: purchase.purchaseID,
          );
          _applyEntitlement(entitlement);
          verificationSucceeded = true;
          if (!entitlement.isActiveAt(DateTime.now())) {
            state = state.copyWith(
              errorMessage: 'This subscription is no longer active.',
            );
          }
        } catch (error) {
          state = state.copyWith(errorMessage: _verificationError(error));
        }
      }

      // Never acknowledge or finish a new transaction until the trusted
      // backend has verified it. An unverified transaction stays available
      // for the store to redeliver after a temporary server failure.
      if (shouldCompleteVerifiedPurchase(
        pendingCompletePurchase: purchase.pendingCompletePurchase,
        verificationSucceeded: verificationSucceeded,
      )) {
        try {
          await _iap.completePurchase(purchase);
        } catch (error) {
          state = state.copyWith(
            errorMessage: 'Could not finish the store transaction: $error',
          );
        }
      }
    }

    state = state.copyWith(purchasePending: false, restorePending: false);
  }

  Future<void> _refreshEntitlement({required bool showErrors}) async {
    final repository = _repository;
    final user = FirebaseBootstrap.isAvailable
        ? FirebaseAuth.instance.currentUser
        : null;
    if (repository == null || user == null) {
      _clearEntitlement();
      return;
    }
    final requestedUid = user.uid;
    try {
      final entitlement = await repository.refreshEntitlement();
      if (FirebaseAuth.instance.currentUser?.uid != requestedUid) return;
      _applyEntitlement(entitlement);
    } catch (error) {
      if (showErrors) {
        state = state.copyWith(errorMessage: _verificationError(error));
      }
      // Never extend an expired entitlement when the server is unreachable.
      final expiry = state.expiresAt;
      if (expiry == null || !expiry.isAfter(DateTime.now().toUtc())) {
        _clearEntitlement();
      }
    }
  }

  void _applyEntitlement(SubscriptionEntitlement entitlement) {
    final debugOverride = kDebugMode && (_repository?.debugIsPro ?? false);
    final isActive = entitlement.isActiveAt(DateTime.now());
    _entitlementUid = entitlement.userId;
    _expiryTimer?.cancel();
    final expiry = entitlement.expiresAt;
    if (isActive && expiry != null) {
      _expiryTimer = Timer(expiry.difference(DateTime.now().toUtc()), () {
        _clearEntitlement();
        unawaited(_refreshEntitlement(showErrors: false));
      });
    }
    state = state.copyWith(
      isPro: isActive || debugOverride,
      activeProductId: isActive ? entitlement.productId : null,
      expiresAt: isActive ? entitlement.expiresAt : null,
      willRenew: isActive && entitlement.willRenew,
      entitlementSource: entitlement.source,
      entitlementStatus:
          debugOverride && !isActive ? 'debug' : entitlement.status,
      errorMessage: null,
    );
  }

  void _clearEntitlement() {
    _expiryTimer?.cancel();
    _entitlementUid = null;
    final debugOverride = kDebugMode && (_repository?.debugIsPro ?? false);
    state = state.copyWith(
      isPro: debugOverride,
      activeProductId: null,
      expiresAt: null,
      willRenew: false,
      entitlementStatus: debugOverride ? 'debug' : 'inactive',
      entitlementSource: 'personal',
    );
  }

  void _watchTeamAccess(String? uid) {
    unawaited(_membershipSubscription?.cancel());
    unawaited(_teamSubscription?.cancel());
    _watchedTeamId = null;
    _teamLicenseSignature = null;
    if (uid == null) return;
    _membershipSubscription = FirebaseFirestore.instance
        .doc('users/$uid/privateData/team')
        .snapshots()
        .listen((membership) {
      final teamId = membership.data()?['teamId'] as String?;
      if (teamId == _watchedTeamId) return;
      _watchedTeamId = teamId;
      _teamLicenseSignature = null;
      unawaited(_teamSubscription?.cancel());
      if (state.entitlementSource == 'team') _clearEntitlement();
      unawaited(_refreshEntitlement(showErrors: false));
      if (teamId == null) return;
      _teamSubscription = FirebaseFirestore.instance
          .doc('teams/$teamId')
          .snapshots()
          .listen((team) {
        final license = team.data()?['license'] as Map?;
        final signature =
            '${team.data()?['status']}:${license?['active']}:${license?['productId']}:${license?['expiresAt']}:${license?['capacity']}';
        if (signature == _teamLicenseSignature) return;
        _teamLicenseSignature = signature;
        if (state.entitlementSource == 'team') _clearEntitlement();
        unawaited(_refreshEntitlement(showErrors: false));
      }, onError: (Object error) {
        if (state.entitlementSource == 'team') _clearEntitlement();
      });
    }, onError: (Object error) {
      if (state.entitlementSource == 'team') _clearEntitlement();
    });
  }

  String _verificationError(Object error) {
    if (error is FirebaseFunctionsException) {
      return error.message ?? 'Purchase could not be verified.';
    }
    return 'Purchase could not be verified. Please try again.';
  }
}
