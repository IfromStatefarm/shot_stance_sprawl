const assert = require("node:assert/strict");
const test = require("node:test");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");

initializeApp({projectId: "demo-snap-and-go"});
const db = getFirestore();
const {
  loadPercentages,
  syncUnlockedBadges,
} = require("../badges")._test;
const {removeBadgeAchievements} = require("../badges");

test("badge counts are idempotent and account deletion reverses them", async () => {
  await Promise.all([
    db.collection("users").doc("alice").set({displayName: "Alice"}),
    db.collection("users").doc("bob").set({displayName: "Bob"}),
  ]);

  await syncUnlockedBadges("alice", ["sprawl_25", "streak_first_snap"]);
  await syncUnlockedBadges("alice", ["sprawl_25", "streak_first_snap"]);
  await syncUnlockedBadges("bob", ["streak_first_snap"]);

  assert.deepEqual(
      await loadPercentages(["sprawl_25", "streak_first_snap"]),
      {sprawl_25: 50, streak_first_snap: 100});
  assert.equal(
      (await db.collection("badgeAchievementStats").doc("sprawl_25").get())
          .data().earnedCount,
      1);

  await removeBadgeAchievements("alice");

  assert.equal(
      (await db.collection("badgeAchievements").doc("alice").get()).exists,
      false);
  assert.deepEqual(
      await loadPercentages(["sprawl_25", "streak_first_snap"]),
      {sprawl_25: 0, streak_first_snap: 50});
});
