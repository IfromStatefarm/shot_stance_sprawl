import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/app_theme.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/settings_presentation.dart';
import 'package:shot_stance_sprawl/features/drill/providers.dart';
import 'package:shot_stance_sprawl/l10n/app_text.dart';
import 'package:shot_stance_sprawl/settings_screen.dart';

class _TestPurchaseController extends Notifier<ProPurchaseState>
    implements ProPurchaseController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  ProPurchaseState build() => ProPurchaseState(
        loading: false,
        ageEligible: true,
        storeAvailable: true,
        products: [
          ProductDetails(
            id: proProductIds.first,
            title: 'Coach Mode',
            description: 'Monthly subscription',
            price: '\$4.99',
            rawPrice: 4.99,
            currencyCode: 'USD',
          ),
        ],
      );
}

Future<ProviderContainer> _pumpSettings(
  WidgetTester tester, {
  String language = 'en',
  double textScale = 1,
  bool dark = false,
}) async {
  SharedPreferences.setMockInitialValues({'language_code': language});
  final container = ProviderContainer(overrides: [
    proPurchaseProvider.overrideWith(_TestPurchaseController.new),
    voicePacksProvider.overrideWith((ref) async => const [
          VoicePack(
            id: 'default_en',
            name: 'English Coach',
            languageCode: 'en',
            languageName: 'English',
            calloutAssets: {},
            adLibAssets: {},
            whistleAsset: '',
          ),
        ]),
  ]);
  addTearDown(container.dispose);
  await container.read(sharedPrefsProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: Consumer(builder: (context, ref, _) {
      final language = ref.watch(languageProvider);
      return MaterialApp(
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        builder: (context, child) => AppLanguageScope(
          languageCode: language,
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
        home: const SettingsScreen(),
      );
    }),
  ));
  await tester.pumpAndSettle();
  return container;
}

Future<void> _openCategory(WidgetTester tester, String category) async {
  final tile = find.byKey(ValueKey('settings-$category'));
  await tester.scrollUntilVisible(tile, 200);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('categories lead to their settings and back to the overview',
      (tester) async {
    await _pumpSettings(tester);
    expect(find.byType(SettingsProfileHeader), findsNothing);
    expect(find.byType(SettingsLanguageSelector), findsNothing);

    for (final (category, content) in [
      ('profile', find.byType(SettingsProfileHeader)),
      ('preferences', find.byType(SettingsLanguageSelector)),
      ('audio', find.byType(SettingsVoicePackSelector)),
      ('subscription', find.text('Snap & Go Coach Mode')),
      ('privacy', find.text('Delete local data')),
    ]) {
      await _openCategory(tester, category);
      expect(content, findsOneWidget, reason: category);
      expect(find.byType(BackButton), findsOneWidget);
      expect(tester.takeException(), isNull, reason: category);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Personalize your training'), findsOneWidget);
    }
  });

  testWidgets('preferences persist across category visits', (tester) async {
    final container = await _pumpSettings(tester);
    await _openCategory(tester, 'preferences');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Classic'));
    await tester.pumpAndSettle();
    expect(
        container.read(calloutButtonStyleProvider), CalloutButtonStyle.classic);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openCategory(tester, 'preferences');
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Classic'))
          .selected,
      isTrue,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('callout_button_style'), 'classic');
  });

  testWidgets('ad-lib tools stay collapsed until requested', (tester) async {
    final container = await _pumpSettings(tester);
    await _openCategory(tester, 'audio');
    expect(find.text('Customize ad libs'), findsNothing);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Ad libs'));
    await tester.pumpAndSettle();
    expect(container.read(drillConfigProvider).adLibsEnabled, isTrue);
    expect(find.text('Customize ad libs'), findsOneWidget);
    expect(find.byType(SettingsAdLibSlotsManager), findsNothing);
    await tester.tap(find.text('Customize ad libs'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsAdLibSlotsManager), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'video preference works and deleting data still needs confirmation',
      (tester) async {
    final container = await _pumpSettings(tester);
    await _openCategory(tester, 'privacy');
    await tester.tap(find.widgetWithText(SwitchListTile, 'Save review videos'));
    await tester.pumpAndSettle();
    expect(container.read(drillConfigProvider).videoEnabled, isTrue);
    await tester.ensureVisible(find.text('Delete local data'));
    await tester.tap(find.text('Delete local data'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(drillConfigProvider).videoEnabled, isTrue);
    expect(find.byType(AlertDialog), findsNothing);
  });

  for (final language in ['en', 'es', 'ru']) {
    testWidgets('$language settings fit a narrow phone with large text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await _pumpSettings(tester,
          language: language, textScale: 2, dark: language == 'ru');
      expect(tester.takeException(), isNull);
      for (final category in [
        'profile',
        'preferences',
        'audio',
        'subscription',
        'privacy',
      ]) {
        await _openCategory(tester, category);
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        while (
            scrollable.position.pixels < scrollable.position.maxScrollExtent) {
          scrollable.position.jumpTo(
            (scrollable.position.pixels + 250)
                .clamp(0, scrollable.position.maxScrollExtent),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: category);
        }
        expect(tester.takeException(), isNull, reason: category);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  }
}
