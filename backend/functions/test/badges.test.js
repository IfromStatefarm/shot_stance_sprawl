const assert = require("node:assert/strict");
const test = require("node:test");
const {initializeApp} = require("firebase-admin/app");

initializeApp({projectId: "demo-snap-and-go"});
const {
  achievementPercentage,
  normalizeBadgeIds,
} = require("../badges")._test;

test("achievement percentage is bounded and rounded for display", () => {
  assert.equal(achievementPercentage(1, 3), 33.33);
  assert.equal(achievementPercentage(2, 2), 100);
  assert.equal(achievementPercentage(4, 2), 100);
  assert.equal(achievementPercentage(1, 0), 0);
});

test("badge IDs are validated, deduplicated, and sorted", () => {
  assert.deepEqual(
      normalizeBadgeIds(["streak_7", "sprawl_25", "streak_7"], "badges"),
      ["sprawl_25", "streak_7"]);
  assert.throws(
      () => normalizeBadgeIds(["Not Valid"], "badges"),
      /Invalid badge ID/);
});
