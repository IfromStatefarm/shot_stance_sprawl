import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/billing/pro_purchase.dart';
import 'package:shot_stance_sprawl/features/billing/data/pro_purchase_repository.dart';

void main() {
  test('store account tokens are stable UUIDs and do not expose the uid', () {
    final token = storeAccountToken('firebase-user-123');

    expect(token, 'f3a771a1-e34f-5c7e-b4c6-a49b28bb92ad');
    expect(token, matches(RegExp(r'^[a-f0-9-]{36}$')));
    expect(token, storeAccountToken('firebase-user-123'));
    expect(token, isNot(contains('firebase-user-123')));
    expect(token, isNot(storeAccountToken('another-user')));
  });

  test('purchase errors never expose internal product identifiers', () {
    const rawError =
        'Missing store product: snap_go_pro_monthly. Contact support.';

    final message = userFacingPurchaseError(
      rawError,
      fallback: 'Custom callouts require Coach Mode. Try again in a moment.',
    );

    expect(
        message, 'Custom callouts require Coach Mode. Try again in a moment.');
    expect(message, isNot(contains('snap_go_pro_monthly')));
  });

  test('purchase errors preserve useful user-facing messages', () {
    expect(
      userFacingPurchaseError(
          'Store purchases are unavailable on this device.'),
      'Store purchases are unavailable on this device.',
    );
  });

  test('store transactions are completed only after server verification', () {
    expect(
      shouldCompleteVerifiedPurchase(
        pendingCompletePurchase: true,
        verificationSucceeded: true,
      ),
      isTrue,
    );
    expect(
      shouldCompleteVerifiedPurchase(
        pendingCompletePurchase: true,
        verificationSucceeded: false,
      ),
      isFalse,
    );
    expect(
      shouldCompleteVerifiedPurchase(
        pendingCompletePurchase: false,
        verificationSucceeded: true,
      ),
      isFalse,
    );
  });

  test('subscription management links target the correct store', () {
    expect(
      subscriptionManagementUrl(TargetPlatform.android),
      contains('play.google.com/store/account/subscriptions'),
    );
    expect(
      subscriptionManagementUrl(TargetPlatform.android),
      contains('com.snapandgo.shadowwrestling'),
    );
    expect(
      subscriptionManagementUrl(TargetPlatform.iOS),
      'https://apps.apple.com/account/subscriptions',
    );
  });

  group('SubscriptionEntitlement', () {
    test('team-provided access carries its source and expires normally', () {
      final now = DateTime.utc(2026, 12, 20);
      final entitlement = SubscriptionEntitlement.fromMap({
        'active': true,
        'status': 'active',
        'productId': 'snap_go_team_30_annual',
        'provider': 'google_play',
        'source': 'team',
        'userId': 'player',
        'expiresAt': now.add(const Duration(days: 1)).toIso8601String(),
      });
      expect(entitlement.source, 'team');
      expect(entitlement.isActiveAt(now), isTrue);
      expect(entitlement.isActiveAt(now.add(const Duration(days: 1))), isFalse);
      expect(userFacingPurchaseError('Missing snap_go_team_30_annual'),
          coachModeUnavailableMessage);
      expect(
          subscriptionManagementUrl(TargetPlatform.android,
              productId: 'snap_go_team_30_annual'),
          contains('sku=snap_go_team_30_annual'));
    });

    test('accepts a server-active entitlement before its expiry', () {
      final now = DateTime.utc(2026, 9, 24);
      final entitlement = SubscriptionEntitlement.fromMap({
        'active': true,
        'status': 'active',
        'productId': 'snap_go_pro_monthly',
        'provider': 'app_store',
        'expiresAt': now.add(const Duration(days: 1)).toIso8601String(),
        'willRenew': true,
        'userId': 'account-a',
      });

      expect(entitlement.isActiveAt(now), isTrue);
      expect(entitlement.willRenew, isTrue);
      expect(entitlement.userId, 'account-a');
    });

    test('rejects an expired entitlement even if active is stale', () {
      final now = DateTime.utc(2026, 9, 24);
      final entitlement = SubscriptionEntitlement.fromMap({
        'active': true,
        'status': 'active',
        'expiresAt': now.subtract(const Duration(seconds: 1)).toIso8601String(),
        'userId': 'account-a',
      });

      expect(entitlement.isActiveAt(now), isFalse);
    });

    test('rejects revoked access before the recorded expiry', () {
      final now = DateTime.utc(2026, 9, 24);
      final entitlement = SubscriptionEntitlement.fromMap({
        'active': false,
        'status': 'revoked',
        'expiresAt': now.add(const Duration(days: 20)).millisecondsSinceEpoch,
        'userId': 'account-a',
      });

      expect(entitlement.isActiveAt(now), isFalse);
      expect(entitlement.status, 'revoked');
    });

    test('fails closed when expiry is absent or malformed', () {
      expect(
        SubscriptionEntitlement.fromMap({
          'active': true,
          'expiresAt': 'not-a-date',
        }).isActiveAt(DateTime.utc(2026)),
        isFalse,
      );
    });
  });
}
