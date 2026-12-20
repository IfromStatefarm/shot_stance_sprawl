import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/features/social/presentation/team_avatar.dart';
import 'package:shot_stance_sprawl/features/social/social_providers.dart';

void main() {
  final photoBytes = Uint8List.fromList(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwC'
      'AAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );

  testWidgets('team avatar displays the selected team photo', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentTeamPhotoBytesProvider.overrideWith((ref) async => photoBytes),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TeamAvatar()),
        ),
      ),
    );
    await tester.pump();

    final avatar = find.byKey(const Key('selected-team-avatar'));
    final image = tester.widget<Image>(
      find.descendant(of: avatar, matching: find.byType(Image)),
    );
    expect(image.image, isA<MemoryImage>());
    expect((image.image as MemoryImage).bytes, photoBytes);
  });

  testWidgets('team avatar uses the team fallback when no photo exists',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentTeamPhotoBytesProvider.overrideWith((ref) async => null),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TeamAvatar()),
        ),
      ),
    );
    await tester.pump();

    final avatar = find.byKey(const Key('selected-team-avatar'));
    expect(find.descendant(of: avatar, matching: find.byType(Image)),
        findsNothing);
    expect(find.byIcon(Icons.groups_rounded), findsOneWidget);
  });

  testWidgets('team banner displays the selected team photo', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentTeamPhotoBytesProvider.overrideWith((ref) async => photoBytes),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TeamPhotoBanner()),
        ),
      ),
    );
    await tester.pump();

    final banner = find.byKey(const Key('selected-team-photo-banner'));
    final image = tester.widget<Image>(
      find.descendant(of: banner, matching: find.byType(Image)),
    );
    expect((image.image as MemoryImage).bytes, photoBytes);
  });

  testWidgets('team banner shows the new photo while storage is loading',
      (tester) async {
    final remotePhoto = Completer<Uint8List?>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentTeamPhotoBytesProvider.overrideWith(
            (ref) => remotePhoto.future,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: TeamPhotoBanner(previewBytes: photoBytes),
          ),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(
      find.descendant(
        of: find.byKey(const Key('selected-team-photo-banner')),
        matching: find.byType(Image),
      ),
    );
    expect((image.image as MemoryImage).bytes, photoBytes);
  });

  testWidgets('team banner retains its icon when photo loading fails',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentTeamPhotoBytesProvider.overrideWith(
            (ref) => Future<Uint8List?>.error(Exception('photo unavailable')),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TeamPhotoBanner()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('selected-team-photo-banner')), findsOneWidget);
    expect(find.byIcon(Icons.groups_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
