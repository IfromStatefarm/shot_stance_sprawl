import 'package:flutter/services.dart';

abstract final class AppInteractionFeedback {
  static Future<void> calloutToggled({required bool enabled}) async {
    final effects = <Future<void>>[
      SystemSound.play(SystemSoundType.click),
    ];
    if (enabled) {
      effects.add(HapticFeedback.selectionClick());
    }
    await Future.wait(effects);
  }

  static Future<void> recordingToggled() {
    return SystemSound.play(SystemSoundType.click);
  }

  static Future<void> overtimeSelected() {
    return HapticFeedback.heavyImpact();
  }
}
