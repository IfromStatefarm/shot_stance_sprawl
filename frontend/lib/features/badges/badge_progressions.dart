import 'badge_models.dart';

/// Adds a stable level number to every badge that shares a progression metric.
/// Catalog order defines the level order, which also handles progressions whose
/// targets are not directly comparable.
List<Badge> annotateBadgeProgressions(List<Badge> badges) {
  final membersByProgression = <String, List<Badge>>{};
  for (final badge in badges) {
    membersByProgression.putIfAbsent(badge.progressionKey, () => []).add(badge);
  }

  final levelsById = <String, ({int level, int count})>{};
  for (final members in membersByProgression.values) {
    for (var index = 0; index < members.length; index++) {
      levelsById[members[index].id] = (
        level: index + 1,
        count: members.length,
      );
    }
  }

  return badges.map((badge) {
    final level = levelsById[badge.id]!;
    return badge.withProgressionLevel(
      level: level.level,
      levelCount: level.count,
    );
  }).toList(growable: false);
}

/// Returns one card per progression. An earned progression displays its
/// highest unlocked level; a progression not yet started displays level one.
List<Badge> collapseBadgeProgressions(List<Badge> badges) {
  final selectedByProgression = <String, Badge>{};

  for (final badge in badges) {
    final key = badge.progressionKey;
    final selected = selectedByProgression[key];
    final shouldReplace = selected == null ||
        (badge.isUnlocked && !selected.isUnlocked) ||
        (badge.isUnlocked &&
            selected.isUnlocked &&
            badge.progressionLevel > selected.progressionLevel) ||
        (!badge.isUnlocked &&
            !selected.isUnlocked &&
            badge.progressionLevel < selected.progressionLevel);
    if (shouldReplace) {
      selectedByProgression[key] = badge;
    }
  }

  return selectedByProgression.values.toList(growable: false);
}
