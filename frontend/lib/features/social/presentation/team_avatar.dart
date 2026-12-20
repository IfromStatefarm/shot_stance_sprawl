import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app_theme.dart';
import '../social_providers.dart';

class TeamAvatar extends ConsumerWidget {
  final double radius;
  final String? semanticLabel;

  const TeamAvatar({
    super.key,
    this.radius = 20,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photoBytes = ref.watch(currentTeamPhotoBytesProvider).asData?.value;

    return Semantics(
      image: photoBytes != null,
      label: semanticLabel,
      child: SizedBox.square(
        key: const Key('selected-team-avatar'),
        dimension: radius * 2,
        child: ClipOval(
          child: photoBytes == null
              ? _TeamPhotoFallback(iconSize: radius)
              : Image.memory(
                  photoBytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) =>
                      _TeamPhotoFallback(iconSize: radius),
                ),
        ),
      ),
    );
  }
}

class TeamPhotoBanner extends ConsumerWidget {
  final double height;
  final double borderRadius;
  final String? semanticLabel;
  final Uint8List? previewBytes;

  const TeamPhotoBanner({
    super.key,
    this.height = 190,
    this.borderRadius = 14,
    this.semanticLabel,
    this.previewBytes,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storedPhotoBytes =
        ref.watch(currentTeamPhotoBytesProvider).asData?.value;
    final photoBytes = storedPhotoBytes ?? previewBytes;

    return Semantics(
      image: photoBytes != null,
      label: semanticLabel,
      child: ClipRRect(
        key: const Key('selected-team-photo-banner'),
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: photoBytes == null
              ? const _TeamPhotoFallback(iconSize: 64)
              : Image.memory(
                  photoBytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) =>
                      const _TeamPhotoFallback(iconSize: 64),
                ),
        ),
      ),
    );
  }
}

class _TeamPhotoFallback extends StatelessWidget {
  final double iconSize;

  const _TeamPhotoFallback({required this.iconSize});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppBrandColors.gold.withValues(alpha: 0.18),
      child: Center(
        child: Icon(
          Icons.groups_rounded,
          size: iconSize,
          color: AppBrandColors.red,
        ),
      ),
    );
  }
}
