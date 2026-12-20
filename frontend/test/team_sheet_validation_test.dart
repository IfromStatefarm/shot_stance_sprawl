import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shot_stance_sprawl/features/social/social_providers.dart';
import 'package:shot_stance_sprawl/features/social/team_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('empty create-team submission highlights every required field',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          teamMembershipProvider.overrideWith((ref) => Stream.value(null)),
          currentTeamProvider.overrideWith((ref) => Stream.value(null)),
          teamAccessCodeProvider.overrideWith((ref) => Stream.value(null)),
          teamMemberIdsProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TeamSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Create a team'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('team-save-button')));
    await tester.pump();

    expect(find.text('Enter a team name.'), findsOneWidget);
    expect(find.text('Choose a state.'), findsOneWidget);
    expect(find.text('Choose a team photo.'), findsOneWidget);

    final nameField = tester.widget<TextField>(
      find.byKey(const Key('team-name-field')),
    );
    expect(nameField.decoration?.errorText, 'Enter a team name.');

    final photoButton = tester.widget<OutlinedButton>(
      find.byKey(const Key('team-photo-button')),
    );
    final errorColor = Theme.of(
      tester.element(find.byKey(const Key('team-photo-button'))),
    ).colorScheme.error;
    expect(
      photoButton.style?.side?.resolve(<WidgetState>{})?.color,
      errorColor,
    );
    expect(tester.takeException(), isNull);
  });
}
