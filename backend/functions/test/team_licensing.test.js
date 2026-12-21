const assert = require("node:assert/strict");
const {test} = require("node:test");
const {teamPlans, licenseActive, licensedCapacity, subscriptionProductIds} = require("../team_licensing");

test("annual license catalog has the requested prices and capacities", () => {
  assert.deepEqual(Object.values(teamPlans), [
    {capacity: 15, annualUsd: 199}, {capacity: 30, annualUsd: 349},
    {capacity: 50, annualUsd: 499}, {capacity: 100, annualUsd: 799},
  ]);
  assert.equal(subscriptionProductIds.size, 5);
});

test("licenses require server activation, a known product, and an unexpired period", () => {
  const license = {active: true, productId: "snap_go_team_15_annual", expiresAt: new Date(2000)};
  assert.equal(licenseActive(license, 1000), true);
  assert.equal(licenseActive(license, 2000), false);
  assert.equal(licenseActive({...license, active: false}, 1000), false);
  assert.equal(licenseActive({...license, productId: "unknown"}, 1000), false);
  assert.equal(licensedCapacity(license), 15);
  assert.equal(licensedCapacity({...license, capacity: 1000}), 15);
});
