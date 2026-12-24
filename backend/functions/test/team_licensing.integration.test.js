const assert = require("node:assert/strict");
const {test, after} = require("node:test");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
initializeApp({projectId: "demo-snap-and-go"});
const db = getFirestore();
const {syncTeamLicense, teamEntitlement} = require("../team_licensing");
const {saveVerifiedPurchase, combinedEntitlement} = require("../subscriptions")._test;
const {removeTeamMember, allowTeamMemberRejoin, joinTeam} = require("../team");
const {createHash} = require("node:crypto");
const memberRef = (uid) => db.doc(`users/${uid}/privateData/team`);
const invoke = (fn, uid, data = {}) => fn.run({auth: {uid}, data});
after(() => db.terminate());

async function seedTeam(id, owner, wrestlers) {
  const batch = db.batch();
  batch.set(db.doc(`teams/${id}`), {ownerUid: owner, status: "active", name: id, wrestlerCount: wrestlers.length});
  for (const [uid, role] of [[owner, "owner"], ...wrestlers.map((uid) => [uid, "member"])]) {
    batch.set(db.doc(`users/${uid}`), {displayName: uid});
    batch.set(memberRef(uid), {teamId: id, role});
    batch.set(db.doc(`teams/${id}/members/${uid}`), {uid, role, displayName: uid});
  }
  await batch.commit();
}
function purchase(overrides = {}) {
  return {active: true, status: "active", productId: "snap_go_team_15_annual", provider: "google_play",
    expiresAt: new Date(Date.now() + 86400000), willRenew: true,
    credential: {purchaseToken: "license-integration-token"}, ...overrides};
}

test("verified annual purchase covers coach and members, and follows expiry and revocation", async () => {
  await seedTeam("license-team", "license-coach", ["license-player"]);
  const result = purchase();
  const entitlement = await saveVerifiedPurchase("license-coach", result);
  assert.equal(entitlement.active, true);
  assert.equal(entitlement.source, "team_owner");
  assert.equal((await combinedEntitlement("license-player")).active, true);
  assert.equal((await combinedEntitlement("license-player")).source, "team");
  await syncTeamLicense("license-coach", {...result, expiresAt: new Date(Date.now() - 1)});
  assert.equal(await teamEntitlement("license-player"), null);
  await syncTeamLicense("license-coach", result);
  await syncTeamLicense("license-coach", {...result, active: false, status: "revoked"});
  assert.equal(await teamEntitlement("license-player"), null);
  // A stale projection cannot grant access against a revoked owner license.
  await db.doc("teams/license-team").update({"license.active": true});
  assert.equal(await teamEntitlement("license-player"), null);
});

test("only the creator may remove members; removal revokes access and blocks rejoining", async () => {
  await seedTeam("removal-team", "removal-coach", ["removed-player", "other-player"]);
  await syncTeamLicense("removal-coach", purchase({credential: {purchaseToken: "removal-token"}}));
  await assert.rejects(invoke(removeTeamMember, "other-player", {memberUid: "removed-player"}), /Only the team creator/);
  await assert.rejects(invoke(removeTeamMember, "removal-coach", {memberUid: "removal-coach"}), /cannot be removed/);
  await invoke(removeTeamMember, "removal-coach", {memberUid: "removed-player"});
  assert.equal((await memberRef("removed-player").get()).exists, false);
  assert.equal(await teamEntitlement("removed-player"), null);
  assert.equal((await db.doc("teams/removal-team").get()).data().wrestlerCount, 1);
  const code = "ABCDEF123456";
  const hash = createHash("sha256").update(code).digest("hex");
  await db.doc(`teamCodes/${hash}`).set({teamId: "removal-team"});
  await assert.rejects(invoke(joinTeam, "removed-player", {code}), /coach must allow/);
  await invoke(allowTeamMemberRejoin, "removal-coach", {memberUid: "removed-player"});
  await invoke(joinTeam, "removed-player", {code});
  assert.ok(await teamEntitlement("removed-player"));
});

test("license seats exclude the coach and concurrent joins cannot exceed capacity", async () => {
  await seedTeam("capacity-team", "capacity-coach", Array.from({length: 14}, (_, i) => `seat-${i}`));
  await syncTeamLicense("capacity-coach", purchase({credential: {purchaseToken: "capacity-token"}}));
  const code = "123456ABCDEF";
  const hash = createHash("sha256").update(code).digest("hex");
  await db.doc(`teamCodes/${hash}`).set({teamId: "capacity-team"});
  await db.doc("users/last-seat-a").set({displayName: "A"});
  await db.doc("users/last-seat-b").set({displayName: "B"});
  const results = await Promise.allSettled([
    invoke(joinTeam, "last-seat-a", {code}), invoke(joinTeam, "last-seat-b", {code}),
  ]);
  assert.equal(results.filter((result) => result.status === "fulfilled").length, 1);
  const team = (await db.doc("teams/capacity-team").get()).data();
  assert.equal(team.wrestlerCount, 15);
  assert.equal((await db.collection("teams/capacity-team/members").get()).size, 16);
});

test("too-small licenses wait for a roster reduction and personal subscriptions survive removal", async () => {
  await seedTeam("oversize-team", "oversize-coach", Array.from({length: 16}, (_, i) => `oversize-${i}`));
  await syncTeamLicense("oversize-coach", purchase());
  assert.equal((await db.doc("teams/oversize-team").get()).data().license.status, "capacity_exceeded");
  assert.equal(await teamEntitlement("oversize-0"), null);
  await db.doc("users/oversize-0/privateData/subscription").set(purchase({productId: "snap_go_pro_monthly"}));
  await invoke(removeTeamMember, "oversize-coach", {memberUid: "oversize-0"});
  assert.equal((await combinedEntitlement("oversize-0")).active, true);
  assert.ok(await teamEntitlement("oversize-1"));
});
