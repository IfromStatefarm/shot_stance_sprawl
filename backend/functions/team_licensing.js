const {getFirestore, FieldValue} = require("firebase-admin/firestore");

const teamPlans = Object.freeze({
  snap_go_team_15_annual: {capacity: 15, annualUsd: 199},
  snap_go_team_30_annual: {capacity: 30, annualUsd: 349},
  snap_go_team_50_annual: {capacity: 50, annualUsd: 499},
  snap_go_team_100_annual: {capacity: 100, annualUsd: 799},
});
const individualProductId = "snap_go_pro_monthly";
const subscriptionProductIds = new Set([individualProductId, ...Object.keys(teamPlans)]);

function millis(value) {
  if (typeof value?.toMillis === "function") return value.toMillis();
  if (value instanceof Date) return value.getTime();
  if (typeof value === "number") return value;
  return typeof value === "string" ? Date.parse(value) : 0;
}
function licenseActive(license, now = Date.now()) {
  return license?.active === true && !!teamPlans[license.productId] &&
    millis(license.expiresAt) > now;
}
function licensedCapacity(license) {
  return teamPlans[license?.productId]?.capacity || 0;
}

// Store-verified owner licenses are the authority; clients cannot write these.
async function syncTeamLicense(uid, result, {replaceExisting = false} = {}) {
  const db = getFirestore();
  await db.runTransaction(async (tx) => {
    const licenseRef = db.collection("teamLicenses").doc(uid);
    const membershipRef = db.doc(`users/${uid}/privateData/team`);
    const membership = await tx.get(membershipRef);
    const ownedTeamId = membership.data()?.role === "owner" ? membership.data().teamId : null;
    const teamRef = ownedTeamId ? db.doc(`teams/${ownedTeamId}`) : null;
    const team = teamRef ? await tx.get(teamRef) : null;
    const members = teamRef ? await tx.get(teamRef.collection("members")) : null;
    const previous = (await tx.get(licenseRef)).data();
    const keepPrevious = !replaceExisting && result && licenseActive(previous) &&
      result.productId !== previous.productId &&
      (!licenseActive(result) || licensedCapacity(previous) > licensedCapacity(result));
    const value = keepPrevious ? previous : result || previous;
    if (!value) return;
    const license = {
      active: licenseActive(value), productId: value.productId,
      capacity: licensedCapacity(value), expiresAt: new Date(millis(value.expiresAt) || 0),
      provider: value.provider || null, willRenew: value.willRenew === true,
      status: value.status || "inactive", verifiedAt: FieldValue.serverTimestamp(),
    };
    tx.set(licenseRef, license);
    if (team?.data()?.ownerUid === uid && team.data().status === "active") {
      const count = members.docs.filter((doc) => doc.id !== uid).length;
      tx.update(teamRef, {
        license: {...license, active: license.active && count <= license.capacity,
          status: license.active && count > license.capacity ? "capacity_exceeded" : license.status},
        wrestlerCount: count,
      });
    }
  });
}

async function teamEntitlement(uid) {
  const db = getFirestore();
  const ownedLicense = await db.collection("teamLicenses").doc(uid).get();
  if (licenseActive(ownedLicense.data())) {
    return {...ownedLicense.data(), source: "team_owner"};
  }
  const membership = await db.doc(`users/${uid}/privateData/team`).get();
  const teamId = membership.data()?.teamId;
  if (!teamId) return null;
  const [team, rosterMember] = await Promise.all([
    db.doc(`teams/${teamId}`).get(), db.doc(`teams/${teamId}/members/${uid}`).get(),
  ]);
  const data = team.data();
  if (data?.status !== "active" || !rosterMember.exists || !licenseActive(data.license)) return null;
  // Check the owner's authoritative license too: a stale team projection cannot extend access.
  const ownerLicense = await db.collection("teamLicenses").doc(data.ownerUid).get();
  if (!licenseActive(ownerLicense.data()) ||
      ownerLicense.data().productId !== data.license.productId ||
      data.wrestlerCount > licensedCapacity(ownerLicense.data())) return null;
  return {...ownerLicense.data(), source: "team", teamId};
}

module.exports = {teamPlans, individualProductId, subscriptionProductIds,
  licenseActive, licensedCapacity, syncTeamLicense, teamEntitlement};
