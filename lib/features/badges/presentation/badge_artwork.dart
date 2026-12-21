import 'package:flutter/material.dart' hide Badge;

import '../../../l10n/app_text.dart';
import '../badge_models.dart';
import '../data/badge_artwork_catalog.dart';

/// Only unlocked badges request earned artwork. Every other state shares the
/// same replaceable fallback, including loading, missing art, and decode errors.
class BadgeArtwork extends StatelessWidget {
  final Badge? badge;
  final double width;
  final double height;

  const BadgeArtwork({
    super.key,
    required this.badge,
    this.width = 80,
    this.height = 60,
  });

  @override
  Widget build(BuildContext context) {
    final currentBadge = badge;
    final asset = currentBadge != null && currentBadge.isUnlocked
        ? BadgeArtworkCatalog.assetsByBadgeId[currentBadge.id]
        : null;

    return Semantics(
      image: true,
      label: (currentBadge == null
              ? null
              : context.tr(currentBadge.displayTitle)) ??
          context.tr("Badge"),
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          height: height,
          child: asset == null
              ? const _BadgeFallback()
              : Image.asset(
                  asset,
                  key: ValueKey(asset),
                  fit: BoxFit.contain,
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                    return frame != null || wasSynchronouslyLoaded
                        ? child
                        : const _BadgeFallback();
                  },
                  errorBuilder: (_, __, ___) => const _BadgeFallback(),
                ),
        ),
      ),
    );
  }
}

class _BadgeFallback extends StatelessWidget {
  const _BadgeFallback();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      BadgeArtworkCatalog.fallbackAsset,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const _BadgeSilhouette(),
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        return frame != null || wasSynchronouslyLoaded
            ? child
            : const _BadgeSilhouette();
      },
    );
  }
}

/// Last-resort placeholder while the shared locked badge loads or if it fails.
class _BadgeSilhouette extends StatelessWidget {
  const _BadgeSilhouette();

  @override
  Widget build(BuildContext context) {
    return const FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 400,
        height: 300,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.shield_rounded, size: 270, color: Color(0xFF252525)),
            Icon(Icons.lock_rounded, size: 70, color: Color(0xFF777777)),
          ],
        ),
      ),
    );
  }
}
