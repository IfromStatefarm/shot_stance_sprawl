import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/app_theme.dart';
import 'package:shot_stance_sprawl/features/billing/team_license.dart';
import 'package:shot_stance_sprawl/features/billing/membership_sheet.dart';
import 'package:shot_stance_sprawl/features/billing/team_licensing_screen.dart';
import 'package:shot_stance_sprawl/features/drill/providers.dart';
import 'package:shot_stance_sprawl/features/social/presentation/team_members_screen.dart';
import 'package:shot_stance_sprawl/features/social/social_providers.dart';
import 'package:shot_stance_sprawl/features/social/team_repository.dart';
import 'package:shot_stance_sprawl/settings_screen.dart';

class _Purchases extends Notifier<ProPurchaseState>
    implements ProPurchaseController {
  final List<String> bought = [];
  @override
  ProPurchaseState build() => ProPurchaseState(
          loading: false,
          ageEligible: true,
          storeAvailable: true,
          products: [
            for (final plan in TeamLicensePlan.all)
              ProductDetails(
                  id: plan.productId,
                  title: 'Team license',
                  description: 'Annual',
                  price: plan.annualPrice,
                  rawPrice: plan.annualUsd.toDouble(),
                  currencyCode: 'USD')
          ]);
  @override
  Future<void> buyTeamLicense(TeamLicensePlan plan) async {
    bought.add(plan.productId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Teams implements TeamRepository {
  final removed = <String>[];
  final restored = <String>[];
  @override
  Future<void> removeMember(String uid) async {
    removed.add(uid);
  }

  @override
  Future<void> allowRejoin(String uid) async {
    restored.add(uid);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<ProviderContainer> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  bool owner = true,
  double scale = 1,
  Size size = const Size(390, 844),
  _Teams? teams,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final container = ProviderContainer(overrides: [
    proPurchaseProvider.overrideWith(_Purchases.new),
    teamMembershipProvider.overrideWith((ref) => Stream.value(
        TeamMembership(teamId: 'team', role: owner ? 'owner' : 'member'))),
    currentTeamProvider.overrideWith((ref) => Stream.value(const Team(
        id: 'team',
        name: 'Mat Club',
        state: 'Iowa',
        photoPath: '',
        ownerUid: 'coach',
        status: 'active'))),
    teamMemberIdsProvider
        .overrideWith((ref) => Stream.value(['coach', 'player'])),
    teamRosterProvider.overrideWith((ref) => Stream.value(const [
          TeamMember(uid: 'coach', displayName: 'Coach Alex', role: 'owner'),
          TeamMember(uid: 'player', displayName: 'Sam', role: 'member'),
        ])),
    removedTeamMembersProvider.overrideWith((ref) => Stream.value(const [
          TeamMember(uid: 'removed', displayName: 'Jordan', role: 'member')
        ])),
    teamRepositoryProvider.overrideWithValue(teams ?? _Teams()),
  ]);
  addTearDown(container.dispose);
  await container.read(sharedPrefsProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: screen)));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('individual memberships link to the combined team packages',
      (tester) async {
    await _pumpScreen(tester, const Scaffold(body: MembershipSheet()));
    final teamLink = find.byKey(const Key('membership-team-licensing'));
    await tester.ensureVisible(teamLink);
    await tester.tap(teamLink);
    await tester.pumpAndSettle();
    expect(find.byType(TeamLicensingScreen), findsOneWidget);
    expect(find.text('15 wrestlers'), findsOneWidget);
    expect(find.text('\$199 / year'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MembershipSheet), findsOneWidget);
    expect(find.byKey(const ValueKey('buy-annual')), findsOneWidget);
  });
  test('annual prices and per-wrestler totals match the requested catalog', () {
    expect(
        TeamLicensePlan.all
            .map((plan) =>
                (plan.capacity, plan.annualPrice, plan.perWrestlerPrice))
            .toList(),
        [
          (15, '\$199', '\$13.27'),
          (30, '\$349', '\$11.63'),
          (50, '\$499', '\$9.98'),
          (100, '\$799', '\$7.99'),
        ]);
  });
  test('a team license cannot remain active after expiration or revocation',
      () {
    expect(
        TeamLicense(
                verifiedActive: true,
                capacity: 15,
                productId: '',
                status: 'active',
                expiresAt: DateTime.now().subtract(const Duration(seconds: 1)))
            .isActive,
        isFalse);
    expect(
        TeamLicense(
                verifiedActive: false,
                capacity: 15,
                productId: '',
                status: 'revoked',
                expiresAt: DateTime.now().add(const Duration(days: 1)))
            .isActive,
        isFalse);
  });
  testWidgets('subscription page opens team licensing with all four packages',
      (tester) async {
    await _pumpScreen(tester, const SettingsScreen());
    await tester.tap(find.byKey(const ValueKey('settings-subscription')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-team-licensing')));
    await tester.pumpAndSettle();
    expect(find.byType(TeamLicensingScreen), findsOneWidget);
    for (final plan in TeamLicensePlan.all) {
      await tester.scrollUntilVisible(
          find.byKey(ValueKey('team-package-${plan.capacity}')), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.text('${plan.annualPrice} / year'), findsOneWidget);
      expect(
          find.text(
              '${plan.perWrestlerPrice} per wrestler annually at capacity'),
          findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('only an owner can begin a package purchase', (tester) async {
    final container = await _pumpScreen(tester, const TeamLicensingScreen());
    final button =
        find.widgetWithText(FilledButton, 'Subscribe for \$199 / year');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    expect((container.read(proPurchaseProvider.notifier) as _Purchases).bought,
        ['snap_go_team_15_annual']);
  });
  testWidgets('members see prices but cannot start checkout or manage a roster',
      (tester) async {
    await _pumpScreen(tester, const TeamLicensingScreen(), owner: false);
    expect(
        tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
        isNull);
    await tester.pumpWidget(const SizedBox());
    await _pumpScreen(tester, const TeamMembersScreen(), owner: false);
    expect(find.byKey(const ValueKey('team-member-menu-player')), findsNothing);
    expect(
        find.text('Only the team creator can manage members.'), findsOneWidget);
  });
  testWidgets('member removal is tucked in a menu and requires confirmation',
      (tester) async {
    final teams = _Teams();
    await _pumpScreen(tester, const TeamMembersScreen(), teams: teams);
    expect(find.byKey(const ValueKey('team-member-menu-coach')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('team-member-menu-player')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from team'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(teams.removed, isEmpty);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(teams.removed, ['player']);
    await tester.tap(find.text('Removed members'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow rejoin'));
    await tester.pumpAndSettle();
    expect(teams.restored, ['removed']);
  });
  testWidgets('pricing fits a narrow phone with larger text', (tester) async {
    await _pumpScreen(tester, const TeamLicensingScreen(),
        size: const Size(320, 640), scale: 2);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    while (scroll.position.pixels < scroll.position.maxScrollExtent) {
      scroll.position.jumpTo((scroll.position.pixels + 200)
          .clamp(0, scroll.position.maxScrollExtent));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
