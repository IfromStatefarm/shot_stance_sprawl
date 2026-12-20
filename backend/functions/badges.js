const {FieldValue, getFirestore} = require("firebase-admin/firestore");
const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {enforceAppCheck} = require("./app_check");

const db = getFirestore();
const callableOptions = {enforceAppCheck};
const maxBadgeIds = 200;

function normalizeBadgeIds(value, fieldName) {
  if (!Array.isArray(value) || value.length > maxBadgeIds) {
    throw new HttpsError(
        "invalid-argument", `${fieldName} must contain at most ${maxBadgeIds} badges.`);
  }
  const ids = new Set();
  for (const valueItem of value) {
    const id = typeof valueItem === "string" ? valueItem.trim() : "";
    if (!/^[a-z0-9_]{1,80}$/.test(id)) {
      throw new HttpsError("invalid-argument", `Invalid badge ID in ${fieldName}.`);
    }
    ids.add(id);
  }
  return [...ids].sort();
}

function achievementPercentage(earnedCount, wrestlerCount) {
  if (!Number.isFinite(wrestlerCount) || wrestlerCount <= 0) return 0;
  const raw = (Math.max(0, Number(earnedCount) || 0) / wrestlerCount) * 100;
  return Math.min(100, Math.round(raw * 100) / 100);
}

async function syncUnlockedBadges(uid, unlockedBadgeIds) {
  if (!uid || unlockedBadgeIds.length === 0) return;
  const profileRef = db.collection("users").doc(uid);
  const achievementRef = db.collection("badgeAchievements").doc(uid);

  await db.runTransaction(async (transaction) => {
    const [profile, achievement] = await Promise.all([
      transaction.get(profileRef),
      transaction.get(achievementRef),
    ]);
    if (!profile.exists) return;

    const previous = new Set(achievement.data()?.unlockedBadgeIds || []);
    const added = unlockedBadgeIds.filter((id) => !previous.has(id));
    if (added.length === 0) return;
    for (const id of added) previous.add(id);

    transaction.set(achievementRef, {
      uid,
      unlockedBadgeIds: [...previous].sort(),
      createdAt: achievement.data()?.createdAt || FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    for (const badgeId of added) {
      transaction.set(db.collection("badgeAchievementStats").doc(badgeId), {
        badgeId,
        earnedCount: FieldValue.increment(1),
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
    }
  });
}

async function loadPercentages(badgeIds) {
  if (badgeIds.length === 0) return {};
  const [populationSnapshot, stats] = await Promise.all([
    db.collection("users").count().get(),
    db.getAll(...badgeIds.map((id) =>
      db.collection("badgeAchievementStats").doc(id))),
  ]);
  const wrestlerCount = populationSnapshot.data().count;
  return Object.fromEntries(stats.map((snapshot, index) => [
    badgeIds[index],
    achievementPercentage(snapshot.data()?.earnedCount || 0, wrestlerCount),
  ]));
}

const syncBadgeAchievements = onCall(callableOptions, async (request) => {
  const badgeIds = normalizeBadgeIds(request.data?.badgeIds, "badgeIds");
  const unlockedBadgeIds = normalizeBadgeIds(
      request.data?.unlockedBadgeIds || [], "unlockedBadgeIds");
  const requested = new Set(badgeIds);
  if (unlockedBadgeIds.some((id) => !requested.has(id))) {
    throw new HttpsError(
        "invalid-argument", "Unlocked badges must also be requested.");
  }
  if (unlockedBadgeIds.length > 0 && !request.auth?.uid) {
    throw new HttpsError("unauthenticated", "Sign in to sync badge achievements.");
  }

  await syncUnlockedBadges(request.auth?.uid, unlockedBadgeIds);
  return {percentages: await loadPercentages(badgeIds)};
});

async function removeBadgeAchievements(uid) {
  const achievementRef = db.collection("badgeAchievements").doc(uid);
  await db.runTransaction(async (transaction) => {
    const achievement = await transaction.get(achievementRef);
    if (!achievement.exists) return;
    const badgeIds = normalizeBadgeIds(
        achievement.data()?.unlockedBadgeIds || [], "stored badges");
    const statRefs = badgeIds.map((id) =>
      db.collection("badgeAchievementStats").doc(id));
    const stats = await Promise.all(statRefs.map((ref) => transaction.get(ref)));

    for (let index = 0; index < stats.length; index++) {
      const earnedCount = Number(stats[index].data()?.earnedCount || 0);
      transaction.set(statRefs[index], {
        badgeId: badgeIds[index],
        earnedCount: Math.max(0, earnedCount - 1),
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
    }
    transaction.delete(achievementRef);
  });
}

module.exports = {
  syncBadgeAchievements,
  removeBadgeAchievements,
  _test: {
    achievementPercentage,
    loadPercentages,
    normalizeBadgeIds,
    syncUnlockedBadges,
  },
};
