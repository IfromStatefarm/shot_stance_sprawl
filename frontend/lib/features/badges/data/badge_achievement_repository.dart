import 'package:cloud_functions/cloud_functions.dart';

class BadgeAchievementRepository {
  final FirebaseFunctions functions;

  BadgeAchievementRepository({FirebaseFunctions? functions})
      : functions = functions ?? FirebaseFunctions.instance;

  Future<Map<String, double>> syncAndLoad({
    required Iterable<String> badgeIds,
    required Iterable<String> unlockedBadgeIds,
  }) async {
    final requested = badgeIds.toSet().toList(growable: false)..sort();
    if (requested.isEmpty) return const {};
    final unlocked = unlockedBadgeIds.toSet().toList(growable: false)..sort();
    final result = await functions.httpsCallable('syncBadgeAchievements').call({
      'badgeIds': requested,
      'unlockedBadgeIds': unlocked,
    });
    final data = result.data;
    if (data is! Map || data['percentages'] is! Map) return const {};

    final percentages = <String, double>{};
    for (final entry in (data['percentages'] as Map).entries) {
      final value = entry.value;
      if (value is num) {
        percentages[entry.key.toString()] =
            value.toDouble().clamp(0, 100).toDouble();
      }
    }
    return percentages;
  }
}
