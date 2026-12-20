import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shot_stance_sprawl/core/app_interaction_feedback.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> platformCalls;

  setUp(() {
    platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('enabling a callout clicks and gives subtle haptic feedback', () async {
    await AppInteractionFeedback.calloutToggled(enabled: true);

    expect(
      _platformCallDescriptions(platformCalls),
      containsAll([
        'SystemSound.play:SystemSoundType.click',
        'HapticFeedback.vibrate:HapticFeedbackType.selectionClick',
      ]),
    );
  });

  test('disabling a callout clicks without haptic feedback', () async {
    await AppInteractionFeedback.calloutToggled(enabled: false);

    expect(
      _platformCallDescriptions(platformCalls),
      ['SystemSound.play:SystemSoundType.click'],
    );
  });

  test('recording toggle clicks without haptic feedback', () async {
    await AppInteractionFeedback.recordingToggled();

    expect(
      _platformCallDescriptions(platformCalls),
      ['SystemSound.play:SystemSoundType.click'],
    );
  });

  test('overtime selection gives heavy haptic feedback', () async {
    await AppInteractionFeedback.overtimeSelected();

    expect(
      _platformCallDescriptions(platformCalls),
      ['HapticFeedback.vibrate:HapticFeedbackType.heavyImpact'],
    );
  });
}

List<String> _platformCallDescriptions(List<MethodCall> calls) {
  return calls.map((call) => '${call.method}:${call.arguments}').toList();
}
