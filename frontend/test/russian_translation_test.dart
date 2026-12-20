import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/features/drill/data/default_callouts.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/widgets/settings_voice_pack_section.dart';
import 'package:shot_stance_sprawl/features/drill/presentation/widgets/workout_preset_sheet.dart';
import 'package:shot_stance_sprawl/features/drill/providers.dart';
import 'package:shot_stance_sprawl/features/badges/badge_catalog.dart';
import 'package:shot_stance_sprawl/l10n/app_text.dart';
import 'package:shot_stance_sprawl/l10n/russian.dart';

void main() {
  test('built-in callouts and preset copy have Russian translations', () {
    for (final callout in defaultCallouts) {
      expect(callout.localizedName('ru'), isNot(callout.nameEn),
          reason: callout.id);
      expect(callout.localizedName('en'), callout.nameEn);
      expect(callout.localizedName('es'), callout.nameEs);
    }
    for (final preset in [...allWorkoutPresets, ...overtimeWorkoutPresets]) {
      expect(russianTranslations.containsKey(preset.titleEn), isTrue,
          reason: preset.id);
      expect(russianTranslations.containsKey(preset.purposeEn), isTrue,
          reason: preset.id);
      expect(
          preset.title(isEs: false, languageCode: 'ru'), isNot(preset.titleEn));
      expect(preset.durationLabel(isEs: false, languageCode: 'ru'),
          endsWith('мин'));
    }
  });

  test('badge catalog titles, descriptions, and hints have Russian copy', () {
    final missing = <String>{};
    for (final badge in BadgeCatalog.launchBadges) {
      for (final text in [
        badge.title,
        badge.description,
        if (badge.hint != null) badge.hint!
      ]) {
        if (!russianTranslations.containsKey(text)) missing.add(text);
      }
    }
    expect(missing, isEmpty, reason: missing.join('\n'));
  });

  test('custom names and placeholder values remain user content', () {
    const callout = Callout(
      id: 'custom_1',
      nameEn: 'Shot',
      nameEs: 'Mi nombre',
      type: 'Movement',
      isCustom: true,
    );
    expect(callout.localizedName('ru'), 'Shot');
    expect(translateAppText('From {0}', languageCode: 'ru', args: ['Alex {1}']),
        'От: Alex {1}');
    expect(
        translateAppText('Unknown copy', languageCode: 'ru'), 'Unknown copy');
    expect(translateAppText('From {0}', languageCode: 'en', args: ['Alex']),
        'From Alex');
  });

  testWidgets(
      'Russian selection updates text, persists, and keeps available audio',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    const packs = [
      VoicePack(
        id: 'default_en',
        name: 'English Coach',
        languageCode: 'en',
        languageName: 'English',
        calloutAssets: {},
        adLibAssets: {},
        whistleAsset: '',
      ),
      VoicePack(
        id: 'coach_es',
        name: 'Entrenador',
        languageCode: 'es',
        languageName: 'Español',
        calloutAssets: {},
        adLibAssets: {},
        whistleAsset: '',
      ),
    ];
    final container = ProviderContainer(overrides: [
      voicePacksProvider.overrideWith((ref) async => packs),
    ]);
    addTearDown(container.dispose);
    await container.read(sharedPrefsProvider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: Consumer(builder: (context, ref, _) {
        final language = ref.watch(languageProvider);
        return MaterialApp(
          builder: (context, child) =>
              AppLanguageScope(languageCode: language, child: child!),
          home: const Scaffold(
              body: Column(children: [
            SettingsLanguageSelector(),
            SettingsVoicePackSelector(),
          ])),
        );
      }),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español').last);
    await tester.pumpAndSettle();
    expect(container.read(drillConfigProvider).voicePackId, 'coach_es');
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Русский').last);
    await tester.pumpAndSettle();
    expect(container.read(languageProvider), 'ru');
    expect(find.text('Язык приложения'), findsOneWidget);
    expect(find.text('Голос тренера'), findsOneWidget);
    expect(find.text('Русский текст; используется выбранный голос тренера'),
        findsOneWidget);
    expect(container.read(drillConfigProvider).voicePackId, 'coach_es');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('language_code'), 'ru');

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(languageProvider);
    await restored.read(sharedPrefsProvider.future);
    await tester.pumpAndSettle();
    expect(restored.read(languageProvider), 'ru');

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('App language'), findsOneWidget);
    expect(find.text('Язык приложения'), findsNothing);
  });

  testWidgets('Russian workout browser fits a phone with larger text',
      (tester) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        builder: (context, child) => AppLanguageScope(
          languageCode: 'ru',
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.2)),
            child: child!,
          ),
        ),
        home: WorkoutPresetSheet(
          isEs: false,
          dailyMission: allWorkoutPresets.firstWhere(
              (preset) => preset.category != WorkoutPresetCategory.quick),
          onPresetSelected: (_, {required startNow}) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Выбрать тренировку'), findsOneWidget);
    expect(find.text('Быстрые'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
