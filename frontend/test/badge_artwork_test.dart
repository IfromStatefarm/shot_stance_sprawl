import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/badges/badge_catalog.dart';
import 'package:shot_stance_sprawl/features/badges/badge_models.dart';
import 'package:shot_stance_sprawl/features/badges/data/badge_artwork_catalog.dart';
import 'package:shot_stance_sprawl/features/badges/presentation/badge_artwork.dart';

class _ArtworkBundle extends CachingAssetBundle {
  final requests = <String>[];
  final String? failingAsset;
  final bool corrupt;
  final String? deferredAsset;
  final pending = Completer<ByteData>();

  _ArtworkBundle({
    this.failingAsset,
    this.corrupt = false,
    this.deferredAsset,
  });

  @override
  Future<ByteData> load(String key) {
    requests.add(key);
    if (key == deferredAsset) return pending.future;
    if (key == failingAsset) {
      if (corrupt) return Future.value(ByteData(8));
      return Future.error(StateError('Artwork unavailable'));
    }
    return rootBundle.load(key);
  }
}

Badge _badge(String id, {bool unlocked = false}) {
  final definition = BadgeCatalog.byId(id);
  return Badge.fromDefinition(
    definition,
    BadgeProgress(
      id: id,
      currentProgress: unlocked ? definition.targetProgress : 0,
      unlockedAt: unlocked ? DateTime(2026, 12, 5) : null,
    ),
  );
}

Finder _image(String asset) => find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == asset,
    );

Future<void> _show(
  WidgetTester tester,
  Badge badge,
  AssetBundle bundle,
) async {
  await tester.pumpWidget(MaterialApp(
    home: DefaultAssetBundle(
      bundle: bundle,
      child: Center(child: BadgeArtwork(badge: badge)),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _loadFallback(WidgetTester tester, AssetBundle bundle) async {
  await tester.runAsync(() async {
    await precacheImage(
      AssetImage(BadgeArtworkCatalog.fallbackAsset, bundle: bundle),
      tester.element(find.byType(BadgeArtwork)),
    );
  });
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  test('artwork uses existing IDs and every bundled WebP decodes', () async {
    final catalogIds =
        BadgeCatalog.launchBadges.map((badge) => badge.id).toSet();
    expect(
        BadgeArtworkCatalog.assetsByBadgeId.keys.toSet().difference(catalogIds),
        isEmpty);
    expect(
        catalogIds.difference(BadgeArtworkCatalog.assetsByBadgeId.keys.toSet()),
        {
          'high_knees_30m',
          'calories_first_flame',
          'calories_heat_check',
          'calories_one_k_club',
          'calories_mat_melter',
          'calories_burning_season',
          'calories_inferno',
          'combo_gas_tank_session',
        });
    for (final asset in BadgeArtworkCatalog.assetsByBadgeId.values) {
      final bytes = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      ));
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 400, reason: asset);
      expect(frame.image.height, 300, reason: asset);
      frame.image.dispose();
      codec.dispose();
    }
    expect(BadgeCatalog.byId('shot_100').tier, BadgeTier.silver);
    expect(BadgeCatalog.byId('streak_no_days_off').tier, BadgeTier.legend);
  });

  for (final id in ['shot_25', 'secret_comeback_kid']) {
    testWidgets('locked $id never requests earned artwork', (tester) async {
      final bundle = _ArtworkBundle();
      await _show(tester, _badge(id), bundle);
      await _loadFallback(tester, bundle);

      expect(_image(BadgeArtworkCatalog.fallbackAsset), findsOneWidget);
      expect(bundle.requests.where((key) => key.endsWith('.webp')), isEmpty);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unlock and relock switch artwork without retaining earned art',
      (tester) async {
    final bundle = _ArtworkBundle();
    const id = 'shot_25';
    final asset = BadgeArtworkCatalog.assetsByBadgeId[id]!;
    await _show(tester, _badge(id), bundle);
    expect(_image(asset), findsNothing);

    await _show(tester, _badge(id, unlocked: true), bundle);
    expect(_image(asset), findsOneWidget);

    await _show(tester, _badge(id), bundle);
    expect(_image(asset), findsNothing);
    expect(_image(BadgeArtworkCatalog.fallbackAsset), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing artwork uses the shared fallback after unlocking',
      (tester) async {
    await _show(
        tester, _badge('high_knees_30m', unlocked: true), _ArtworkBundle());
    expect(_image(BadgeArtworkCatalog.fallbackAsset), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('earned artwork keeps the fallback visible while loading',
      (tester) async {
    final asset = BadgeArtworkCatalog.assetsByBadgeId['shot_25']!;
    final bundle = _ArtworkBundle(deferredAsset: asset);
    await _show(tester, _badge('shot_25', unlocked: true), bundle);
    expect(_image(BadgeArtworkCatalog.fallbackAsset), findsOneWidget);

    await tester.runAsync(() async {
      bundle.pending.complete(await rootBundle.load(asset));
      await precacheImage(AssetImage(asset, bundle: bundle),
          tester.element(find.byType(BadgeArtwork)));
    });
    await tester.pumpAndSettle();
    expect(_image(BadgeArtworkCatalog.fallbackAsset), findsNothing);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a supplied shared fallback replaces the built-in silhouette',
      (tester) async {
    final bundle = _ArtworkBundle();
    await _show(tester, _badge('shot_25'), bundle);
    await _loadFallback(tester, bundle);

    expect(_image(BadgeArtworkCatalog.fallbackAsset), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    final image = tester.widget<RawImage>(find.byType(RawImage)).image!;
    expect(image.width, 1254);
    expect(image.height, 1254);
    expect(tester.takeException(), isNull);
  });

  for (final corrupt in [false, true]) {
    testWidgets('${corrupt ? 'corrupt' : 'unavailable'} art falls back safely',
        (tester) async {
      final asset = BadgeArtworkCatalog.assetsByBadgeId['shot_25']!;
      final bundle = _ArtworkBundle(failingAsset: asset, corrupt: corrupt);
      await _show(
        tester,
        _badge('shot_25', unlocked: true),
        bundle,
      );
      await _loadFallback(tester, bundle);

      expect(_image(BadgeArtworkCatalog.fallbackAsset), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a ${corrupt ? 'corrupt' : 'missing'} locked image stays safe',
        (tester) async {
      await _show(
        tester,
        _badge('shot_25'),
        _ArtworkBundle(
          failingAsset: BadgeArtworkCatalog.fallbackAsset,
          corrupt: corrupt,
        ),
      );
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
